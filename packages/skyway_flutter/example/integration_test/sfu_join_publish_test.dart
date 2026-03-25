import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/services.dart';
import 'package:integration_test/integration_test.dart';
import 'package:skyway_flutter/skyway_flutter.dart';

const _appId = String.fromEnvironment('SKYWAY_APP_ID');
const _secretKey = String.fromEnvironment('SKYWAY_SECRET_KEY');

Future<RoomSubscription> _subscribeWithRetry({
  required LocalRoomMember member,
  required String publicationId,
  int maxAttempts = 8,
}) async {
  Object? lastError;
  for (var i = 0; i < maxAttempts; i++) {
    try {
      return await member.subscribe(publicationId: publicationId);
    } on PlatformException catch (e) {
      lastError = e;
      await Future<void>.delayed(const Duration(milliseconds: 600));
    }
  }
  throw lastError ?? StateError('subscribe failed without explicit error');
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('SFU audio publish/subscribe and events succeed', (_) async {
    expect(_appId, isNotEmpty, reason: 'Set SKYWAY_APP_ID via --dart-define');
    expect(
      _secretKey,
      isNotEmpty,
      reason: 'Set SKYWAY_SECRET_KEY via --dart-define',
    );

    final roomName = 'sfu-join-test-${DateTime.now().millisecondsSinceEpoch}';

    await Context.setupForDev(appId: _appId, secretKey: _secretKey);

    final room = await SFURoom.findOrCreate(name: roomName);
    final publisher = await room.join(memberName: 'publisher');
    final subscriber = await room.join(memberName: 'subscriber');

    expect(
      room.isSfu,
      isTrue,
      reason: 'room.type=${room.type}, room=${room.toMap()}',
    );
    expect(publisher, isA<LocalSFURoomMember>());
    expect(subscriber, isA<LocalSFURoomMember>());
    expect(publisher.id, isNot(equals(subscriber.id)));

    final publishEvent = Completer<Map<String, dynamic>>();
    final subscribeEvent = Completer<Map<String, dynamic>>();
    room.onEventHandler = (event) {
      final eventName = event['event']?.toString() ?? '';
      final data = event['data'];
      final payload = data is Map
          ? Map<String, dynamic>.from(data)
          : Map<String, dynamic>.from(event);
      if (eventName == 'roomDidPublishStream' && !publishEvent.isCompleted) {
        publishEvent.complete(payload);
      }
      if (eventName == 'roomDidSubscribePublication' &&
          !subscribeEvent.isCompleted) {
        subscribeEvent.complete(payload);
      }
    };

    const audioSource = MicrophoneSource();
    final publication = await publisher.publish(
      stream: audioSource.createStream(),
    );
    expect(publication.publicationId, isNotEmpty);
    expect(publication.type, isNotEmpty);

    final publishedPayload = await publishEvent.future.timeout(
      const Duration(seconds: 20),
    );
    expect(
      (publishedPayload['publicationId'] ?? publishedPayload['id'])?.toString(),
      publication.publicationId,
    );

    final subscription = await _subscribeWithRetry(
      member: subscriber,
      publicationId: publication.publicationId,
    );
    expect(subscription.id, isNotEmpty);
    expect(subscription.type, isNotEmpty);

    final subscribedPayload = await subscribeEvent.future.timeout(
      const Duration(seconds: 20),
    );
    expect(
      (subscribedPayload['subscriptionId'] ?? subscribedPayload['id'])
          ?.toString(),
      subscription.id,
    );

    expect(subscription.stream, isNotNull);

    room.onEventHandler = null;

    final left = await room.leave();
    expect(left, isTrue);

    final disposed = await Context.dispose();
    expect(disposed, isTrue);
  });
}
