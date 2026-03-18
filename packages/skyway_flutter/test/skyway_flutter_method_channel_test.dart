import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:skyway_flutter/skyway_flutter_method_channel.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  MethodChannelSkywayFlutter platform = MethodChannelSkywayFlutter();
  const MethodChannel channel = MethodChannel('skyway_flutter');

  setUp(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (MethodCall methodCall) async {
          switch (methodCall.method) {
            case 'setup':
              final token = (methodCall.arguments as Map)['token'] as String?;
              return token == 'ok-token';
            case 'setupForDev':
              final appId = (methodCall.arguments as Map)['appId'] as String?;
              final secretKey =
                  (methodCall.arguments as Map)['secretKey'] as String?;
              return (appId?.isNotEmpty ?? false) &&
                  (secretKey?.isNotEmpty ?? false);
            case 'isSetup':
              return true;
            default:
              return false;
          }
        });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  test('setup', () async {
    expect(await platform.setup(token: 'ok-token'), true);
  });

  test('isSetup', () async {
    expect(await platform.isSetup(), true);
  });

  test('setupForDev', () async {
    expect(await platform.setupForDev(appId: 'app', secretKey: 'secret'), true);
  });
}
