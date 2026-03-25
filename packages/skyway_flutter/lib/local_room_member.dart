import 'local_stream.dart';
import 'skyway_flutter_platform_interface.dart';
import 'room_publication.dart';
import 'room_subscription.dart';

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
    if (isSfu && stream.type.toLowerCase() == 'data') {
      throw UnsupportedError(
        'Data stream publish is not supported in SFU room.',
      );
    }
    final publication = await SkywayFlutterPlatform.instance.publish(
      stream: stream,
      memberId: id,
    );
    return RoomPublication.fromMap(publication);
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
}
