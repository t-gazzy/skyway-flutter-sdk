import 'dart:async';

import 'skyway_flutter_platform_interface.dart';
import 'local_room_member.dart';
import 'room_publication.dart';

typedef RoomEventCallback = FutureOr<void> Function(Map<String, dynamic> event);

class Room {
  Room.base(Map<String, dynamic> raw) : _raw = Map<String, dynamic>.from(raw);

  final Map<String, dynamic> _raw;

  factory Room.fromMap(Map<String, dynamic> raw) {
    return Room.base(raw);
  }

  String get id => _raw['id']?.toString() ?? '';

  String get name => _raw['name']?.toString() ?? '';

  String get type => _raw['type']?.toString() ?? 'p2p';

  bool get isSfu => type.toLowerCase() == 'sfu';

  bool get isP2p => type.toLowerCase() == 'p2p';

  String get metadata => _raw['metadata']?.toString() ?? '';

  String get state => _raw['state']?.toString() ?? '';

  int get memberCount => _parseCount(_raw['memberCount']);

  int get publicationCount => _parseCount(_raw['publicationCount']);

  int get subscriptionCount => _parseCount(_raw['subscriptionCount']);

  Map<String, dynamic> toMap() => Map<String, dynamic>.from(_raw);

  static int _parseCount(dynamic rawCount) {
    if (rawCount is int) return rawCount;
    return int.tryParse(rawCount?.toString() ?? '') ?? 0;
  }

  Future<LocalRoomMember> join({
    String? memberName,
    String? memberMetadata,
  }) async {
    final resolvedRoomName = name.isNotEmpty ? name : id;
    final member = await SkywayFlutterPlatform.instance.joinRoom(
      roomName: resolvedRoomName,
      roomType: type,
      memberName: memberName,
      memberMetadata: memberMetadata,
    );
    return LocalRoomMember.fromMap(
      roomName: resolvedRoomName,
      roomType: type,
      raw: member,
    );
  }

  Stream<Map<String, dynamic>> events() =>
      SkywayFlutterPlatform.instance.roomEvents();

  StreamSubscription<Map<String, dynamic>> addEventListener(
    RoomEventCallback onEvent,
  ) {
    return events().listen((event) {
      if (_isRoomEvent(event)) {
        onEvent(event);
      }
    });
  }

  bool _isRoomEvent(Map<String, dynamic> event) {
    final data = event['data'];
    if (data is! Map) return true;

    final payload = Map<String, dynamic>.from(data);
    final eventRoomId = payload['roomId']?.toString() ?? '';
    final eventRoomName = payload['roomName']?.toString() ?? '';
    if (eventRoomId.isNotEmpty && eventRoomId == id) return true;
    if (eventRoomName.isNotEmpty && eventRoomName == name) return true;

    // Some platforms do not include room identifiers in event payloads.
    if (eventRoomId.isEmpty && eventRoomName.isEmpty) return true;
    return false;
  }

  Future<bool> leave() {
    final resolvedRoomName = name.isNotEmpty ? name : id;
    return SkywayFlutterPlatform.instance.leaveRoom(
      roomName: resolvedRoomName,
      roomType: type,
    );
  }

  Future<List<RoomPublication>> listPublications() async {
    final publications = await SkywayFlutterPlatform.instance
        .listPublications();
    return publications.map(RoomPublication.fromMap).toList();
  }
}
