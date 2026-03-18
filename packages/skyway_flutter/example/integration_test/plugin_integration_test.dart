// This is a basic Flutter integration test.
//
// Since integration tests run in a full Flutter application, they can interact
// with the host side of a plugin implementation, unlike Dart unit tests.
//
// For more information about Flutter integration tests, please see
// https://flutter.dev/to/integration-testing

import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'package:skyway_flutter/skyway_flutter.dart';

const _appId = String.fromEnvironment('SKYWAY_APP_ID');
const _secretKey = String.fromEnvironment('SKYWAY_SECRET_KEY');

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('isSetup test', (WidgetTester tester) async {
    final SkywayFlutter plugin = SkywayFlutter();
    final bool isSetup = await plugin.isSetup();
    expect(isSetup, isA<bool>());
  });

  testWidgets('setupForDev test', (WidgetTester tester) async {
    final SkywayFlutter plugin = SkywayFlutter();
    final bool ok = await plugin.setupForDev(
      appId: _appId,
      secretKey: _secretKey,
    );
    expect(ok, isTrue);
  });

  testWidgets('findOrCreateRoom test', (WidgetTester tester) async {
    final SkywayFlutter plugin = SkywayFlutter();

    final bool setupOk = await plugin.setupForDev(
      appId: _appId,
      secretKey: _secretKey,
    );
    expect(setupOk, isTrue);

    final room = await plugin.findOrCreateRoom(
      name: 'integration-room-${DateTime.now().millisecondsSinceEpoch}',
      roomType: 'p2p',
    );

    expect(room['id'], isNotNull);
    expect((room['id'] as String).isNotEmpty, isTrue);
    expect(room['name'], isNotNull);
    expect(room['type'], isNotNull);
    expect(room['state'], isNotNull);
    expect(room['memberCount'], isA<int>());
    expect(room['publicationCount'], isA<int>());
    expect(room['subscriptionCount'], isA<int>());
  });
}
