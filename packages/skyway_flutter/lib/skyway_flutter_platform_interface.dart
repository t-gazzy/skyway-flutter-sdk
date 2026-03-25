import 'package:plugin_platform_interface/plugin_platform_interface.dart';

import 'local_stream.dart';
import 'skyway_flutter_method_channel.dart';

abstract class SkywayFlutterPlatform extends PlatformInterface {
  /// Constructs a SkywayFlutterPlatform.
  SkywayFlutterPlatform() : super(token: _token);

  static final Object _token = Object();

  static SkywayFlutterPlatform _instance = MethodChannelSkywayFlutter();

  /// The default instance of [SkywayFlutterPlatform] to use.
  ///
  /// Defaults to [MethodChannelSkywayFlutter].
  static SkywayFlutterPlatform get instance => _instance;

  /// Platform-specific implementations should set this with their own
  /// platform-specific class that extends [SkywayFlutterPlatform] when
  /// they register themselves.
  static set instance(SkywayFlutterPlatform instance) {
    PlatformInterface.verifyToken(instance, _token);
    _instance = instance;
  }

  Future<bool> setup({required String token}) {
    throw UnimplementedError('setup() has not been implemented.');
  }

  Future<bool> setupForDev({required String appId, required String secretKey}) {
    throw UnimplementedError('setupForDev() has not been implemented.');
  }

  Future<bool> isSetup() {
    throw UnimplementedError('isSetup() has not been implemented.');
  }

  Future<bool> dispose() {
    throw UnimplementedError('dispose() has not been implemented.');
  }

  Future<Map<String, dynamic>> findOrCreateRoom({
    required String name,
    String roomType = 'p2p',
  }) {
    throw UnimplementedError('findOrCreateRoom() has not been implemented.');
  }

  Future<Map<String, dynamic>> joinRoom({
    required String roomName,
    String roomType = 'p2p',
    String? memberName,
    String? memberMetadata,
  }) {
    throw UnimplementedError('joinRoom() has not been implemented.');
  }

  Stream<Map<String, dynamic>> roomEvents() {
    throw UnimplementedError('roomEvents() has not been implemented.');
  }

  Stream<Map<String, dynamic>> contextEvents() {
    throw UnimplementedError('contextEvents() has not been implemented.');
  }

  Future<bool> leaveRoom({required String roomName, String roomType = 'p2p'}) {
    throw UnimplementedError('leaveRoom() has not been implemented.');
  }

  Future<Map<String, dynamic>> publishAudio() {
    throw UnimplementedError('publishAudio() has not been implemented.');
  }

  Future<Map<String, dynamic>> publishVideo() {
    throw UnimplementedError('publishVideo() has not been implemented.');
  }

  Future<Map<String, dynamic>> publish({
    required LocalStream stream,
    String? memberId,
  }) {
    throw UnimplementedError('publish() has not been implemented.');
  }

  Future<Map<String, dynamic>> subscribePublication({
    required String publicationId,
    String? memberId,
  }) {
    throw UnimplementedError(
      'subscribePublication() has not been implemented.',
    );
  }

  Future<bool> unpublishPublication({
    required String publicationId,
    String? memberId,
  }) {
    throw UnimplementedError(
      'unpublishPublication() has not been implemented.',
    );
  }

  Future<bool> unsubscribePublication({
    required String subscriptionId,
    String? memberId,
  }) {
    throw UnimplementedError(
      'unsubscribePublication() has not been implemented.',
    );
  }

  Future<bool> writeDataStream({
    required String streamId,
    required String data,
  }) {
    throw UnimplementedError('writeDataStream() has not been implemented.');
  }

  Future<bool> attachRemoteVideoStream({
    required String subscriptionId,
    required Object nativeViewOrRenderer,
  }) {
    throw UnimplementedError(
      'attachRemoteVideoStream() has not been implemented.',
    );
  }

  Future<List<Map<String, dynamic>>> listPublications() {
    throw UnimplementedError('listPublications() has not been implemented.');
  }
}
