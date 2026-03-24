import 'dart:async';

import 'skyway_flutter_platform_interface.dart';

typedef ContextEventCallback =
    FutureOr<void> Function(Map<String, dynamic> event);
typedef ContextErrorHandler = FutureOr<void> Function(Object error);
typedef ContextReconnectHandler = FutureOr<void> Function();

class Context {
  static ContextErrorHandler? onErrorHandler;

  // Alias kept for compatibility with typo-prone call sites.
  static ContextErrorHandler? onErrorHander;

  static ContextReconnectHandler? onStartReconnectHandler;
  static ContextReconnectHandler? onReconnectSuccessHandler;

  static StreamSubscription<Map<String, dynamic>>? _contextEventSubscription;

  static void _ensureContextEventBridge() {
    _contextEventSubscription ??= SkywayFlutterPlatform.instance
        .contextEvents()
        .listen(_dispatchContextEvent);
  }

  static void _dispatchContextEvent(Map<String, dynamic> event) {
    final eventName = event['event']?.toString() ?? '';
    final data = event['data'];
    final payload = data is Map
        ? Map<String, dynamic>.from(data)
        : Map<String, dynamic>.from(event);

    switch (eventName) {
      case 'contextOnError':
      case 'onErrorHandler':
      case 'onErrorHander':
        final message =
            payload['message']?.toString() ?? 'Unknown context error';
        onErrorHandler?.call(StateError(message));
        onErrorHander?.call(StateError(message));
        return;
      case 'contextOnStartReconnect':
      case 'onStartReconnectHandler':
        onStartReconnectHandler?.call();
        return;
      case 'contextOnReconnectSuccess':
      case 'onReconnectSuccessHandler':
        onReconnectSuccessHandler?.call();
        return;
      default:
        return;
    }
  }

  static Future<bool> setup({required String token}) =>
      SkywayFlutterPlatform.instance.setup(token: token).then((ok) {
        if (ok) _ensureContextEventBridge();
        return ok;
      });

  static Future<bool> setupForDev({
    required String appId,
    required String secretKey,
  }) => SkywayFlutterPlatform.instance
      .setupForDev(appId: appId, secretKey: secretKey)
      .then((ok) {
        if (ok) _ensureContextEventBridge();
        return ok;
      });

  static Future<bool> isSetup() => SkywayFlutterPlatform.instance.isSetup();

  static Future<bool> dispose() async {
    final ok = await SkywayFlutterPlatform.instance.dispose();
    await _contextEventSubscription?.cancel();
    _contextEventSubscription = null;
    return ok;
  }

  static Stream<Map<String, dynamic>> events() =>
      SkywayFlutterPlatform.instance.contextEvents();

  static StreamSubscription<Map<String, dynamic>> addEventListener(
    ContextEventCallback onEvent,
  ) {
    _ensureContextEventBridge();
    return events().listen((event) {
      onEvent(event);
    });
  }
}
