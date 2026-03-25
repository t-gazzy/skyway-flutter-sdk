import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'dart:async';

import 'local_stream.dart';
import 'skyway_flutter_platform_interface.dart';

/// An implementation of [SkywayFlutterPlatform] that uses method channels.
class MethodChannelSkywayFlutter extends SkywayFlutterPlatform {
  /// The method channel used to interact with the native platform.
  @visibleForTesting
  final methodChannel = const MethodChannel('skyway_flutter');
  final StreamController<Map<String, dynamic>> _roomEventController =
      StreamController<Map<String, dynamic>>.broadcast();
  final StreamController<Map<String, dynamic>> _contextEventController =
      StreamController<Map<String, dynamic>>.broadcast();

  MethodChannelSkywayFlutter() {
    methodChannel.setMethodCallHandler(_handleNativeCallback);
  }

  Future<void> _handleNativeCallback(MethodCall call) async {
    final dynamic arguments = call.arguments;
    if (arguments is! Map) return;

    final event = Map<String, dynamic>.from(arguments);
    if (call.method == 'onRoomEvent') {
      _roomEventController.add(event);
      return;
    }

    if (call.method == 'onContextEvent') {
      _contextEventController.add(event);
    }
  }

  Future<bool> _invokeBool(
    String method, [
    Map<String, dynamic>? arguments,
  ]) async {
    final value = await methodChannel.invokeMethod<bool>(method, arguments);
    return value ?? false;
  }

  @override
  Future<bool> setup({required String token}) =>
      _invokeBool('setup', <String, dynamic>{'token': token});

  @override
  Future<bool> setupForDev({
    required String appId,
    required String secretKey,
  }) => _invokeBool('setupForDev', <String, dynamic>{
    'appId': appId,
    'secretKey': secretKey,
  });

  @override
  Future<bool> isSetup() => _invokeBool('isSetup');

  @override
  Future<bool> dispose() => _invokeBool('dispose');

  @override
  Future<Map<String, dynamic>> findOrCreateRoom({
    required String name,
    String roomType = 'p2p',
  }) async {
    final result = await methodChannel.invokeMapMethod<String, dynamic>(
      'findOrCreateRoom',
      <String, dynamic>{'name': name, 'type': roomType},
    );
    return result ?? {};
  }

  @override
  Future<Map<String, dynamic>> joinRoom({
    required String roomName,
    String roomType = 'p2p',
    String? memberName,
    String? memberMetadata,
  }) async {
    final result = await methodChannel
        .invokeMapMethod<String, dynamic>('joinRoom', <String, dynamic>{
          'roomName': roomName,
          'type': roomType,
          'memberName': memberName,
          'memberMetadata': memberMetadata,
        });
    return result ?? {};
  }

  @override
  Stream<Map<String, dynamic>> roomEvents() => _roomEventController.stream;

  @override
  Stream<Map<String, dynamic>> contextEvents() =>
      _contextEventController.stream;

  @override
  Future<bool> leaveRoom({required String roomName, String roomType = 'p2p'}) =>
      _invokeBool('leaveRoom', <String, dynamic>{
        'roomName': roomName,
        'type': roomType,
      });

  @override
  Future<Map<String, dynamic>> publishAudio() async {
    const source = MicrophoneSource();
    return publish(stream: source.createStream());
  }

  @override
  Future<Map<String, dynamic>> publishVideo() async {
    const source = CameraSource();
    return publish(stream: source.createStream());
  }

  @override
  Future<Map<String, dynamic>> publish({
    required LocalStream stream,
    String? memberId,
  }) async {
    final result = await methodChannel.invokeMapMethod<String, dynamic>(
      'publish',
      <String, dynamic>{'stream': stream.toMap(), 'memberId': memberId},
    );
    return result ?? {};
  }

  @override
  Future<Map<String, dynamic>> subscribePublication({
    required String publicationId,
    String? memberId,
  }) async {
    final result = await methodChannel.invokeMapMethod<String, dynamic>(
      'subscribePublication',
      <String, dynamic>{'publicationId': publicationId, 'memberId': memberId},
    );
    return result ?? {};
  }

  @override
  Future<bool> unpublishPublication({
    required String publicationId,
    String? memberId,
  }) {
    return _invokeBool('unpublishPublication', <String, dynamic>{
      'publicationId': publicationId,
      'memberId': memberId,
    });
  }

  @override
  Future<bool> unsubscribePublication({
    required String subscriptionId,
    String? memberId,
  }) {
    return _invokeBool('unsubscribePublication', <String, dynamic>{
      'subscriptionId': subscriptionId,
      'memberId': memberId,
    });
  }

  @override
  Future<bool> writeDataStream({
    required String streamId,
    required String data,
  }) {
    return _invokeBool('writeDataStream', <String, dynamic>{
      'streamId': streamId,
      'data': data,
    });
  }

  @override
  Future<bool> attachRemoteVideoStream({
    required String subscriptionId,
    required Object nativeViewOrRenderer,
  }) {
    return _invokeBool('attachRemoteVideoStream', <String, dynamic>{
      'subscriptionId': subscriptionId,
      'nativeViewOrRenderer': nativeViewOrRenderer.runtimeType.toString(),
    });
  }

  @override
  Future<List<Map<String, dynamic>>> listPublications() async {
    final result = await methodChannel.invokeListMethod<dynamic>(
      'listPublications',
    );
    if (result == null) return const [];
    return result
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }
}
