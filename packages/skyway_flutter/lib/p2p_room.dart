import 'room.dart';
import 'skyway_flutter_platform_interface.dart';
import 'local_room_member.dart';

class P2PRoom extends Room {
  P2PRoom._(Map<String, dynamic> raw) : super.base(raw);

  factory P2PRoom.fromMap(Map<String, dynamic> raw) {
    return P2PRoom._(raw);
  }

  static Future<P2PRoom> findOrCreate({required String name}) async {
    final room = await SkywayFlutterPlatform.instance.findOrCreateRoom(
      name: name,
      roomType: 'p2p',
    );
    return P2PRoom.fromMap(room);
  }

  @override
  Future<LocalP2PRoomMember> join({
    String? memberName,
    String? memberMetadata,
  }) async {
    final resolvedRoomName = name.isNotEmpty ? name : id;
    final raw = await SkywayFlutterPlatform.instance.joinRoom(
      roomName: resolvedRoomName,
      roomType: 'p2p',
      memberName: memberName,
      memberMetadata: memberMetadata,
    );
    final member = LocalRoomMember.fromMap(
      roomName: resolvedRoomName,
      roomType: 'p2p',
      raw: raw,
    );
    if (member is LocalP2PRoomMember) {
      return member;
    }
    throw StateError(
      'Expected LocalP2PRoomMember but got ${member.runtimeType}',
    );
  }
}
