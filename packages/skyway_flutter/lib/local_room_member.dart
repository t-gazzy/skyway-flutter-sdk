import 'dart:async';

import 'local_stream.dart';
import 'skyway_flutter_platform_interface.dart';
import 'room_publication.dart';
import 'room_subscription.dart';

typedef LocalRoomMemberEventCallback =
    FutureOr<void> Function(Map<String, dynamic> event);

class LocalRoomMember {
  LocalRoomMember._({
    required String roomName,
    required String roomType,
    required Map<String, dynamic> raw,
  }) : _roomName = roomName,
       _roomType = roomType,
       _raw = Map<String, dynamic>.from(raw);

  final String _roomName;
  final String _roomType;
  final Map<String, dynamic> _raw;

  factory LocalRoomMember.fromMap({
    required String roomName,
    required String roomType,
    required Map<String, dynamic> raw,
  }) {
    final normalizedType = _normalizeRoomType(roomType);
    if (normalizedType.contains('sfu')) {
      return LocalSFURoomMember._(
        roomName: roomName,
        roomType: 'sfu',
        raw: raw,
      );
    }
    return LocalP2PRoomMember._(roomName: roomName, roomType: 'p2p', raw: raw);
  }

  static String _normalizeRoomType(String rawRoomType) {
    final value = rawRoomType.toLowerCase();
    if (value.contains('sfu')) return 'sfu';
    if (value.contains('p2p')) return 'p2p';
    if (RegExp(r'rawvalue:\s*1').hasMatch(value)) return 'sfu';
    if (RegExp(r'rawvalue:\s*0').hasMatch(value)) return 'p2p';
    return value;
  }

  String get id => _raw['id']?.toString() ?? '';

  String get name => _raw['name']?.toString() ?? '';

  String get metadata => _raw['metadata']?.toString() ?? '';

  String get state => _raw['state']?.toString() ?? '';

  String get side => _raw['side']?.toString() ?? '';

  String get roomId => _raw['roomId']?.toString() ?? '';

  String get roomName => _roomName;

  String get roomType => _roomType;

  bool get isSfu => roomType.toLowerCase() == 'sfu';

  bool get isP2p => roomType.toLowerCase() == 'p2p';

  Map<String, dynamic> toMap() => Map<String, dynamic>.from(_raw);

  Future<RoomPublication> publish({required LocalStream stream}) async {
    final publication = await SkywayFlutterPlatform.instance.publish(
      stream: stream,
      memberId: id,
    );
    return RoomPublication.fromMap(publication);
  }

  Future<RoomPublication> publishAudio() {
    const source = MicrophoneSource();
    return publish(stream: source.createStream());
  }

  Future<RoomPublication> publishVideo() {
    const source = CameraSource();
    return publish(stream: source.createStream());
  }

  Future<RoomSubscription> subscribe({required String publicationId}) async {
    final subscription = await SkywayFlutterPlatform.instance
        .subscribePublication(publicationId: publicationId, memberId: id);
    return RoomSubscription.fromMap(subscription);
  }

  Future<bool> unpublish({required String publicationId}) {
    return SkywayFlutterPlatform.instance.unpublishPublication(
      publicationId: publicationId,
      memberId: id,
    );
  }

  Future<bool> unsubscribe({required String subscriptionId}) {
    return SkywayFlutterPlatform.instance.unsubscribePublication(
      subscriptionId: subscriptionId,
      memberId: id,
    );
  }

  Future<RoomPublication> publishSfu({required LocalStream stream}) {
    if (this is LocalSFURoomMember) {
      return publish(stream: stream);
    }
    throw StateError('publishSfu can only be used in sfu room.');
  }

  Future<RoomSubscription> subscribeSfu({required String publicationId}) {
    if (this is LocalSFURoomMember) {
      return subscribe(publicationId: publicationId);
    }
    throw StateError('subscribeSfu can only be used in sfu room.');
  }

  StreamSubscription<Map<String, dynamic>> addEventListener(
    LocalRoomMemberEventCallback onEvent,
  ) {
    return SkywayFlutterPlatform.instance.roomEvents().listen((event) {
      if (_isMemberRelatedEvent(event)) {
        onEvent(event);
      }
    });
  }

  bool _isMemberRelatedEvent(Map<String, dynamic> event) {
    final data = event['data'];
    final payload = data is Map
        ? Map<String, dynamic>.from(data)
        : Map<String, dynamic>.from(event);

    final publisherId = payload['publisherId']?.toString() ?? '';
    final subscriberId = payload['subscriberId']?.toString() ?? '';
    final memberId = payload['memberId']?.toString() ?? '';

    if (publisherId == id || subscriberId == id || memberId == id) {
      return true;
    }

    // Some event payloads don't carry member identifiers.
    return publisherId.isEmpty && subscriberId.isEmpty && memberId.isEmpty;
  }
}

class LocalP2PRoomMember extends LocalRoomMember {
  LocalP2PRoomMember._({
    required super.roomName,
    required super.roomType,
    required super.raw,
  }) : super._();
}

class LocalSFURoomMember extends LocalRoomMember {
  LocalSFURoomMember._({
    required super.roomName,
    required super.roomType,
    required super.raw,
  }) : super._();

  @override
  Future<RoomPublication> publishSfu({required LocalStream stream}) {
    return publish(stream: stream);
  }

  @override
  Future<RoomSubscription> subscribeSfu({required String publicationId}) {
    return subscribe(publicationId: publicationId);
  }
}
