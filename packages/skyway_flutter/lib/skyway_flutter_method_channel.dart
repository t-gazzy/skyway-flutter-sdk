import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'skyway_flutter_platform_interface.dart';

/// An implementation of [SkywayFlutterPlatform] that uses method channels.
class MethodChannelSkywayFlutter extends SkywayFlutterPlatform {
  /// The method channel used to interact with the native platform.
  @visibleForTesting
  final methodChannel = const MethodChannel('skyway_flutter');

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
}
