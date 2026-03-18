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
}
