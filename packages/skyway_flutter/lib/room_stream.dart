import 'dart:async';

import 'skyway_flutter_platform_interface.dart';

typedef RemoteDataStreamEventCallback = FutureOr<void> Function(String data);

String normalizeRemoteStreamType(String rawType) {
  final value = rawType.toLowerCase();
  if (value.contains('audio')) return 'audio';
  if (value.contains('video')) return 'video';
  if (value.contains('data')) return 'data';
  if (RegExp(r'rawvalue:\s*0').hasMatch(value)) return 'audio';
  if (RegExp(r'rawvalue:\s*1').hasMatch(value)) return 'data';
  if (RegExp(r'rawvalue:\s*2').hasMatch(value)) return 'video';
  return value;
}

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
  Future<bool> attach(Object nativeViewOrRenderer) {
    if (subscriptionId.isEmpty) {
      return Future<bool>.value(false);
    }
    return SkywayFlutterPlatform.instance.attachRemoteVideoStream(
      subscriptionId: subscriptionId,
      nativeViewOrRenderer: nativeViewOrRenderer,
    );
  }
}

class RemoteDataStream extends RemoteStream {
  RemoteDataStream({this.subscriptionId = ''}) : super(type: 'data');

  final String subscriptionId;
  StreamSubscription<Map<String, dynamic>>? _handlerSubscription;
  RemoteDataStreamEventCallback? _onDataHandler;

  RemoteDataStreamEventCallback? get onDataHandler => _onDataHandler;
  set onDataHandler(RemoteDataStreamEventCallback? handler) {
    _onDataHandler = handler;
    _syncHandlerSubscription();
  }

  void _syncHandlerSubscription() {
    if (_onDataHandler != null) {
      _handlerSubscription ??= _addEventListener((data) {
        final result = _onDataHandler?.call(data);
        if (result is Future<void>) {
          unawaited(result);
        }
      });
      return;
    }

    final sub = _handlerSubscription;
    if (sub != null) {
      _handlerSubscription = null;
      unawaited(sub.cancel());
    }
  }

  StreamSubscription<Map<String, dynamic>> _addEventListener(
    RemoteDataStreamEventCallback onData,
  ) {
    return SkywayFlutterPlatform.instance.roomEvents().listen((event) {
      final eventName = event['event']?.toString() ?? '';
      if (eventName != 'roomDataStreamDidReceive') {
        return;
      }

      final data = event['data'];
      final payload = data is Map
          ? Map<String, dynamic>.from(data)
          : Map<String, dynamic>.from(event);

      final subscriptionIdFromEvent =
          payload['subscriptionId']?.toString() ?? '';
      if (subscriptionId.isNotEmpty &&
          subscriptionIdFromEvent.isNotEmpty &&
          subscriptionId != subscriptionIdFromEvent) {
        return;
      }

      final message = payload['data']?.toString() ?? '';
      if (message.isEmpty) {
        return;
      }

      onData(message);
    });
  }
}

class UnknownRemoteStream extends RemoteStream {
  const UnknownRemoteStream({required super.type});
}

RemoteStream remoteStreamFromType(String type, {String? subscriptionId}) {
  switch (normalizeRemoteStreamType(type)) {
    case 'audio':
      return const RemoteAudioStream();
    case 'video':
      return RemoteVideoStream(subscriptionId: subscriptionId ?? '');
    case 'data':
      return RemoteDataStream(subscriptionId: subscriptionId ?? '');
    default:
      return UnknownRemoteStream(type: type);
  }
}

typedef RoomStream = RemoteStream;
typedef RoomAudioStream = RemoteAudioStream;
typedef RoomVideoStream = RemoteVideoStream;
