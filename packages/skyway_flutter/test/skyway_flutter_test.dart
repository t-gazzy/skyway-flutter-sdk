import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:skyway_flutter/skyway_flutter.dart';
import 'package:skyway_flutter/skyway_flutter_platform_interface.dart';
import 'package:skyway_flutter/skyway_flutter_method_channel.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';

class MockSkywayFlutterPlatform
    with MockPlatformInterfaceMixin
    implements SkywayFlutterPlatform {
  final StreamController<Map<String, dynamic>> _roomEventsController =
      StreamController<Map<String, dynamic>>.broadcast();
  final StreamController<Map<String, dynamic>> _contextEventsController =
      StreamController<Map<String, dynamic>>.broadcast();

  void emitRoomEvent(String event, {Map<String, dynamic>? data}) {
    _roomEventsController.add({
      'event': event,
      ...?(data != null ? {'data': data} : null),
    });
  }

  void emitContextEvent(String event, {Map<String, dynamic>? data}) {
    _contextEventsController.add({
      'event': event,
      ...?(data != null ? {'data': data} : null),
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
  Stream<Map<String, dynamic>> roomEvents() => _roomEventsController.stream;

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
  Future<Map<String, dynamic>> publish({
    required LocalStream stream,
    String? memberId,
  }) {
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
    String? memberId,
  }) => Future.value({
    'id': 'mock-subscription-id',
    'state': 'subscribed',
    'publicationId': publicationId,
    'subscriberId': 'mock-member-id',
    'type': 'audio',
  });

  @override
  Future<bool> unpublishPublication({
    required String publicationId,
    String? memberId,
  }) => Future.value(publicationId.isNotEmpty);

  @override
  Future<bool> unsubscribePublication({
    required String subscriptionId,
    String? memberId,
  }) => Future.value(subscriptionId.isNotEmpty);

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
    expect(member, isA<LocalP2PRoomMember>());
  });

  test('SFU join returns LocalSFURoomMember', () async {
    MockSkywayFlutterPlatform fakePlatform = MockSkywayFlutterPlatform();
    SkywayFlutterPlatform.instance = fakePlatform;

    final room = await SFURoom.findOrCreate(name: 'sfu-join-room');
    final member = await room.join();

    expect(member.roomType, 'sfu');
    expect(member, isA<LocalSFURoomMember>());
  });

  test('Room.type recognizes iOS enum rawValue string as SFU', () {
    final room = Room.fromMap({
      'id': 'r1',
      'name': 'n1',
      'type': 'SKWRoomType(rawValue: 1)',
    });
    expect(room.type, 'sfu');
    expect(room.isSfu, true);
  });

  test('LocalRoomMember.fromMap recognizes iOS enum rawValue roomType', () {
    final member = LocalRoomMember.fromMap(
      roomName: 'n1',
      roomType: 'SKWRoomType(rawValue: 1)',
      raw: {'id': 'm1', 'roomId': 'r1'},
    );
    expect(member, isA<LocalSFURoomMember>());
    expect(member.isSfu, true);
  });

  test('room event callback registration', () async {
    MockSkywayFlutterPlatform fakePlatform = MockSkywayFlutterPlatform();
    SkywayFlutterPlatform.instance = fakePlatform;

    final room = await P2PRoom.findOrCreate(name: 'event-room');
    final sub = room.addEventListener((_) {});
    expect(sub, isA<StreamSubscription<Map<String, dynamic>>>());
    await sub.cancel();
  });

  test('room publication handlers are called from room events', () async {
    final fakePlatform = MockSkywayFlutterPlatform();
    SkywayFlutterPlatform.instance = fakePlatform;

    final room = await P2PRoom.findOrCreate(name: 'event-room');
    RoomPublication? published;
    int? publicationCount;

    room.onStreamPublishedHandler = (publication) {
      published = publication;
    };
    room.onPublicationListChangedHandler = (count) {
      publicationCount = count;
    };

    fakePlatform.emitRoomEvent(
      'roomDidPublishStream',
      data: {
        'roomName': 'event-room',
        'publicationId': 'pub-1',
        'publisherId': 'remote-1',
        'type': 'video',
      },
    );
    fakePlatform.emitRoomEvent(
      'roomPublicationListDidChange',
      data: {'roomName': 'event-room', 'publicationCount': 3},
    );

    await Future<void>.delayed(const Duration(milliseconds: 10));

    expect(published, isNotNull);
    expect(published!.id, 'pub-1');
    expect(published!.type, 'video');
    expect(publicationCount, 3);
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

  test('SFU member cannot publish data stream', () async {
    final fakePlatform = MockSkywayFlutterPlatform();
    SkywayFlutterPlatform.instance = fakePlatform;

    final room = await SFURoom.findOrCreate(name: 'sfu-room');
    final member = await room.join();

    expect(
      () => member.publish(stream: LocalDataStream()),
      throwsA(isA<UnsupportedError>()),
    );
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

  test('RemoteDataStream onDataHandler receives matching events', () async {
    final fakePlatform = MockSkywayFlutterPlatform();
    SkywayFlutterPlatform.instance = fakePlatform;

    final stream =
        remoteStreamFromType('data', subscriptionId: 'sub-1')
            as RemoteDataStream;

    String? received;
    stream.onDataHandler = (data) {
      received = data;
    };

    fakePlatform.emitRoomEvent(
      'roomDataStreamDidReceive',
      data: {'subscriptionId': 'sub-1', 'data': 'hello'},
    );

    await Future<void>.delayed(const Duration(milliseconds: 10));

    expect(received, 'hello');

    stream.onDataHandler = null;
  });

  test(
    'RemoteDataStream onDataHandler accepts event without subscriptionId',
    () async {
      final fakePlatform = MockSkywayFlutterPlatform();
      SkywayFlutterPlatform.instance = fakePlatform;

      final stream =
          remoteStreamFromType('data', subscriptionId: 'sub-1')
              as RemoteDataStream;

      String? received;
      stream.onDataHandler = (data) {
        received = data;
      };

      fakePlatform.emitRoomEvent(
        'roomDataStreamDidReceive',
        data: {'data': 'hello-without-sub-id'},
      );

      await Future<void>.delayed(const Duration(milliseconds: 10));

      expect(received, 'hello-without-sub-id');

      stream.onDataHandler = null;
    },
  );
}
