import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:skyway_flutter/skyway_flutter.dart';
import 'package:skyway_flutter/skyway_flutter_platform_interface.dart';
import 'package:skyway_flutter/skyway_flutter_method_channel.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';

class MockSkywayFlutterPlatform
    with MockPlatformInterfaceMixin
    implements SkywayFlutterPlatform {
  final StreamController<Map<String, dynamic>> _contextEventsController =
      StreamController<Map<String, dynamic>>.broadcast();

  void emitContextEvent(String event, {Map<String, dynamic>? data}) {
    _contextEventsController.add({
      'event': event,
      if (data != null) 'data': data,
    });
  }

  @override
  Future<bool> setup({required String token}) =>
      Future.value(token == 'ok-token');

  @override
  Future<bool> setupForDev({required String appId, required String secretKey}) {
    return Future.value(appId.isNotEmpty && secretKey.isNotEmpty);
  }

  @override
  Future<bool> isSetup() => Future.value(true);

  @override
  Future<bool> dispose() => Future.value(true);

  @override
  Future<Map<String, dynamic>> findOrCreateRoom({
    required String name,
    String roomType = 'p2p',
  }) => Future.value({
    'id': 'mock-room-id',
    'name': name,
    'type': roomType,
    'metadata': null,
    'state': 'opened',
    'memberCount': 0,
    'publicationCount': 0,
    'subscriptionCount': 0,
  });

  @override
  Future<Map<String, dynamic>> joinRoom({
    required String roomName,
    String roomType = 'p2p',
    String? memberName,
    String? memberMetadata,
  }) => Future.value({
    'id': 'mock-member-id',
    'name': memberName,
    'metadata': memberMetadata,
    'side': 'local',
    'state': 'joined',
    'publicationCount': 0,
    'subscriptionCount': 0,
    'roomId': 'mock-room-id',
    'roomName': roomName,
    'roomType': roomType,
  });

  @override
  Stream<Map<String, dynamic>> roomEvents() =>
      const Stream<Map<String, dynamic>>.empty();

  @override
  Stream<Map<String, dynamic>> contextEvents() =>
      _contextEventsController.stream;

  @override
  Future<bool> leaveRoom({required String roomName, String roomType = 'p2p'}) =>
      Future.value(true);

  @override
  Future<Map<String, dynamic>> publishAudio() => Future.value({
    'publicationId': 'mock-publication-id',
    'state': 'enabled',
    'type': 'audio',
  });

  @override
  Future<Map<String, dynamic>> publishVideo() => Future.value({
    'publicationId': 'mock-video-publication-id',
    'state': 'enabled',
    'type': 'video',
  });

  @override
  Future<Map<String, dynamic>> publish({required LocalStream stream}) {
    switch (stream.type) {
      case 'audio':
        return publishAudio();
      case 'video':
        return publishVideo();
      default:
        return Future.value({
          'publicationId': 'mock-${stream.type}-publication-id',
          'state': 'enabled',
          'type': stream.type,
        });
    }
  }

  @override
  Future<Map<String, dynamic>> subscribePublication({
    required String publicationId,
  }) => Future.value({
    'id': 'mock-subscription-id',
    'state': 'subscribed',
    'publicationId': publicationId,
    'subscriberId': 'mock-member-id',
    'type': 'audio',
  });

  @override
  Future<bool> unpublishPublication({required String publicationId}) =>
      Future.value(publicationId.isNotEmpty);

  @override
  Future<bool> unsubscribePublication({required String subscriptionId}) =>
      Future.value(subscriptionId.isNotEmpty);

  @override
  Future<bool> attachRemoteVideoStream({
    required String subscriptionId,
    required Object nativeViewOrRenderer,
  }) => Future.value(
    subscriptionId.isNotEmpty && nativeViewOrRenderer.toString().isNotEmpty,
  );

  @override
  Future<bool> writeDataStream({
    required String streamId,
    required String data,
  }) => Future.value(streamId.isNotEmpty && data.isNotEmpty);

  @override
  Future<List<Map<String, dynamic>>> listPublications() =>
      Future.value(<Map<String, dynamic>>[
        {
          'publicationId': 'mock-publication-id',
          'publisherId': 'remote-member-id',
          'state': 'enabled',
          'type': 'audio',
        },
      ]);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final SkywayFlutterPlatform initialPlatform = SkywayFlutterPlatform.instance;

  test('$MethodChannelSkywayFlutter is the default instance', () {
    expect(initialPlatform, isInstanceOf<MethodChannelSkywayFlutter>());
  });

  test('setup', () async {
    MockSkywayFlutterPlatform fakePlatform = MockSkywayFlutterPlatform();
    SkywayFlutterPlatform.instance = fakePlatform;

    expect(await Context.setup(token: 'ok-token'), true);
  });

  test('isSetup', () async {
    MockSkywayFlutterPlatform fakePlatform = MockSkywayFlutterPlatform();
    SkywayFlutterPlatform.instance = fakePlatform;

    expect(await Context.isSetup(), true);
  });

  test('setupForDev', () async {
    MockSkywayFlutterPlatform fakePlatform = MockSkywayFlutterPlatform();
    SkywayFlutterPlatform.instance = fakePlatform;

    expect(await Context.setupForDev(appId: 'app', secretKey: 'secret'), true);
  });

  test('dispose', () async {
    MockSkywayFlutterPlatform fakePlatform = MockSkywayFlutterPlatform();
    SkywayFlutterPlatform.instance = fakePlatform;

    expect(await Context.dispose(), true);
  });

  test('context handlers are called from context events', () async {
    final fakePlatform = MockSkywayFlutterPlatform();
    SkywayFlutterPlatform.instance = fakePlatform;

    var onErrorCalled = false;
    var onStartReconnectCalled = false;
    var onReconnectSuccessCalled = false;

    Context.onErrorHandler = (_) {
      onErrorCalled = true;
    };
    Context.onStartReconnectHandler = () {
      onStartReconnectCalled = true;
    };
    Context.onReconnectSuccessHandler = () {
      onReconnectSuccessCalled = true;
    };

    await Context.setupForDev(appId: 'app', secretKey: 'secret');

    fakePlatform.emitContextEvent(
      'contextOnError',
      data: {'message': 'test error'},
    );
    fakePlatform.emitContextEvent('contextOnStartReconnect');
    fakePlatform.emitContextEvent('contextOnReconnectSuccess');

    await Future<void>.delayed(const Duration(milliseconds: 10));

    expect(onErrorCalled, true);
    expect(onStartReconnectCalled, true);
    expect(onReconnectSuccessCalled, true);
  });

  test('P2PRoom.findOrCreate returns P2P room with base properties', () async {
    MockSkywayFlutterPlatform fakePlatform = MockSkywayFlutterPlatform();
    SkywayFlutterPlatform.instance = fakePlatform;

    final room = await P2PRoom.findOrCreate(name: 'test-room');
    expect(room.id, 'mock-room-id');
    expect(room.name, 'test-room');
    expect(room.type, 'p2p');
    expect(room.isP2p, true);
    expect(room.isSfu, false);
    expect(room.memberCount, 0);
    expect(room.publicationCount, 0);
    expect(room.subscriptionCount, 0);
  });

  test('SFURoom.findOrCreate returns SFU room with base properties', () async {
    MockSkywayFlutterPlatform fakePlatform = MockSkywayFlutterPlatform();
    SkywayFlutterPlatform.instance = fakePlatform;

    final room = await SFURoom.findOrCreate(name: 'sfu-room');
    expect(room.id, 'mock-room-id');
    expect(room.name, 'sfu-room');
    expect(room.type, 'sfu');
    expect(room.isSfu, true);
    expect(room.isP2p, false);
  });

  test('join returns LocalRoomMember object with properties', () async {
    MockSkywayFlutterPlatform fakePlatform = MockSkywayFlutterPlatform();
    SkywayFlutterPlatform.instance = fakePlatform;

    final room = await P2PRoom.findOrCreate(name: 'join-room');
    final member = await room.join(
      memberName: 'local-member',
      memberMetadata: 'meta',
    );

    expect(member.id, 'mock-member-id');
    expect(member.name, 'local-member');
    expect(member.metadata, 'meta');
    expect(member.side, 'local');
    expect(member.state, 'joined');
    expect(member.roomName, 'join-room');
    expect(member.roomType, 'p2p');
  });

  test('room event callback registration', () async {
    MockSkywayFlutterPlatform fakePlatform = MockSkywayFlutterPlatform();
    SkywayFlutterPlatform.instance = fakePlatform;

    final room = await P2PRoom.findOrCreate(name: 'event-room');
    final sub = room.addEventListener((_) {});
    expect(sub, isA<StreamSubscription<Map<String, dynamic>>>());
    await sub.cancel();
  });

  test('publish and subscribe on LocalRoomMember instance', () async {
    MockSkywayFlutterPlatform fakePlatform = MockSkywayFlutterPlatform();
    SkywayFlutterPlatform.instance = fakePlatform;

    final room = await P2PRoom.findOrCreate(name: 'pub-room');
    final member = await room.join();

    const audioSource = MicrophoneSource();
    final publication = await member.publish(
      stream: audioSource.createStream(),
    );
    expect(publication.id, 'mock-publication-id');
    expect(publication.type, 'audio');
    expect(publication.stream.isAudio, true);

    final subscription = await member.subscribe(
      publicationId: 'mock-publication-id',
    );
    expect(subscription.id, 'mock-subscription-id');
    expect(subscription.state, 'subscribed');
    expect(subscription.publicationId, 'mock-publication-id');
    expect(subscription.subscriberId, 'mock-member-id');
    expect(subscription.stream.isAudio, true);

    final unpublished = await member.unpublish(publicationId: publication.id);
    expect(unpublished, true);

    final unsubscribed = await member.unsubscribe(
      subscriptionId: subscription.id,
    );
    expect(unsubscribed, true);
  });

  test('Room.listPublications returns RoomPublication objects', () async {
    MockSkywayFlutterPlatform fakePlatform = MockSkywayFlutterPlatform();
    SkywayFlutterPlatform.instance = fakePlatform;

    final room = await P2PRoom.findOrCreate(name: 'list-room');
    final publications = await room.listPublications();
    expect(publications, isNotEmpty);
    expect(publications.first.id, 'mock-publication-id');
    expect(publications.first.type, 'audio');
  });
}
