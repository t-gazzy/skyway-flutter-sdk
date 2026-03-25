import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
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

  testWidgets('P2P data publish/subscribe receives message', (_) async {
    expect(_appId, isNotEmpty, reason: 'Set SKYWAY_APP_ID via --dart-define');
    expect(
      _secretKey,
      isNotEmpty,
      reason: 'Set SKYWAY_SECRET_KEY via --dart-define',
    );

    final roomName = 'p2p-data-test-${DateTime.now().millisecondsSinceEpoch}';

    await Context.setupForDev(appId: _appId, secretKey: _secretKey);

    final room = await P2PRoom.findOrCreate(name: roomName);
    final publisher = await room.join(memberName: 'publisher');
    final subscriber = await room.join(memberName: 'subscriber');

    expect(room.isP2p, isTrue, reason: 'room.type=${room.type}');
    expect(publisher.id, isNot(equals(subscriber.id)));

    final localDataStream = LocalDataStream();
    final publication = await publisher.publish(stream: localDataStream);
    expect(publication.publicationId, isNotEmpty);

    final subscription = await _subscribeWithRetry(
      member: subscriber,
      publicationId: publication.publicationId,
    );

    final remoteStream = subscription.stream;
    expect(remoteStream, isA<RemoteDataStream>());

    final streamCompleter = Completer<String>();
    final remoteDataStream = remoteStream as RemoteDataStream;
    remoteDataStream.onDataHandler = (data) {
      if (!streamCompleter.isCompleted) {
        streamCompleter.complete(data);
      }
    };

    final message = 'hello-p2p-${DateTime.now().millisecondsSinceEpoch}';
    final wrote = await localDataStream.write(message);
    expect(wrote, isTrue);

    final received = await streamCompleter.future.timeout(
      const Duration(seconds: 20),
    );
    expect(received, message);

    remoteDataStream.onDataHandler = null;

    final left = await room.leave();
    expect(left, isTrue);

    final disposed = await Context.dispose();
    expect(disposed, isTrue);
  });
}
