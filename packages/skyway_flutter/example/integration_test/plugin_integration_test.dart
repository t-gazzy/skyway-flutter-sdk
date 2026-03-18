// This is a basic Flutter integration test.
//
// Since integration tests run in a full Flutter application, they can interact
// with the host side of a plugin implementation, unlike Dart unit tests.
//
// For more information about Flutter integration tests, please see
// https://flutter.dev/to/integration-testing

import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'package:skyway_flutter/skyway_flutter.dart';

const _appId = String.fromEnvironment('SKYWAY_APP_ID');
const _secretKey = String.fromEnvironment('SKYWAY_SECRET_KEY');

void _expectCredentialsProvided() {
  expect(
    _appId,
    isNotEmpty,
    reason:
        'Run with --dart-define=SKYWAY_APP_ID=... and --dart-define=SKYWAY_SECRET_KEY=...',
  );
  expect(
    _secretKey,
    isNotEmpty,
    reason:
        'Run with --dart-define=SKYWAY_APP_ID=... and --dart-define=SKYWAY_SECRET_KEY=...',
  );
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('isSetup test', (WidgetTester tester) async {
    final SkywayFlutter plugin = SkywayFlutter();
    final bool isSetup = await plugin.isSetup();
    expect(isSetup, isA<bool>());
  });

  testWidgets('setupForDev test', (WidgetTester tester) async {
    _expectCredentialsProvided();

    final SkywayFlutter plugin = SkywayFlutter();
    final bool ok = await plugin.setupForDev(
      appId: _appId,
      secretKey: _secretKey,
    );
    expect(ok, isTrue);
  });

  testWidgets('findOrCreateRoom test', (WidgetTester tester) async {
    _expectCredentialsProvided();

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

  testWidgets('joinRoom test', (WidgetTester tester) async {
    _expectCredentialsProvided();

    final SkywayFlutter plugin = SkywayFlutter();

    final bool setupOk = await plugin.setupForDev(
      appId: _appId,
      secretKey: _secretKey,
    );
    expect(setupOk, isTrue);

    final roomName = 'join-room-${DateTime.now().millisecondsSinceEpoch}';
    final member = await plugin.joinRoom(
      roomName: roomName,
      roomType: 'p2p',
      memberName: 'integration-member',
      memberMetadata: 'integration-meta',
    );

    expect(member['id'], isNotNull);
    expect((member['id'] as String).isNotEmpty, isTrue);
    expect(member['roomName'], roomName);
    expect(member['roomType'], isNotNull);
    expect(member['side'], isNotNull);
    expect(member['state'], isNotNull);
    expect(member['publicationCount'], isA<int>());
    expect(member['subscriptionCount'], isA<int>());
  });

  testWidgets('roomEvents test', (WidgetTester tester) async {
    _expectCredentialsProvided();

    final SkywayFlutter plugin = SkywayFlutter();
    final eventCompleter = Completer<Map<String, dynamic>>();
    final sub = plugin.roomEvents().listen((event) {
      if (!eventCompleter.isCompleted) {
        eventCompleter.complete(event);
      }
    });

    try {
      final bool setupOk = await plugin.setupForDev(
        appId: _appId,
        secretKey: _secretKey,
      );
      expect(setupOk, isTrue);

      final roomName = 'event-room-${DateTime.now().millisecondsSinceEpoch}';
      await plugin.joinRoom(
        roomName: roomName,
        roomType: 'p2p',
        memberName: 'event-member',
      );

      final event = await eventCompleter.future.timeout(
        const Duration(seconds: 15),
      );
      expect(event['event'], isNotNull);
      expect(event['room'], isA<Map>());
    } finally {
      await sub.cancel();
    }
  });

  testWidgets('leaveRoom test', (WidgetTester tester) async {
    _expectCredentialsProvided();

    final SkywayFlutter plugin = SkywayFlutter();

    final bool setupOk = await plugin.setupForDev(
      appId: _appId,
      secretKey: _secretKey,
    );
    expect(setupOk, isTrue);

    final roomName = 'leave-room-${DateTime.now().millisecondsSinceEpoch}';
    final member = await plugin.joinRoom(
      roomName: roomName,
      roomType: 'p2p',
      memberName: 'leave-member',
    );

    expect(member['id'], isNotNull);
    expect((member['id'] as String).isNotEmpty, isTrue);

    final bool leaveOk = await plugin.leaveRoom(
      roomName: roomName,
      roomType: 'p2p',
    );

    expect(leaveOk, isTrue);
  });

  testWidgets('publishAudio test', (WidgetTester tester) async {
    _expectCredentialsProvided();

    final SkywayFlutter plugin = SkywayFlutter();

    final bool setupOk = await plugin.setupForDev(
      appId: _appId,
      secretKey: _secretKey,
    );
    expect(setupOk, isTrue);

    final roomName = 'publish-room-${DateTime.now().millisecondsSinceEpoch}';
    final member = await plugin.joinRoom(
      roomName: roomName,
      roomType: 'p2p',
      memberName: 'publish-member',
    );

    expect(member['id'], isNotNull);

    final publication = await plugin.publishAudio();

    expect(publication['publicationId'], isNotNull);
    expect((publication['publicationId'] as String).isNotEmpty, isTrue);
    expect(publication['state'], isNotNull);
    expect(publication['type'], isNotNull);
  });
}
