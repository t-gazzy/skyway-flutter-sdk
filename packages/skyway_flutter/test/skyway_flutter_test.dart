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
  Future<Map<String, dynamic>> subscribePublication({
    required String publicationId,
  }) => Future.value({
    'id': 'mock-subscription-id',
    'state': 'subscribed',
    'publicationId': publicationId,
    'subscriberId': 'mock-member-id',
  });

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

  test('findOrCreateRoom', () async {
    SkywayFlutter skywayFlutterPlugin = SkywayFlutter();
    MockSkywayFlutterPlatform fakePlatform = MockSkywayFlutterPlatform();
    SkywayFlutterPlatform.instance = fakePlatform;

    final room = await skywayFlutterPlugin.findOrCreateRoom(name: 'test-room');
    expect(room['id'], isNotEmpty);
    expect(room['name'], 'test-room');
    expect(room['type'], 'p2p');
    expect(room['memberCount'], 0);
    expect(room['publicationCount'], 0);
    expect(room['subscriptionCount'], 0);
  });

  test('findOrCreateRoom sfu type', () async {
    SkywayFlutter skywayFlutterPlugin = SkywayFlutter();
    MockSkywayFlutterPlatform fakePlatform = MockSkywayFlutterPlatform();
    SkywayFlutterPlatform.instance = fakePlatform;

    final room = await skywayFlutterPlugin.findOrCreateRoom(
      name: 'sfu-room',
      roomType: 'sfu',
    );
    expect(room['id'], isNotEmpty);
    expect(room['name'], 'sfu-room');
    expect(room['type'], 'sfu');
  });

  test('joinRoom', () async {
    SkywayFlutter skywayFlutterPlugin = SkywayFlutter();
    MockSkywayFlutterPlatform fakePlatform = MockSkywayFlutterPlatform();
    SkywayFlutterPlatform.instance = fakePlatform;

    final member = await skywayFlutterPlugin.joinRoom(
      roomName: 'join-room',
      roomType: 'p2p',
      memberName: 'local-member',
      memberMetadata: 'meta',
    );

    expect(member['id'], 'mock-member-id');
    expect(member['name'], 'local-member');
    expect(member['metadata'], 'meta');
    expect(member['side'], 'local');
    expect(member['state'], 'joined');
    expect(member['roomName'], 'join-room');
    expect(member['roomType'], 'p2p');
  });

  test('roomEvents', () async {
    SkywayFlutter skywayFlutterPlugin = SkywayFlutter();
    MockSkywayFlutterPlatform fakePlatform = MockSkywayFlutterPlatform();
    SkywayFlutterPlatform.instance = fakePlatform;

    final events = skywayFlutterPlugin.roomEvents();
    expect(events, isA<Stream<Map<String, dynamic>>>());
  });

  test('subscribePublication', () async {
    SkywayFlutter skywayFlutterPlugin = SkywayFlutter();
    MockSkywayFlutterPlatform fakePlatform = MockSkywayFlutterPlatform();
    SkywayFlutterPlatform.instance = fakePlatform;

    final subscription = await skywayFlutterPlugin.subscribePublication(
      publicationId: 'mock-publication-id',
    );
    expect(subscription['id'], 'mock-subscription-id');
    expect(subscription['state'], 'subscribed');
    expect(subscription['publicationId'], 'mock-publication-id');
    expect(subscription['subscriberId'], 'mock-member-id');
  });

  test('publishVideo', () async {
    SkywayFlutter skywayFlutterPlugin = SkywayFlutter();
    MockSkywayFlutterPlatform fakePlatform = MockSkywayFlutterPlatform();
    SkywayFlutterPlatform.instance = fakePlatform;

    final publication = await skywayFlutterPlugin.publishVideo();
    expect(publication['publicationId'], 'mock-video-publication-id');
    expect(publication['type'], 'video');
  });

  test('listPublications', () async {
    SkywayFlutter skywayFlutterPlugin = SkywayFlutter();
    MockSkywayFlutterPlatform fakePlatform = MockSkywayFlutterPlatform();
    SkywayFlutterPlatform.instance = fakePlatform;

    final publications = await skywayFlutterPlugin.listPublications();
    expect(publications, isNotEmpty);
    expect(publications.first['publicationId'], 'mock-publication-id');
  });
}
