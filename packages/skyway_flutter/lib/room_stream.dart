import 'skyway_flutter_platform_interface.dart';

abstract class RemoteStream {
  const RemoteStream({required this.type});

  final String type;

  bool get isAudio => type.toLowerCase() == 'audio';

  bool get isVideo => type.toLowerCase() == 'video';
}

class RemoteAudioStream extends RemoteStream {
  const RemoteAudioStream() : super(type: 'audio');
}

class RemoteVideoStream extends RemoteStream {
  const RemoteVideoStream({this.subscriptionId = ''}) : super(type: 'video');

  final String subscriptionId;

  // Flutter cannot pass UIView directly, so this keeps parity with native attach-style APIs.
  Future<bool> attach([Object? nativeView]) {
    if (subscriptionId.isEmpty) {
      return Future<bool>.value(false);
    }
    return SkywayFlutterPlatform.instance.attachRemoteVideoStream(
      subscriptionId: subscriptionId,
    );
  }
}

class UnknownRemoteStream extends RemoteStream {
  const UnknownRemoteStream({required super.type});
}

RemoteStream remoteStreamFromType(String type, {String? subscriptionId}) {
  switch (type.toLowerCase()) {
    case 'audio':
      return const RemoteAudioStream();
    case 'video':
      if (subscriptionId != null && subscriptionId.isNotEmpty) {
        return RemoteVideoStream(subscriptionId: subscriptionId);
      }
      return const RemoteVideoStream(subscriptionId: '');
    default:
      return UnknownRemoteStream(type: type);
  }
}

typedef RoomStream = RemoteStream;
typedef RoomAudioStream = RemoteAudioStream;
typedef RoomVideoStream = RemoteVideoStream;
