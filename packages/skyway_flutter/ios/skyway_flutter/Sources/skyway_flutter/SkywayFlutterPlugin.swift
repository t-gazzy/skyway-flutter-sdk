import Flutter
import SkyWayRoom
import AVFoundation
import UIKit

public class SkywayFlutterPlugin: NSObject, FlutterPlugin, RemoteDataStreamDelegate {

  private final class ContextEventDelegate: NSObject, ContextDelegate {
    private let emit: (_ event: String, _ data: [String: Any]) -> Void

    init(emit: @escaping (_ event: String, _ data: [String: Any]) -> Void) {
      self.emit = emit
    }

    func startReconnecting() {
      emit("contextOnStartReconnect", [:])
    }

    func reconnectingSucceeded() {
      emit("contextOnReconnectSuccess", [:])
    }

    func fatalErrorOccurred(_ error: NSError) {
      emit("contextOnError", ["message": error.localizedDescription])
    }
  }

  private final class RemoteVideoPlatformViewFactory: NSObject, FlutterPlatformViewFactory {
    private let onCreateView: (VideoView) -> Void

    init(onCreateView: @escaping (VideoView) -> Void) {
      self.onCreateView = onCreateView
      super.init()
    }

    func create(
      withFrame frame: CGRect,
      viewIdentifier viewId: Int64,
      arguments args: Any?
    ) -> FlutterPlatformView {
      RemoteVideoPlatformView(frame: frame, onCreateView: onCreateView)
    }

    func createArgsCodec() -> FlutterMessageCodec & NSObjectProtocol {
      FlutterStandardMessageCodec.sharedInstance()
    }
  }

  private final class RemoteVideoPlatformView: NSObject, FlutterPlatformView {
    private let videoView: VideoView

    init(frame: CGRect, onCreateView: @escaping (VideoView) -> Void) {
      self.videoView = VideoView(frame: frame)
      super.init()
      onCreateView(videoView)
    }

    func view() -> UIView {
      videoView
    }
  }

  private final class RoomEventDelegate: NSObject, RoomDelegate {
    private let emit: (_ event: String, _ room: Room, _ data: [String: Any]) -> Void

    init(emit: @escaping (_ event: String, _ room: Room, _ data: [String: Any]) -> Void) {
      self.emit = emit
      super.init()
    }

    func roomDidClose(_ room: Room) {
      emit("roomDidClose", room, [:])
    }

    func room(_ room: Room, didUpdateMetadata metadata: String) {
      emit("roomDidUpdateMetadata", room, ["metadata": metadata])
    }

    func roomMemberListDidChange(_ room: Room) {
      emit("roomMemberListDidChange", room, ["memberCount": room.members.count])
    }

    func room(_ room: Room, memberDidJoin member: RoomMember) {
      emit("roomMemberDidJoin", room, [:])
    }

    func room(_ room: Room, memberDidLeave member: RoomMember) {
      emit("roomMemberDidLeave", room, [:])
    }

    func room(_ room: Room, member: RoomMember, metadataDidUpdate metadata: String) {
      emit("roomMemberMetadataDidUpdate", room, ["metadata": metadata])
    }

    func roomPublicationListDidChange(_ room: Room) {
      emit("roomPublicationListDidChange", room, ["publicationCount": room.publications.count])
    }

    func room(_ room: Room, didPublishStreamOf publication: RoomPublication) {
      emit("roomDidPublishStream", room, [
        "publicationId": publication.id,
        "publisherId": publication.publisher?.id ?? "",
      ])
    }

    func room(_ room: Room, didUnpublishStreamOf publication: RoomPublication) {
      emit("roomDidUnpublishStream", room, ["publicationId": publication.id])
    }

    func room(_ room: Room, publicationDidChangeToEnabled publication: RoomPublication) {
      emit("roomPublicationDidEnable", room, ["publicationId": publication.id])
    }

    func room(_ room: Room, publicationDidChangeToDisabled publication: RoomPublication) {
      emit("roomPublicationDidDisable", room, ["publicationId": publication.id])
    }

    func room(_ room: Room, publication: RoomPublication, metadataDidUpdate metadata: String) {
      emit("roomPublicationMetadataDidUpdate", room, ["publicationId": publication.id, "metadata": metadata])
    }

    func roomSubscriptionListDidChange(_ room: Room) {
      emit("roomSubscriptionListDidChange", room, ["subscriptionCount": room.subscriptions.count])
    }

    func room(_ room: Room, didSubscribePublicationOf subscription: RoomSubscription) {
      emit("roomDidSubscribePublication", room, ["subscriptionId": subscription.id])
    }

    func room(_ room: Room, didUnsubscribePublicationOf subscription: RoomSubscription) {
      emit("roomDidUnsubscribePublication", room, ["subscriptionId": subscription.id])
    }
  }

  private var methodChannel: FlutterMethodChannel?
  private var roomDelegates: [String: RoomEventDelegate] = [:]
  private var knownPublicationIdsByRoom: [String: Set<String>] = [:]
  private var lastJoinedMember: LocalRoomMember?
  private var joinedMembersById: [String: LocalRoomMember] = [:]
  private var lastJoinedRoom: Room?
  private var audioSource: AudioSource?
  private var audioStream: LocalAudioStream?
  private var audioPublication: RoomPublication?
  private var videoSource: CameraVideoSource?
  private var videoStream: LocalVideoStream?
  private var videoPublication: RoomPublication?
  private var localDataStreamsById: [String: LocalDataStream] = [:]
  private weak var remoteVideoView: VideoView?
  private var lastRemoteVideoStream: RemoteVideoStream?
  private var remoteDataStreamsBySubscriptionId: [String: RemoteDataStream] = [:]
  private var roomIdByRemoteDataSubscriptionId: [String: String] = [:]
  private var contextHandlersRegistered = false
  private var contextEventDelegate: ContextEventDelegate?

  private func clearRuntimeState(clearDelegates: Bool) {
    if clearDelegates {
      if let room = lastJoinedRoom {
        room.delegate = nil
      }
      roomDelegates.removeAll()
      knownPublicationIdsByRoom.removeAll()
    }

    if let lastRemoteVideoStream, let remoteVideoView {
      lastRemoteVideoStream.detach(remoteVideoView)
    }

    videoSource?.stopCapturing()
    lastJoinedMember = nil
    joinedMembersById.removeAll()
    lastJoinedRoom = nil
    lastRemoteVideoStream = nil
    localDataStreamsById.removeAll()
    remoteDataStreamsBySubscriptionId.removeAll()
    roomIdByRemoteDataSubscriptionId.removeAll()
    audioSource = nil
    audioStream = nil
    audioPublication = nil
    videoSource = nil
    videoStream = nil
    videoPublication = nil
  }

  private func startCameraCapture(source: CameraVideoSource, device: AVCaptureDevice) async throws {
    try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
      source.startCapturing(with: device, options: nil) { error in
        if let error {
          continuation.resume(throwing: error)
        } else {
          continuation.resume(returning: ())
        }
      }
    }
  }

  private func attachRemoteVideoIfAvailable(_ stream: RemoteVideoStream) {
    lastRemoteVideoStream = stream
    guard let remoteVideoView else { return }
    stream.attach(remoteVideoView)
  }

  private func attachRemoteVideoStream(subscriptionId: String) -> Bool {
    guard let room = lastJoinedRoom else { return false }
    guard let subscription = room.subscriptions.first(where: { $0.id == subscriptionId }) else {
      return false
    }
    guard let remoteVideoStream = subscription.stream as? RemoteVideoStream else {
      return false
    }
    attachRemoteVideoIfAvailable(remoteVideoStream)
    return true
  }

  private func bindRemoteDataDelegateIfPossible(_ subscription: RoomSubscription, room: Room) {
    if remoteDataStreamsBySubscriptionId[subscription.id] != nil { return }
    guard let remoteDataStream = subscription.stream as? RemoteDataStream else { return }

    remoteDataStreamsBySubscriptionId[subscription.id] = remoteDataStream
    roomIdByRemoteDataSubscriptionId[subscription.id] = room.id
    remoteDataStream.delegate = self
  }

  private func unbindRemoteDataDelegate(subscriptionId: String) {
    if let remoteDataStream = remoteDataStreamsBySubscriptionId[subscriptionId] {
      remoteDataStream.delegate = nil
    }
    remoteDataStreamsBySubscriptionId[subscriptionId] = nil
    roomIdByRemoteDataSubscriptionId[subscriptionId] = nil
  }

  private func emitRemoteDataEvent(dataStream: RemoteDataStream, message: String) {
    guard
      let match = remoteDataStreamsBySubscriptionId.first(where: { $0.value === dataStream })
    else {
      return
    }

    let subscriptionId = match.key
    let room: Room?
    if
      let roomId = roomIdByRemoteDataSubscriptionId[subscriptionId],
      let lastJoinedRoom,
      lastJoinedRoom.id == roomId
    {
      room = lastJoinedRoom
    } else {
      room = lastJoinedRoom
    }

    guard let room else { return }
    emitRoomEvent("roomDataStreamDidReceive", room: room, data: [
      "subscriptionId": subscriptionId,
      "data": message,
    ])
  }

  public func dataStream(_ dataStream: RemoteDataStream, didReceive string: String) {
    emitRemoteDataEvent(dataStream: dataStream, message: string)
  }

  public func dataStream(_ dataStream: RemoteDataStream, didReceive data: Data) {
    if let text = String(data: data, encoding: .utf8) {
      emitRemoteDataEvent(dataStream: dataStream, message: text)
    } else {
      emitRemoteDataEvent(dataStream: dataStream, message: data.base64EncodedString())
    }
  }

  private func publishAudio(with member: LocalRoomMember, result: @escaping FlutterResult) {
    Task {
      do {
        let audioSource = MicrophoneAudioSource()
        let audioStream = audioSource.createStream()
        let publication = try await member.publish(audioStream, options: nil)

        self.audioSource = audioSource
        self.audioStream = audioStream
        self.audioPublication = publication

        result([
          "publicationId": publication.id,
          "state": "\(publication.state)",
          "type": "\(publication.type)",
        ])
      } catch {
        result(FlutterError(code: "PUBLISH_AUDIO_FAILED", message: error.localizedDescription, details: nil))
      }
    }
  }

  private func publishVideo(with member: LocalRoomMember, result: @escaping FlutterResult) {
    Task {
      do {
        let cameraSource = CameraVideoSource.shared()
        let cameras = CameraVideoSource.supportedCameras()
        let device = cameras.first(where: { $0.position == .front })
          ?? cameras.first

        guard let device else {
          result(FlutterError(code: "CAMERA_NOT_FOUND", message: "No supported camera device", details: nil))
          return
        }

        try await startCameraCapture(source: cameraSource, device: device)
        let stream = cameraSource.createStream()
        let publication = try await member.publish(stream, options: nil)

        self.videoSource = cameraSource
        self.videoStream = stream
        self.videoPublication = publication

        result([
          "publicationId": publication.id,
          "state": "\(publication.state)",
          "type": "\(publication.type)",
        ])
      } catch {
        result(FlutterError(code: "PUBLISH_VIDEO_FAILED", message: error.localizedDescription, details: nil))
      }
    }
  }

  private func publishData(with member: LocalRoomMember, streamId: String?, result: @escaping FlutterResult) {
    Task {
      do {
        let dataSource = DataSource()
        let dataStream = dataSource.createStream()
        let publication = try await member.publish(dataStream, options: nil)

        if let streamId, !streamId.isEmpty {
          localDataStreamsById[streamId] = dataStream
        }

        result([
          "publicationId": publication.id,
          "state": "\(publication.state)",
          "type": "\(publication.type)",
        ])
      } catch {
        result(FlutterError(code: "PUBLISH_DATA_FAILED", message: error.localizedDescription, details: nil))
      }
    }
  }

  private func publish(stream: String, streamId: String?, result: @escaping FlutterResult) {
    guard let member = resolveMember(memberId: nil) else {
      result(FlutterError(code: "INVALID_STATE", message: "Not joined to any room", details: nil))
      return
    }

    switch stream {
    case "audio":
      publishAudio(with: member, result: result)
    case "video":
      publishVideo(with: member, result: result)
    case "data":
      publishData(with: member, streamId: streamId, result: result)
    default:
      result(FlutterError(code: "INVALID_ARGUMENT", message: "Unsupported stream: \(stream)", details: nil))
    }
  }

  private func resolveStreamDescriptor(from args: [String: Any]) -> (type: String, streamId: String?)? {
    let raw = args["stream"]
    if let stream = raw as? String, !stream.isEmpty {
      return (stream.lowercased(), nil)
    }
    if
      let stream = raw as? [String: Any],
      let type = stream["type"] as? String,
      !type.isEmpty
    {
      let streamId = stream["streamId"] as? String
      return (type.lowercased(), streamId)
    }
    return nil
  }

  private func args(_ call: FlutterMethodCall) -> [String: Any]? {
    call.arguments as? [String: Any]
  }

  private func nonEmptyString(_ args: [String: Any], _ key: String) -> String? {
    guard let value = args[key] as? String, !value.isEmpty else { return nil }
    return value
  }

  private func resolveMember(memberId: String?) -> LocalRoomMember? {
    if let memberId, !memberId.isEmpty, let member = joinedMembersById[memberId] {
      return member
    }
    return lastJoinedMember
  }

  private func normalizedRoomType(_ raw: String?) -> String {
    let value = (raw ?? "p2p").lowercased()
    if value.contains("sfu") { return "sfu" }
    if value.contains("p2p") { return "p2p" }
    return value
  }

  private func runSetup(
    _ errorCode: String,
    result: @escaping FlutterResult,
    _ operation: @escaping () async throws -> Void
  ) {
    Task {
      do {
        if Context.isSetup {
          registerContextHandlersIfNeeded()
          result(true)
          return
        }

        try await operation()
        registerContextHandlersIfNeeded()
        result(true)
      } catch {
        result(FlutterError(code: errorCode, message: error.localizedDescription, details: nil))
      }
    }
  }

  private func emitContextEvent(_ event: String, data: [String: Any] = [:]) {
    DispatchQueue.main.async { [weak self] in
      self?.methodChannel?.invokeMethod("onContextEvent", arguments: [
        "event": event,
        "data": data,
      ])
    }
  }

  private func registerContextHandlersIfNeeded() {
    if contextHandlersRegistered { return }
    contextHandlersRegistered = true

    let delegate = ContextEventDelegate { [weak self] event, data in
      self?.emitContextEvent(event, data: data)
    }
    contextEventDelegate = delegate
    Context.delegate = delegate
  }

  private func nullable(_ value: Any?) -> Any {
    value ?? NSNull()
  }

  private func roomSnapshot(_ room: Room) -> [String: Any] {
    [
      "id": room.id,
      "name": nullable(room.name),
      "type": "\(room.type)",
      "metadata": nullable(room.metadata),
      "state": "\(room.state)",
      "memberCount": room.members.count,
      "publicationCount": room.publications.count,
      "subscriptionCount": room.subscriptions.count,
    ]
  }

  private func memberSnapshot(_ member: LocalRoomMember, room: Room) -> [String: Any] {
    [
      "id": member.id,
      "name": nullable(member.name),
      "metadata": nullable(member.metadata),
      "side": "\(member.side)",
      "state": "\(member.state)",
      "publicationCount": member.publications.count,
      "subscriptionCount": member.subscriptions.count,
      "roomId": room.id,
      "roomName": nullable(room.name),
      "roomType": "\(room.type)",
    ]
  }

  private func subscriptionSnapshot(_ subscription: RoomSubscription) -> [String: Any] {
    let publicationType = resolveSubscriptionType(subscription)
    return [
      "id": subscription.id,
      "state": "\(subscription.state)",
      "publicationId": nullable(subscription.publication?.id),
      "subscriberId": nullable(subscription.subscriber?.id),
      "type": publicationType,
    ]
  }

  private func normalizeStreamType(_ raw: String?) -> String? {
    guard let raw else { return nil }
    let value = raw.lowercased()
    if value.contains("audio") { return "audio" }
    if value.contains("video") { return "video" }
    if value.contains("data") { return "data" }
    if value.contains("rawvalue: 0") { return "audio" }
    if value.contains("rawvalue: 1") { return "data" }
    if value.contains("rawvalue: 2") { return "video" }
    return nil
  }

  private func resolveSubscriptionType(_ subscription: RoomSubscription) -> String {
    if subscription.stream is RemoteDataStream { return "data" }
    if subscription.stream is RemoteVideoStream { return "video" }
    if subscription.stream is RemoteAudioStream { return "audio" }

    let fallback = normalizeStreamType(subscription.publication.map { "\($0.type)" })
    return fallback ?? "unknown"
  }

  private func resolvePublicationType(_ publication: RoomPublication) -> String {
    normalizeStreamType("\(publication.type)") ?? "unknown"
  }

  private func emitRoomEvent(_ event: String, room: Room, data: [String: Any] = [:]) {
    let payload: [String: Any] = [
      "event": event,
      "room": roomSnapshot(room),
      "data": data,
    ]
    DispatchQueue.main.async { [weak self] in
      self?.methodChannel?.invokeMethod("onRoomEvent", arguments: payload)
    }
  }

  private func emitPublicationDiffEventsIfNeeded(for room: Room) {
    let currentIds = Set(room.publications.map { $0.id })
    let knownIds = knownPublicationIdsByRoom[room.id] ?? Set<String>()

    let addedIds = currentIds.subtracting(knownIds)
    let removedIds = knownIds.subtracting(currentIds)

    for publication in room.publications where addedIds.contains(publication.id) {
      emitRoomEvent("roomDidPublishStream", room: room, data: [
        "publicationId": publication.id,
        "publisherId": publication.publisher?.id ?? "",
      ])
    }

    for publicationId in removedIds {
      emitRoomEvent("roomDidUnpublishStream", room: room, data: [
        "publicationId": publicationId,
      ])
    }

    knownPublicationIdsByRoom[room.id] = currentIds
  }

  private func observeRoom(_ room: Room) {
    knownPublicationIdsByRoom[room.id] = Set(room.publications.map { $0.id })

    let delegate = RoomEventDelegate { [weak self] event, eventRoom, data in
      if event == "roomPublicationListDidChange" {
        self?.emitPublicationDiffEventsIfNeeded(for: eventRoom)
      }
      self?.emitRoomEvent(event, room: eventRoom, data: data)
    }
    roomDelegates[room.id] = delegate
    room.delegate = delegate
  }

  public static func register(with registrar: FlutterPluginRegistrar) {
    let channel = FlutterMethodChannel(name: "skyway_flutter", binaryMessenger: registrar.messenger())
    let instance = SkywayFlutterPlugin()
    instance.methodChannel = channel
    registrar.addMethodCallDelegate(instance, channel: channel)
    registrar.register(
      RemoteVideoPlatformViewFactory { view in
        instance.remoteVideoView = view
        if let lastRemoteVideoStream = instance.lastRemoteVideoStream {
          lastRemoteVideoStream.attach(view)
        }
      },
      withId: "skyway_flutter/remote_video_view"
    )
  }

  public func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    switch call.method {
    case "setup":
      guard
        let args = args(call),
        let token = nonEmptyString(args, "token")
      else {
        result(FlutterError(code: "INVALID_ARGUMENT", message: "token is required", details: nil))
        return
      }

      runSetup("SETUP_FAILED", result: result) {
          let options = ContextOptions()
          try await Context.setup(withToken: token, options: options)
      }

    case "setupForDev":
      guard
        let args = args(call),
        let appId = nonEmptyString(args, "appId"),
        let secretKey = nonEmptyString(args, "secretKey")
      else {
        result(FlutterError(code: "INVALID_ARGUMENT", message: "appId and secretKey are required", details: nil))
        return
      }

      runSetup("SETUP_FOR_DEV_FAILED", result: result) {
          let options = ContextOptions()
          try await Context.setupForDev(withAppId: appId, secretKey: secretKey, options: options)
      }

    case "isSetup":
      result(Context.isSetup)

    case "dispose":
      if Context.isSetup {
        Context.dispose()
      }
      contextHandlersRegistered = false
      Context.delegate = nil
      contextEventDelegate = nil
      clearRuntimeState(clearDelegates: true)
      result(true)

    case "findOrCreateRoom":
      guard
        let args = args(call),
        let name = nonEmptyString(args, "name")
      else {
        result(FlutterError(code: "INVALID_ARGUMENT", message: "name is required", details: nil))
        return
      }

      let roomType = normalizedRoomType(args["type"] as? String)

      Task {
        do {
          let options = Room.InitOptions()
          options.name = name

          let room: Room
          switch roomType {
          case "sfu":
            room = try await SFURoom.findOrCreate(with: options)
          default:
            room = try await P2PRoom.findOrCreate(with: options)
          }

          observeRoom(room)

          result(roomSnapshot(room))
        } catch {
          result(FlutterError(code: "FIND_OR_CREATE_ROOM_FAILED", message: error.localizedDescription, details: nil))
        }
      }

    case "joinRoom":
      guard
        let args = args(call),
        let roomName = nonEmptyString(args, "roomName")
      else {
        result(FlutterError(code: "INVALID_ARGUMENT", message: "roomName is required", details: nil))
        return
      }

      let roomType = normalizedRoomType(args["type"] as? String)
      let memberName = args["memberName"] as? String
      let memberMetadata = args["memberMetadata"] as? String

      Task {
        do {
          let roomOptions = Room.InitOptions()
          roomOptions.name = roomName

          let memberOptions = Room.MemberInitOptions()
          if let memberName, !memberName.isEmpty {
            memberOptions.name = memberName
          }
          if let memberMetadata, !memberMetadata.isEmpty {
            memberOptions.metadata = memberMetadata
          }

          let room: Room
          let member: LocalRoomMember
          switch roomType {
          case "sfu":
            let sfuRoom = try await SFURoom.findOrCreate(with: roomOptions)
            room = sfuRoom
            member = try await sfuRoom.join(with: memberOptions)
          default:
            let p2pRoom = try await P2PRoom.findOrCreate(with: roomOptions)
            room = p2pRoom
            member = try await p2pRoom.join(with: memberOptions)
          }

          observeRoom(room)
          self.lastJoinedMember = member
          self.joinedMembersById[member.id] = member
          self.lastJoinedRoom = room
          result(memberSnapshot(member, room: room))
        } catch {
          result(FlutterError(code: "JOIN_ROOM_FAILED", message: error.localizedDescription, details: nil))
        }
      }

    case "leaveRoom":
      guard let member = lastJoinedMember, let room = lastJoinedRoom else {
        result(FlutterError(code: "INVALID_STATE", message: "Not joined to any room", details: nil))
        return
      }

      Task {
        do {
          try await room.leave(member)
          room.delegate = nil
          roomDelegates[room.id] = nil
          knownPublicationIdsByRoom[room.id] = nil
          clearRuntimeState(clearDelegates: false)
          result(true)
        } catch {
          result(FlutterError(code: "LEAVE_ROOM_FAILED", message: error.localizedDescription, details: nil))
        }
      }

    case "publishAudio":
      publish(stream: "audio", streamId: nil, result: result)

    case "publishVideo":
      publish(stream: "video", streamId: nil, result: result)

    case "publish":
      guard
        let args = args(call),
        let stream = resolveStreamDescriptor(from: args)
      else {
        result(FlutterError(code: "INVALID_ARGUMENT", message: "stream is required", details: nil))
        return
      }
      let memberId = args["memberId"] as? String
      guard let member = resolveMember(memberId: memberId) else {
        result(FlutterError(code: "INVALID_STATE", message: "Not joined to any room", details: nil))
        return
      }
      switch stream.type {
      case "audio":
        publishAudio(with: member, result: result)
      case "video":
        publishVideo(with: member, result: result)
      case "data":
        publishData(with: member, streamId: stream.streamId, result: result)
      default:
        result(FlutterError(code: "INVALID_ARGUMENT", message: "Unsupported stream: \(stream.type)", details: nil))
      }

    case "subscribePublication":
      guard
        let args = args(call),
        let publicationId = nonEmptyString(args, "publicationId")
      else {
        result(FlutterError(code: "INVALID_ARGUMENT", message: "publicationId is required", details: nil))
        return
      }

      let memberId = args["memberId"] as? String
      guard let member = resolveMember(memberId: memberId), let room = lastJoinedRoom else {
        result(FlutterError(code: "INVALID_STATE", message: "Not joined to any room", details: nil))
        return
      }

      Task {
        do {
          guard let publication = room.publications.first(where: { $0.id == publicationId }) else {
            result(FlutterError(code: "PUBLICATION_NOT_FOUND", message: "Publication not found: \(publicationId)", details: nil))
            return
          }

          let existing = room.subscriptions.first {
            $0.publication?.id == publication.id && $0.subscriber?.id == member.id
          }

          let subscription: RoomSubscription
          if let existing {
            subscription = existing
          } else {
            do {
              subscription = try await member.subscribe(publicationId: publication.id, options: nil)
            } catch {
              if let fallback = room.subscriptions.first(where: {
                $0.publication?.id == publication.id && $0.subscriber?.id == member.id
              }) {
                subscription = fallback
              } else {
                throw error
              }
            }
          }

          bindRemoteDataDelegateIfPossible(subscription, room: room)
          if let remoteVideoStream = subscription.stream as? RemoteVideoStream {
            attachRemoteVideoIfAvailable(remoteVideoStream)
          }
          result(subscriptionSnapshot(subscription))
        } catch {
          result(FlutterError(code: "SUBSCRIBE_PUBLICATION_FAILED", message: error.localizedDescription, details: nil))
        }
      }

    case "unpublishPublication":
      guard
        let args = args(call),
        let publicationId = nonEmptyString(args, "publicationId")
      else {
        result(FlutterError(code: "INVALID_ARGUMENT", message: "publicationId is required", details: nil))
        return
      }

      let memberId = args["memberId"] as? String
      guard let member = resolveMember(memberId: memberId) else {
        result(FlutterError(code: "INVALID_STATE", message: "Not joined to any room", details: nil))
        return
      }

      Task {
        do {
          try await member.unpublish(publicationId: publicationId)
          result(true)
        } catch {
          result(FlutterError(code: "UNPUBLISH_PUBLICATION_FAILED", message: error.localizedDescription, details: nil))
        }
      }

    case "unsubscribePublication":
      guard
        let args = args(call),
        let subscriptionId = nonEmptyString(args, "subscriptionId")
      else {
        result(FlutterError(code: "INVALID_ARGUMENT", message: "subscriptionId is required", details: nil))
        return
      }

      let memberId = args["memberId"] as? String
      guard let member = resolveMember(memberId: memberId) else {
        result(FlutterError(code: "INVALID_STATE", message: "Not joined to any room", details: nil))
        return
      }

      Task {
        do {
          try await member.unsubscribe(subscriptionId: subscriptionId)
          unbindRemoteDataDelegate(subscriptionId: subscriptionId)
          result(true)
        } catch {
          result(FlutterError(code: "UNSUBSCRIBE_PUBLICATION_FAILED", message: error.localizedDescription, details: nil))
        }
      }

    case "attachRemoteVideoStream":
      guard
        let args = args(call),
        let subscriptionId = nonEmptyString(args, "subscriptionId")
      else {
        result(FlutterError(code: "INVALID_ARGUMENT", message: "subscriptionId is required", details: nil))
        return
      }

      _ = args["nativeViewOrRenderer"]

      result(attachRemoteVideoStream(subscriptionId: subscriptionId))

    case "writeDataStream":
      guard
        let args = args(call),
        let streamId = nonEmptyString(args, "streamId"),
        let data = args["data"] as? String
      else {
        result(FlutterError(code: "INVALID_ARGUMENT", message: "streamId and data are required", details: nil))
        return
      }

      guard let dataStream = localDataStreamsById[streamId] else {
        result(FlutterError(code: "INVALID_STATE", message: "Data stream not found: \(streamId)", details: nil))
        return
      }

      dataStream.write(data) { error in
        if let error {
          result(FlutterError(code: "WRITE_DATA_STREAM_FAILED", message: error.localizedDescription, details: nil))
        } else {
          result(true)
        }
      }

    case "listPublications":
      guard let room = lastJoinedRoom else {
        result(FlutterError(code: "INVALID_STATE", message: "Not joined to any room", details: nil))
        return
      }

      let publications: [[String: Any]] = room.publications.map { publication in
        [
          "publicationId": publication.id,
          "publisherId": nullable(publication.publisher?.id),
          "state": "\(publication.state)",
          "type": resolvePublicationType(publication),
        ]
      }
      result(publications)

    default:
      result(FlutterMethodNotImplemented)
    }
  }

  deinit {
    Context.delegate = nil
    contextEventDelegate = nil
    clearRuntimeState(clearDelegates: true)
  }
}