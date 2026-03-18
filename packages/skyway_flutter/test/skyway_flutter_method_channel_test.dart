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
            case 'findOrCreateRoom':
              final args = methodCall.arguments as Map;
              return <String, dynamic>{
                'id': 'channel-room-id',
                'name': args['name'] as String,
                'type': args['type'] as String,
                'metadata': null,
                'state': 'opened',
                'memberCount': 1,
                'publicationCount': 2,
                'subscriptionCount': 3,
              };
            case 'joinRoom':
              final args = methodCall.arguments as Map;
              return <String, dynamic>{
                'id': 'channel-member-id',
                'name': args['memberName'] as String?,
                'metadata': args['memberMetadata'] as String?,
                'side': 'local',
                'state': 'joined',
                'publicationCount': 0,
                'subscriptionCount': 0,
                'roomId': 'channel-room-id',
                'roomName': args['roomName'] as String,
                'roomType': args['type'] as String,
              };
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

  test('findOrCreateRoom', () async {
    final room = await platform.findOrCreateRoom(name: 'room-a');
    expect(room['id'], 'channel-room-id');
    expect(room['name'], 'room-a');
    expect(room['type'], 'p2p');
    expect(room['memberCount'], 1);
    expect(room['publicationCount'], 2);
    expect(room['subscriptionCount'], 3);
  });

  test('joinRoom', () async {
    final member = await platform.joinRoom(
      roomName: 'room-a',
      memberName: 'local-member',
      memberMetadata: 'meta',
    );
    expect(member['id'], 'channel-member-id');
    expect(member['name'], 'local-member');
    expect(member['metadata'], 'meta');
    expect(member['side'], 'local');
    expect(member['state'], 'joined');
    expect(member['roomName'], 'room-a');
    expect(member['roomType'], 'p2p');
  });
}
