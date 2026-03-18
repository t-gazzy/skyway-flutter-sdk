package com.example.skyway_flutter

import android.content.Context
import com.ntt.skyway.core.SkyWayContext
import com.ntt.skyway.room.Room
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

/** SkywayFlutterPlugin */
class SkywayFlutterPlugin :
    FlutterPlugin,
    MethodCallHandler {
    // The MethodChannel that will the communication between Flutter and native Android
    //
    // This local reference serves to register the plugin with the Flutter Engine and unregister it
    // when the Flutter Engine is detached from the Activity
    private lateinit var channel: MethodChannel
    private lateinit var applicationContext: Context

    private fun runSetup(
        errorCode: String,
        result: Result,
        block: suspend () -> Boolean
    ) {
        CoroutineScope(Dispatchers.Main).launch {
            try {
                result.success(block())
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

    override fun onAttachedToEngine(flutterPluginBinding: FlutterPlugin.FlutterPluginBinding) {
        applicationContext = flutterPluginBinding.applicationContext
        channel = MethodChannel(flutterPluginBinding.binaryMessenger, "skyway_flutter")
        channel.setMethodCallHandler(this)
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

            "findOrCreateRoom" -> {
                val name = call.argument<String>("name")
                val type = call.argument<String>("type") ?: "p2p"
                if (name.isNullOrBlank()) {
                    result.error("INVALID_ARGUMENT", "name is required", null)
                    return
                }

                runAsync("FIND_OR_CREATE_ROOM_FAILED", result) {
                    val room = when (type) {
                        "sfu" -> SFURoom.findOrCreate(name = name)
                        else -> P2PRoom.findOrCreate(name = name)
                    } ?: throw Exception("Room is null")
                    roomSnapshot(room)
                }
            }

            "joinRoom" -> {
                val roomName = call.argument<String>("roomName")
                val type = call.argument<String>("type") ?: "p2p"
                val memberName = call.argument<String>("memberName")
                val memberMetadata = call.argument<String>("memberMetadata")
                if (roomName.isNullOrBlank()) {
                    result.error("INVALID_ARGUMENT", "roomName is required", null)
                    return
                }

                runAsync("JOIN_ROOM_FAILED", result) {
                    val room = when (type) {
                        "sfu" -> SFURoom.findOrCreate(name = roomName)
                        else -> P2PRoom.findOrCreate(name = roomName)
                    } ?: throw Exception("Room is null")

                    val memberInit = RoomMember.Init(
                        name = memberName,
                        metadata = memberMetadata,
                    )
                    val member = room.join(memberInit) ?: throw Exception("Member is null")
                    memberSnapshot(member, room)
                }
            }

            else -> {
                result.notImplemented()
            }
        }
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        channel.setMethodCallHandler(null)
    }
}
