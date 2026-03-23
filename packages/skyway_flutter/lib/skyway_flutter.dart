import 'skyway_flutter_platform_interface.dart';

class SkywayFlutter {
  Future<bool> setup({required String token}) =>
      SkywayFlutterPlatform.instance.setup(token: token);

  Future<bool> setupForDev({
    required String appId,
    required String secretKey,
  }) => SkywayFlutterPlatform.instance.setupForDev(
    appId: appId,
    secretKey: secretKey,
  );

  Future<bool> isSetup() => SkywayFlutterPlatform.instance.isSetup();

  Future<Map<String, dynamic>> findOrCreateRoom({
    required String name,
    String roomType = 'p2p',
  }) => SkywayFlutterPlatform.instance.findOrCreateRoom(
    name: name,
    roomType: roomType,
  );

  Future<Map<String, dynamic>> joinRoom({
    required String roomName,
    String roomType = 'p2p',
    String? memberName,
    String? memberMetadata,
  }) => SkywayFlutterPlatform.instance.joinRoom(
    roomName: roomName,
    roomType: roomType,
    memberName: memberName,
    memberMetadata: memberMetadata,
  );

  Stream<Map<String, dynamic>> roomEvents() =>
      SkywayFlutterPlatform.instance.roomEvents();

  Future<bool> leaveRoom({required String roomName, String roomType = 'p2p'}) =>
      SkywayFlutterPlatform.instance.leaveRoom(
        roomName: roomName,
        roomType: roomType,
      );

  Future<Map<String, dynamic>> publishAudio() =>
      SkywayFlutterPlatform.instance.publishAudio();

  Future<Map<String, dynamic>> publishVideo() =>
      SkywayFlutterPlatform.instance.publishVideo();

  Future<Map<String, dynamic>> subscribePublication({
    required String publicationId,
  }) => SkywayFlutterPlatform.instance.subscribePublication(
    publicationId: publicationId,
  );

  Future<List<Map<String, dynamic>>> listPublications() =>
      SkywayFlutterPlatform.instance.listPublications();
}
