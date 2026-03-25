package com.example.skyway_flutter

import android.Manifest
import android.content.Context
import android.content.pm.PackageManager
import android.os.Handler
import android.os.Looper
import android.util.Base64
import android.view.View
import com.ntt.skyway.core.SkyWayContext
import com.ntt.skyway.core.content.local.LocalStream
import com.ntt.skyway.core.content.sink.SurfaceViewRenderer
import com.ntt.skyway.core.content.local.source.CameraSource
import com.ntt.skyway.room.Room
import com.ntt.skyway.room.RoomPublication
import com.ntt.skyway.room.RoomSubscription
import com.ntt.skyway.room.member.LocalRoomMember
import com.ntt.skyway.room.member.RoomMember
import com.ntt.skyway.room.p2p.P2PRoom
import com.ntt.skyway.room.sfu.SFURoom
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.MethodChannel.MethodCallHandler
import io.flutter.plugin.common.MethodChannel.Result
import io.flutter.plugin.common.StandardMessageCodec
import io.flutter.plugin.platform.PlatformView
import io.flutter.plugin.platform.PlatformViewFactory
import androidx.core.content.ContextCompat
import java.lang.reflect.Proxy
import java.nio.ByteBuffer

/** SkywayFlutterPlugin */
class SkywayFlutterPlugin :
    FlutterPlugin,
    MethodCallHandler {
    private class RemoteVideoPlatformView(
        context: Context,
        onCreate: (SurfaceViewRenderer) -> Unit,
    ) : PlatformView {
        private val renderer = SurfaceViewRenderer(context)

        init {
            renderer.setup()
            onCreate(renderer)
        }

        override fun getView(): View = renderer

        override fun dispose() {
            runCatching {
                val teardown = renderer.javaClass.methods.firstOrNull {
                    it.name in setOf("release", "dispose") && it.parameterCount == 0
                }
                teardown?.invoke(renderer)
            }
        }
    }

    private class RemoteVideoPlatformViewFactory(
        private val onCreate: (SurfaceViewRenderer) -> Unit,
    ) : PlatformViewFactory(StandardMessageCodec.INSTANCE) {
        override fun create(context: Context, viewId: Int, args: Any?): PlatformView {
            return RemoteVideoPlatformView(context, onCreate)
        }
    }

    // The MethodChannel that will the communication between Flutter and native Android
    //
    // This local reference serves to register the plugin with the Flutter Engine and unregister it
    // when the Flutter Engine is detached from the Activity
    private lateinit var channel: MethodChannel
    private lateinit var applicationContext: Context
    private var observedRoom: Room? = null
    private var lastJoinedMember: LocalRoomMember? = null
    private val joinedMembersById = mutableMapOf<String, LocalRoomMember>()
    private var audioSource: Any? = null
    private var audioStream: Any? = null
    private var audioPublication: RoomPublication? = null
    private var videoStream: LocalStream? = null
    private var videoPublication: RoomPublication? = null
    private var remoteVideoRenderer: SurfaceViewRenderer? = null
    private val localDataStreamsById = mutableMapOf<String, Any>()
    private val localDataWritersById = mutableMapOf<String, Any>()
    private val boundRemoteDataSubscriptions = mutableSetOf<String>()
    private val knownPublicationIds = mutableSetOf<String>()
    private val mainHandler = Handler(Looper.getMainLooper())
    private var contextHandlersRegistered = false

    private fun clearRuntimeState() {
        observedRoom = null
        lastJoinedMember = null
        joinedMembersById.clear()
        knownPublicationIds.clear()
        audioSource = null
        audioStream = null
        audioPublication = null
        videoStream = null
        videoPublication = null
        remoteVideoRenderer = null
        localDataStreamsById.clear()
        localDataWritersById.clear()
        boundRemoteDataSubscriptions.clear()
    }

    private fun disposeNativeContextIfAvailable() {
        runCatching {
            val dispose = SkyWayContext::class.java.methods.firstOrNull {
                it.name == "dispose" && it.parameterCount == 0
            }
            dispose?.invoke(null)
        }
        contextHandlersRegistered = false
    }

    private fun emitContextEvent(event: String, data: Map<String, Any?> = emptyMap()) {
        mainHandler.post {
            channel.invokeMethod(
                "onContextEvent",
                mapOf(
                    "event" to event,
                    "data" to data,
                ),
            )
        }
    }

    private fun extractErrorMessage(raw: Any?): String {
        if (raw == null) return "unknown error"
        return runCatching {
            val message = raw.javaClass.methods.firstOrNull {
                it.name == "getMessage" && it.parameterCount == 0
            }?.invoke(raw)
            message?.toString() ?: raw.toString()
        }.getOrElse {
            raw.toString()
        }
    }

    private fun bindContextHandler(methodName: String, event: String) {
        val method = SkyWayContext::class.java.methods.firstOrNull {
            it.name == methodName && it.parameterCount == 1
        } ?: return

        val parameterTypeName = method.parameterTypes.firstOrNull()?.name ?: return
        runCatching {
            when {
                parameterTypeName.contains("Function0") -> {
                    val callback = object : kotlin.jvm.functions.Function0<Unit> {
                        override fun invoke() {
                            emitContextEvent(event)
                        }
                    }
                    method.invoke(null, callback)
                }

                parameterTypeName.contains("Function1") -> {
                    val callback = object : kotlin.jvm.functions.Function1<Any?, Unit> {
                        override fun invoke(error: Any?) {
                            emitContextEvent(
                                event,
                                mapOf("message" to extractErrorMessage(error)),
                            )
                        }
                    }
                    method.invoke(null, callback)
                }
            }
        }
    }

    private fun registerContextHandlersIfNeeded() {
        if (contextHandlersRegistered) return
        contextHandlersRegistered = true
        bindContextHandler("setOnErrorHandler", "contextOnError")
        bindContextHandler("setOnStartReconnectHandler", "contextOnStartReconnect")
        bindContextHandler("setOnReconnectSuccessHandler", "contextOnReconnectSuccess")
    }

    private fun attachRemoteVideoIfPossible(subscription: RoomSubscription): Boolean {
        val renderer = remoteVideoRenderer ?: return false
        try {
            val stream = subscription.javaClass.getMethod("getStream").invoke(subscription) ?: return false
            val contentType = stream.javaClass.getMethod("getContentType").invoke(stream)
                ?.toString()
                ?.lowercase() ?: return false
            if (!contentType.contains("video")) return false

            val addRendererMethod = stream.javaClass.methods.firstOrNull {
                it.name == "addRenderer" && it.parameterTypes.size == 1
            } ?: return false
            addRendererMethod.invoke(stream, renderer)
            return true
        } catch (_: Exception) {
            // Remote stream or renderer may be unavailable depending on timing.
            return false
        }
    }

    private fun bindRemoteDataHandlerIfPossible(subscription: RoomSubscription, room: Room) {
        if (!boundRemoteDataSubscriptions.add(subscription.id)) {
            return
        }
        val stream = runCatching {
            subscription.javaClass.getMethod("getStream").invoke(subscription)
        }.getOrNull() ?: run {
            boundRemoteDataSubscriptions.remove(subscription.id)
            return
        }

        val contentType = runCatching {
            stream.javaClass.getMethod("getContentType").invoke(stream)?.toString()?.lowercase()
        }.getOrNull() ?: run {
            boundRemoteDataSubscriptions.remove(subscription.id)
            return
        }
        if (!contentType.contains("data")) {
            return
        }

        val setters = stream.javaClass.methods.filter {
            it.name in setOf("setOnDataHandler", "setOnStringHandler", "setOnMessageHandler") &&
                it.parameterCount == 1
        }
        if (setters.isEmpty()) {
            boundRemoteDataSubscriptions.remove(subscription.id)
            return
        }

        val emitData: (Any?) -> Unit = { raw ->
            emitRoomEvent(
                "roomDataStreamDidReceive",
                room,
                mapOf(
                    "subscriptionId" to subscription.id,
                    "data" to extractDataMessage(raw),
                ),
            )
        }

        for (setter in setters) {
            val callbackType = setter.parameterTypes.firstOrNull() ?: continue
            val callback: Any = when {
                callbackType.name.contains("Function1") -> {
                    object : kotlin.jvm.functions.Function1<Any?, Unit> {
                        override fun invoke(raw: Any?) {
                            emitData(raw)
                        }
                    }
                }

                callbackType.name.contains("Function2") -> {
                    object : kotlin.jvm.functions.Function2<Any?, Any?, Unit> {
                        override fun invoke(arg1: Any?, arg2: Any?) {
                            emitData(arg2 ?: arg1)
                        }
                    }
                }

                callbackType.isInterface -> {
                    Proxy.newProxyInstance(
                        callbackType.classLoader,
                        arrayOf(callbackType),
                    ) { _, method, args ->
                        if (method?.name !in setOf("toString", "hashCode", "equals")) {
                            emitData(args?.lastOrNull { it != null })
                        }
                        null
                    }
                }

                else -> continue
            }

            val bound = runCatching {
                setter.invoke(stream, callback)
                true
            }.getOrDefault(false)
            if (bound) {
                return
            }
        }

        boundRemoteDataSubscriptions.remove(subscription.id)
    }

    private fun extractDataMessage(raw: Any?): String {
        if (raw == null) {
            return ""
        }
        if (raw is String) {
            return raw
        }
        if (raw is ByteArray) {
            val text = raw.toString(Charsets.UTF_8)
            if (text.isNotEmpty()) {
                return text
            }
            return Base64.encodeToString(raw, Base64.NO_WRAP)
        }
        if (raw is ByteBuffer) {
            val copy = raw.duplicate()
            val bytes = ByteArray(copy.remaining())
            copy.get(bytes)
            val text = bytes.toString(Charsets.UTF_8)
            if (text.isNotEmpty()) {
                return text
            }
            return Base64.encodeToString(bytes, Base64.NO_WRAP)
        }
        return extractErrorMessage(raw)
    }

    private fun findSubscription(subscriptionId: String): RoomSubscription? {
        val room = observedRoom
        if (room != null) {
            room.subscriptions.firstOrNull { it.id == subscriptionId }?.let { return it }
        }
        return lastJoinedMember?.subscriptions?.firstOrNull { it.id == subscriptionId }
    }

    private fun resolveMember(memberId: String?): LocalRoomMember? {
        if (!memberId.isNullOrBlank()) {
            joinedMembersById[memberId]?.let { return it }
        }
        return lastJoinedMember
    }

    private fun publishAudio(member: LocalRoomMember, result: Result) {
        runAsync("PUBLISH_AUDIO_FAILED", result) {
            ensurePermissionGranted(Manifest.permission.RECORD_AUDIO, "Microphone")
            try {
                val sourceClass = Class.forName("com.ntt.skyway.core.content.local.source.AudioSource")
                val sourceConstructor = sourceClass.getDeclaredConstructor()
                sourceConstructor.isAccessible = true
                val source = sourceConstructor.newInstance()
                val streamAny = sourceClass.getMethod("createStream").invoke(source)
                val stream = streamAny as? LocalStream
                    ?: throw Exception("Audio stream is not LocalStream")

                val publication = member.publish(stream)
                    ?: throw Exception("Publication is null")

                this.audioSource = source
                this.audioStream = stream
                this.audioPublication = publication

                mapOf(
                    "publicationId" to publication.id,
                    "state" to publication.state.name.lowercase(),
                    "type" to publication.type.name.lowercase(),
                )
            } catch (e: Exception) {
                throw Exception("Failed to publish audio: ${e.message}")
            }
        }
    }

    private fun publishVideo(member: LocalRoomMember, result: Result) {
        runAsync("PUBLISH_VIDEO_FAILED", result) {
            ensurePermissionGranted(Manifest.permission.CAMERA, "Camera")
            val device = CameraSource.getFrontCameras(applicationContext).firstOrNull()
                ?: throw Exception("No front camera available")

            val options = CameraSource.CapturingOptions(640, 640)
            CameraSource.startCapturing(applicationContext, device, options)

            val stream = CameraSource.createStream()
            val publication = member.publish(stream)
                ?: throw Exception("Publication is null")

            this.videoStream = stream
            this.videoPublication = publication

            mapOf(
                "publicationId" to publication.id,
                "state" to publication.state.name.lowercase(),
                "type" to publication.type.name.lowercase(),
            )
        }
    }

    private data class LocalDataStreamBundle(
        val stream: LocalStream,
        val writer: Any,
    )

    private fun createLocalDataStream(): LocalDataStreamBundle {
        val sourceClassCandidates = listOf(
            "com.ntt.skyway.core.content.local.source.DataSource",
            "com.ntt.skyway.core.content.local.source.StringDataSource",
            "com.ntt.skyway.core.content.local.source.ByteDataSource",
        )

        for (className in sourceClassCandidates) {
            val stream = runCatching {
                val sourceClass = Class.forName(className)
                val source = sourceClass.getDeclaredConstructor().newInstance()
                val created = sourceClass.getMethod("createStream").invoke(source)
                Pair(created, source)
            }.getOrNull()
            if (stream?.first is LocalStream && stream.second != null) {
                return LocalDataStreamBundle(
                    stream = stream.first as LocalStream,
                    writer = stream.second,
                )
            }
        }

        val streamClassCandidates = listOf(
            "com.ntt.skyway.core.content.local.LocalDataStream",
            "com.ntt.skyway.core.content.local.DataStream",
        )

        for (className in streamClassCandidates) {
            val stream = runCatching {
                val streamClass = Class.forName(className)
                streamClass.getDeclaredConstructor().newInstance()
            }.getOrNull()
            if (stream is LocalStream) {
                return LocalDataStreamBundle(stream = stream, writer = stream)
            }
        }

        throw Exception("No supported local data stream implementation")
    }

    private fun publishData(member: LocalRoomMember, streamId: String?, result: Result) {
        runAsync("PUBLISH_DATA_FAILED", result) {
            val bundle = createLocalDataStream()
            val publication = member.publish(bundle.stream)
                ?: throw Exception("Publication is null")

            if (!streamId.isNullOrBlank()) {
                localDataStreamsById[streamId] = bundle.stream
                localDataWritersById[streamId] = bundle.writer
            }

            mapOf(
                "publicationId" to publication.id,
                "state" to publication.state.name.lowercase(),
                "type" to publication.type.name.lowercase(),
            )
        }
    }

    private fun publish(stream: String, streamId: String?, memberId: String?, result: Result) {
        val member = resolveMember(memberId)
        if (member == null) {
            result.error("INVALID_STATE", "Not joined to any room", null)
            return
        }

        when (stream) {
            "audio" -> publishAudio(member, result)
            "video" -> publishVideo(member, result)
            "data" -> publishData(member, streamId, result)
            else -> result.error("INVALID_ARGUMENT", "Unsupported stream: $stream", null)
        }
    }

    private fun ensurePermissionGranted(permission: String, label: String) {
        val granted = ContextCompat.checkSelfPermission(
            applicationContext,
            permission,
        ) == PackageManager.PERMISSION_GRANTED
        if (!granted) {
            throw Exception("$label permission is not granted")
        }
    }

    private fun normalizedRoomType(raw: String?): String {
        val value = raw?.trim()?.lowercase() ?: "p2p"
        return when {
            value.contains("sfu") -> "sfu"
            value.contains("p2p") -> "p2p"
            else -> value
        }
    }

    private data class StreamDescriptor(
        val type: String,
        val streamId: String?,
    )

    private fun resolveStreamDescriptor(raw: Any?): StreamDescriptor? {
        return when (raw) {
            is String -> StreamDescriptor(type = raw, streamId = null)
            is Map<*, *> -> {
                val type = raw["type"]?.toString()
                if (type.isNullOrBlank()) {
                    null
                } else {
                    StreamDescriptor(type = type, streamId = raw["streamId"]?.toString())
                }
            }
            else -> null
        }?.let {
            val normalizedType = it.type.trim().lowercase()
            if (normalizedType.isEmpty()) null
            else it.copy(type = normalizedType)
        }
    }

    private fun writeToLocalDataStream(streamId: String, data: String): Boolean {
        val stream = localDataStreamsById[streamId] ?: return false
        val writer = localDataWritersById[streamId] ?: stream
        if (invokeDataWrite(writer, data)) {
            return true
        }
        if (writer !== stream && invokeDataWrite(stream, data)) {
            return true
        }
        return false
    }

    private fun invokeDataWrite(target: Any, data: String): Boolean {
        val bytes = data.toByteArray(Charsets.UTF_8)
        val byteBuffer = ByteBuffer.wrap(bytes)
        val methodNames = setOf("writeString", "write", "send", "sendString", "writeData")

        val methods = target.javaClass.methods.filter {
            it.name in methodNames && it.parameterCount == 1
        }
        for (method in methods) {
            val parameterType = method.parameterTypes.firstOrNull() ?: continue
            val argument: Any = when {
                parameterType == String::class.java -> data
                parameterType == ByteArray::class.java -> bytes
                parameterType.name == "java.nio.ByteBuffer" -> byteBuffer
                else -> continue
            }

            val ok = runCatching {
                method.invoke(target, argument)
                true
            }.getOrDefault(false)
            if (ok) {
                return true
            }
        }
        return false
    }

    private fun invokeMemberActionWithSingleArg(
        member: LocalRoomMember,
        methodName: String,
        argument: Any,
    ): Boolean {
        val method = member.javaClass.methods.firstOrNull { candidate ->
            candidate.name == methodName &&
                candidate.parameterCount == 1 &&
                candidate.parameterTypes[0].isAssignableFrom(argument.javaClass)
        } ?: return false

        method.invoke(member, argument)
        return true
    }

    private fun unpublishPublication(
        member: LocalRoomMember,
        publicationId: String,
    ) {
        val room = observedRoom
        val publication = room?.publications?.firstOrNull { it.id == publicationId }
            ?: member.publications.firstOrNull { it.id == publicationId }
            ?: throw Exception("Publication not found: $publicationId")

        if (invokeMemberActionWithSingleArg(member, "unpublish", publication)) {
            return
        }

        if (invokeMemberActionWithSingleArg(member, "unpublish", publicationId)) {
            return
        }

        throw Exception("Unsupported unpublish API")
    }

    private fun unsubscribePublication(
        member: LocalRoomMember,
        subscriptionId: String,
    ) {
        val room = observedRoom
        val subscription = room?.subscriptions?.firstOrNull { it.id == subscriptionId }
            ?: member.subscriptions.firstOrNull { it.id == subscriptionId }
            ?: throw Exception("Subscription not found: $subscriptionId")

        if (invokeMemberActionWithSingleArg(member, "unsubscribe", subscription)) {
            return
        }

        if (invokeMemberActionWithSingleArg(member, "unsubscribe", subscriptionId)) {
            return
        }

        throw Exception("Unsupported unsubscribe API")
    }

    private fun runSetup(
        errorCode: String,
        result: Result,
        block: suspend () -> Boolean
    ) {
        CoroutineScope(Dispatchers.Main).launch {
            try {
                val ok = block()
                if (ok) {
                    registerContextHandlersIfNeeded()
                }
                result.success(ok)
            } catch (e: Exception) {
                result.error(errorCode, e.message, null)
            }
        }
    }

    private fun runAsync(
        errorCode: String,
        result: Result,
        block: suspend () -> Any?
    ) {
        CoroutineScope(Dispatchers.Main).launch {
            try {
                result.success(block())
            } catch (e: Exception) {
                result.error(errorCode, e.message, null)
            }
        }
    }

    private fun roomSnapshot(room: Room): Map<String, Any?> {
        return mapOf(
            "id" to room.id,
            "name" to room.name,
            "type" to room.type.name.lowercase(),
            "metadata" to room.metadata,
            "state" to room.state.name.lowercase(),
            "memberCount" to room.members.size,
            "publicationCount" to room.publications.size,
            "subscriptionCount" to room.subscriptions.size,
        )
    }

    private fun memberSnapshot(member: LocalRoomMember, room: Room): Map<String, Any?> {
        return mapOf(
            "id" to member.id,
            "name" to member.name,
            "metadata" to member.metadata,
            "side" to member.side.name.lowercase(),
            "state" to member.state.name.lowercase(),
            "publicationCount" to member.publications.size,
            "subscriptionCount" to member.subscriptions.size,
            "roomId" to room.id,
            "roomName" to room.name,
            "roomType" to room.type.name.lowercase(),
        )
    }

    private fun roomMemberSnapshot(member: RoomMember): Map<String, Any?> {
        return mapOf(
            "id" to member.id,
            "name" to member.name,
            "metadata" to member.metadata,
            "side" to member.side.name.lowercase(),
            "state" to member.state.name.lowercase(),
        )
    }

    private fun publicationSnapshot(publication: RoomPublication): Map<String, Any?> {
        return mapOf(
            "id" to publication.id,
            "metadata" to publication.metadata,
            "state" to publication.state.name.lowercase(),
            "type" to publication.type.name.lowercase(),
            "publisherId" to publication.publisher?.id,
        )
    }

    private fun normalizeStreamType(raw: String?): String? {
        val value = raw?.trim()?.lowercase() ?: return null
        if (value.isEmpty()) return null
        return when {
            value.contains("audio") -> "audio"
            value.contains("video") -> "video"
            value.contains("data") -> "data"
            Regex("rawvalue:\\s*0").containsMatchIn(value) -> "audio"
            Regex("rawvalue:\\s*1").containsMatchIn(value) -> "data"
            Regex("rawvalue:\\s*2").containsMatchIn(value) -> "video"
            else -> value
        }
    }

    private fun resolveSubscriptionType(subscription: RoomSubscription): String {
        val streamType = runCatching {
            val stream = subscription.javaClass.getMethod("getStream").invoke(subscription)
            val contentType = stream?.javaClass
                ?.getMethod("getContentType")
                ?.invoke(stream)
                ?.toString()
            normalizeStreamType(contentType)
        }.getOrNull()
        if (!streamType.isNullOrBlank()) {
            return streamType
        }

        val publicationType = normalizeStreamType(
            runCatching { subscription.publication.type.name }.getOrNull(),
        )
        return publicationType ?: "unknown"
    }

    private fun subscriptionSnapshot(subscription: RoomSubscription): Map<String, Any?> {
        return mapOf(
            "id" to subscription.id,
            "state" to subscription.state.name.lowercase(),
            "publicationId" to subscription.publication.id,
            "subscriberId" to subscription.subscriber?.id,
            "type" to resolveSubscriptionType(subscription),
        )
    }

    private fun emitRoomEvent(event: String, room: Room, data: Map<String, Any?> = emptyMap()) {
        val payload = mapOf(
            "event" to event,
            "room" to roomSnapshot(room),
            "data" to data,
        )
        mainHandler.post {
            channel.invokeMethod("onRoomEvent", payload)
        }
    }

    private fun observeRoom(room: Room) {
        if (observedRoom === room) {
            return
        }

        observedRoom = room
        knownPublicationIds.clear()
        knownPublicationIds.addAll(room.publications.map { it.id })
        room.onClosedHandler = {
            emitRoomEvent("roomDidClose", room)
        }
        room.onMetadataUpdatedHandler = { metadata ->
            emitRoomEvent("roomDidUpdateMetadata", room, mapOf("metadata" to metadata))
        }
        room.onMemberListChangedHandler = {
            emitRoomEvent("roomMemberListDidChange", room, mapOf("memberCount" to room.members.size))
        }
        room.onMemberJoinedHandler = { member ->
            emitRoomEvent("roomMemberDidJoin", room, roomMemberSnapshot(member))
        }
        room.onMemberLeftHandler = { member ->
            emitRoomEvent("roomMemberDidLeave", room, roomMemberSnapshot(member))
        }
        room.onMemberMetadataUpdatedHandler = { member, metadata ->
            emitRoomEvent(
                "roomMemberMetadataDidUpdate",
                room,
                roomMemberSnapshot(member) + mapOf("metadata" to metadata),
            )
        }
        room.onPublicationListChangedHandler = {
            val currentIds = room.publications.map { it.id }.toSet()
            val addedIds = currentIds - knownPublicationIds
            val removedIds = knownPublicationIds - currentIds

            for (publicationId in addedIds) {
                val publication = room.publications.firstOrNull { it.id == publicationId }
                if (publication != null) {
                    emitRoomEvent("roomDidPublishStream", room, publicationSnapshot(publication))
                }
            }

            for (publicationId in removedIds) {
                emitRoomEvent(
                    "roomDidUnpublishStream",
                    room,
                    mapOf("publicationId" to publicationId),
                )
            }

            knownPublicationIds.clear()
            knownPublicationIds.addAll(currentIds)

            emitRoomEvent(
                "roomPublicationListDidChange",
                room,
                mapOf("publicationCount" to room.publications.size),
            )
        }
        room.onStreamPublishedHandler = { publication ->
            knownPublicationIds.add(publication.id)
            emitRoomEvent("roomDidPublishStream", room, publicationSnapshot(publication))
        }
        room.onStreamUnpublishedHandler = { publication ->
            knownPublicationIds.remove(publication.id)
            emitRoomEvent("roomDidUnpublishStream", room, publicationSnapshot(publication))
        }
        room.onPublicationEnabledHandler = { publication ->
            emitRoomEvent("roomPublicationDidEnable", room, publicationSnapshot(publication))
        }
        room.onPublicationDisabledHandler = { publication ->
            emitRoomEvent("roomPublicationDidDisable", room, publicationSnapshot(publication))
        }
        room.onPublicationMetadataUpdatedHandler = { publication, metadata ->
            emitRoomEvent(
                "roomPublicationMetadataDidUpdate",
                room,
                publicationSnapshot(publication) + mapOf("metadata" to metadata),
            )
        }
        room.onSubscriptionListChangedHandler = {
            emitRoomEvent(
                "roomSubscriptionListDidChange",
                room,
                mapOf("subscriptionCount" to room.subscriptions.size),
            )
        }
        room.onPublicationSubscribedHandler = { subscription ->
            bindRemoteDataHandlerIfPossible(subscription, room)
            emitRoomEvent("roomDidSubscribePublication", room, subscriptionSnapshot(subscription))
        }
        room.onPublicationUnsubscribedHandler = { subscription ->
            emitRoomEvent("roomDidUnsubscribePublication", room, subscriptionSnapshot(subscription))
        }
        room.onErrorHandler = { error ->
            emitRoomEvent("roomDidError", room, mapOf("message" to (error.message ?: "unknown error")))
        }
    }

    override fun onAttachedToEngine(flutterPluginBinding: FlutterPlugin.FlutterPluginBinding) {
        applicationContext = flutterPluginBinding.applicationContext
        channel = MethodChannel(flutterPluginBinding.binaryMessenger, "skyway_flutter")
        channel.setMethodCallHandler(this)
        flutterPluginBinding.platformViewRegistry.registerViewFactory(
            "skyway_flutter/remote_video_view",
            RemoteVideoPlatformViewFactory { renderer ->
                remoteVideoRenderer = renderer
            },
        )
    }

    override fun onMethodCall(
        call: MethodCall,
        result: Result
    ) {
        when (call.method) {
            "setup" -> {
                val token = call.argument<String>("token")
                if (token.isNullOrBlank()) {
                    result.error("INVALID_ARGUMENT", "token is required", null)
                    return
                }

                runSetup("SETUP_FAILED", result) {
                    val options = SkyWayContext.Options()
                    SkyWayContext.setup(applicationContext, token, options)
                }
            }

            "setupForDev" -> {
                val appId = call.argument<String>("appId")
                val secretKey = call.argument<String>("secretKey")
                if (appId.isNullOrBlank() || secretKey.isNullOrBlank()) {
                    result.error("INVALID_ARGUMENT", "appId and secretKey are required", null)
                    return
                }

                runSetup("SETUP_FOR_DEV_FAILED", result) {
                    val options = SkyWayContext.Options()
                    SkyWayContext.setupForDev(applicationContext, appId, secretKey, options)
                }
            }

            "isSetup" -> {
                result.success(SkyWayContext.isSetup)
            }

            "dispose" -> {
                runAsync("DISPOSE_FAILED", result) {
                    disposeNativeContextIfAvailable()
                    clearRuntimeState()
                    true
                }
            }

            "findOrCreateRoom" -> {
                val name = call.argument<String>("name")
                val type = normalizedRoomType(call.argument<String>("type"))
                if (name.isNullOrBlank()) {
                    result.error("INVALID_ARGUMENT", "name is required", null)
                    return
                }

                runAsync("FIND_OR_CREATE_ROOM_FAILED", result) {
                    val room = when (type) {
                        "sfu" -> SFURoom.findOrCreate(name = name)
                        else -> P2PRoom.findOrCreate(name = name)
                    } ?: throw Exception("Room is null")
                    observeRoom(room)
                    roomSnapshot(room)
                }
            }

            "joinRoom" -> {
                val roomName = call.argument<String>("roomName")
                val type = normalizedRoomType(call.argument<String>("type"))
                val memberName = call.argument<String>("memberName")
                val memberMetadata = call.argument<String>("memberMetadata")
                if (roomName.isNullOrBlank()) {
                    result.error("INVALID_ARGUMENT", "roomName is required", null)
                    return
                }

                runAsync("JOIN_ROOM_FAILED", result) {
                    val memberInit = RoomMember.Init(
                        name = memberName,
                        metadata = memberMetadata,
                    )

                    val room: Room
                    val member: LocalRoomMember
                    when (type) {
                        "sfu" -> {
                            val sfuRoom = SFURoom.findOrCreate(name = roomName)
                                ?: throw Exception("Room is null")
                            room = sfuRoom
                            member = sfuRoom.join(memberInit)
                                ?: throw Exception("Member is null")
                        }

                        else -> {
                            val p2pRoom = P2PRoom.findOrCreate(name = roomName)
                                ?: throw Exception("Room is null")
                            room = p2pRoom
                            member = p2pRoom.join(memberInit)
                                ?: throw Exception("Member is null")
                        }
                    }
                    observeRoom(room)
                    lastJoinedMember = member
                    joinedMembersById[member.id] = member
                    memberSnapshot(member, room)
                }
            }

            "leaveRoom" -> {
                val member = lastJoinedMember
                if (member == null) {
                    result.error("INVALID_STATE", "Not joined to any room", null)
                    return
                }

                runAsync("LEAVE_ROOM_FAILED", result) {
                    member.leave()
                    clearRuntimeState()
                    true
                }
            }

            "publishAudio" -> {
                publish(stream = "audio", streamId = null, memberId = null, result = result)
            }

            "publishVideo" -> {
                publish(stream = "video", streamId = null, memberId = null, result = result)
            }

            "publish" -> {
                val descriptor = resolveStreamDescriptor(call.argument<Any?>("stream"))
                if (descriptor == null) {
                    result.error("INVALID_ARGUMENT", "stream is required", null)
                    return
                }
                val memberId = call.argument<String>("memberId")
                publish(
                    stream = descriptor.type,
                    streamId = descriptor.streamId,
                    memberId = memberId,
                    result = result,
                )
            }

            "subscribePublication" -> {
                val publicationId = call.argument<String>("publicationId")
                val memberId = call.argument<String>("memberId")
                val member = resolveMember(memberId)
                val room = observedRoom
                if (publicationId.isNullOrBlank()) {
                    result.error("INVALID_ARGUMENT", "publicationId is required", null)
                    return
                }
                if (member == null || room == null) {
                    result.error("INVALID_STATE", "Not joined to any room", null)
                    return
                }

                runAsync("SUBSCRIBE_PUBLICATION_FAILED", result) {
                    val publication = room.publications.firstOrNull { it.id == publicationId }
                        ?: throw Exception("Publication not found: $publicationId")

                    val existing = room.subscriptions.firstOrNull {
                        it.publication.id == publication.id && it.subscriber?.id == member.id
                    }

                    val subscription = existing ?: member.subscribe(publication)
                        ?: throw Exception("Subscription is null")

                    bindRemoteDataHandlerIfPossible(subscription, room)
                    attachRemoteVideoIfPossible(subscription)

                    subscriptionSnapshot(subscription)
                }
            }

            "unpublishPublication" -> {
                val publicationId = call.argument<String>("publicationId")
                val memberId = call.argument<String>("memberId")
                val member = resolveMember(memberId)
                if (publicationId.isNullOrBlank()) {
                    result.error("INVALID_ARGUMENT", "publicationId is required", null)
                    return
                }
                if (member == null) {
                    result.error("INVALID_STATE", "Not joined to any room", null)
                    return
                }

                runAsync("UNPUBLISH_PUBLICATION_FAILED", result) {
                    unpublishPublication(member, publicationId)
                    true
                }
            }

            "unsubscribePublication" -> {
                val subscriptionId = call.argument<String>("subscriptionId")
                val memberId = call.argument<String>("memberId")
                val member = resolveMember(memberId)
                if (subscriptionId.isNullOrBlank()) {
                    result.error("INVALID_ARGUMENT", "subscriptionId is required", null)
                    return
                }
                if (member == null) {
                    result.error("INVALID_STATE", "Not joined to any room", null)
                    return
                }

                runAsync("UNSUBSCRIBE_PUBLICATION_FAILED", result) {
                    unsubscribePublication(member, subscriptionId)
                    true
                }
            }

            "attachRemoteVideoStream" -> {
                val subscriptionId = call.argument<String>("subscriptionId")
                if (subscriptionId.isNullOrBlank()) {
                    result.error("INVALID_ARGUMENT", "subscriptionId is required", null)
                    return
                }

                runAsync("ATTACH_REMOTE_VIDEO_STREAM_FAILED", result) {
                    val subscription = findSubscription(subscriptionId)
                        ?: throw Exception("Subscription not found: $subscriptionId")
                    attachRemoteVideoIfPossible(subscription)
                }
            }

            "writeDataStream" -> {
                val streamId = call.argument<String>("streamId")
                val data = call.argument<String>("data")
                if (streamId.isNullOrBlank() || data == null) {
                    result.error("INVALID_ARGUMENT", "streamId and data are required", null)
                    return
                }

                runAsync("WRITE_DATA_STREAM_FAILED", result) {
                    if (!writeToLocalDataStream(streamId, data)) {
                        throw Exception("Data stream not found or write method unavailable: $streamId")
                    }
                    true
                }
            }

            "listPublications" -> {
                val room = observedRoom
                val member = lastJoinedMember
                if (room == null || member == null) {
                    result.error("INVALID_STATE", "Not joined to any room", null)
                    return
                }

                runAsync("LIST_PUBLICATIONS_FAILED", result) {
                    room.publications.map { publication ->
                        mapOf(
                            "publicationId" to publication.id,
                            "publisherId" to publication.publisher?.id,
                            "state" to publication.state.name.lowercase(),
                            "type" to publication.type.name.lowercase(),
                        )
                    }
                }
            }

            else -> {
                result.notImplemented()
            }
        }
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        clearRuntimeState()
        channel.setMethodCallHandler(null)
    }
}
