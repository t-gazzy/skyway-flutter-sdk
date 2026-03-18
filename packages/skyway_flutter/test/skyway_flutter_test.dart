import 'package:flutter_test/flutter_test.dart';
import 'package:skyway_flutter/skyway_flutter.dart';
import 'package:skyway_flutter/skyway_flutter_platform_interface.dart';
import 'package:skyway_flutter/skyway_flutter_method_channel.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';

class MockSkywayFlutterPlatform
    with MockPlatformInterfaceMixin
    implements SkywayFlutterPlatform {
  @override
  Future<bool> setup({required String token}) =>
      Future.value(token == 'ok-token');

  @override
  Future<bool> setupForDev({required String appId, required String secretKey}) {
    return Future.value(appId.isNotEmpty && secretKey.isNotEmpty);
  }

  @override
  Future<bool> isSetup() => Future.value(true);
}

void main() {
  final SkywayFlutterPlatform initialPlatform = SkywayFlutterPlatform.instance;

  test('$MethodChannelSkywayFlutter is the default instance', () {
    expect(initialPlatform, isInstanceOf<MethodChannelSkywayFlutter>());
  });

  test('setup', () async {
    SkywayFlutter skywayFlutterPlugin = SkywayFlutter();
    MockSkywayFlutterPlatform fakePlatform = MockSkywayFlutterPlatform();
    SkywayFlutterPlatform.instance = fakePlatform;

    expect(await skywayFlutterPlugin.setup(token: 'ok-token'), true);
  });

  test('isSetup', () async {
    SkywayFlutter skywayFlutterPlugin = SkywayFlutter();
    MockSkywayFlutterPlatform fakePlatform = MockSkywayFlutterPlatform();
    SkywayFlutterPlatform.instance = fakePlatform;

    expect(await skywayFlutterPlugin.isSetup(), true);
  });

  test('setupForDev', () async {
    SkywayFlutter skywayFlutterPlugin = SkywayFlutter();
    MockSkywayFlutterPlatform fakePlatform = MockSkywayFlutterPlatform();
    SkywayFlutterPlatform.instance = fakePlatform;

    expect(
      await skywayFlutterPlugin.setupForDev(appId: 'app', secretKey: 'secret'),
      true,
    );
  });
}
