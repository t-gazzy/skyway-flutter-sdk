import 'dart:async';

import 'skyway_flutter_platform_interface.dart';

typedef ContextEventCallback =
    FutureOr<void> Function(Map<String, dynamic> event);

class Context {
  static Future<bool> setup({required String token}) =>
      SkywayFlutterPlatform.instance.setup(token: token);

  static Future<bool> setupForDev({
    required String appId,
    required String secretKey,
  }) => SkywayFlutterPlatform.instance.setupForDev(
    appId: appId,
    secretKey: secretKey,
  );

  static Future<bool> isSetup() => SkywayFlutterPlatform.instance.isSetup();

  static Future<bool> dispose() => SkywayFlutterPlatform.instance.dispose();

  static Stream<Map<String, dynamic>> events() =>
      SkywayFlutterPlatform.instance.roomEvents();

  static StreamSubscription<Map<String, dynamic>> addEventListener(
    ContextEventCallback onEvent,
  ) {
    return events().listen((event) {
      onEvent(event);
    });
  }
}
