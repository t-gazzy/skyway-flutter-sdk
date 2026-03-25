import 'room.dart';
import 'skyway_flutter_platform_interface.dart';
import 'local_room_member.dart';

class SFURoom extends Room {
  SFURoom._(Map<String, dynamic> raw) : super.base(raw);

  factory SFURoom.fromMap(Map<String, dynamic> raw) {
    return SFURoom._(raw);
  }

  static Future<SFURoom> findOrCreate({required String name}) async {
    final room = await SkywayFlutterPlatform.instance.findOrCreateRoom(
      name: name,
      roomType: 'sfu',
    );
    return SFURoom.fromMap(room);
  }

  @override
  Future<LocalSFURoomMember> join({
    String? memberName,
    String? memberMetadata,
  }) async {
    final resolvedRoomName = name.isNotEmpty ? name : id;
    final raw = await SkywayFlutterPlatform.instance.joinRoom(
      roomName: resolvedRoomName,
      roomType: 'sfu',
      memberName: memberName,
      memberMetadata: memberMetadata,
    );
    final member = LocalRoomMember.fromMap(
      roomName: resolvedRoomName,
      roomType: 'sfu',
      raw: raw,
    );
    if (member is LocalSFURoomMember) {
      return member;
    }
    throw StateError(
      'Expected LocalSFURoomMember but got ${member.runtimeType}',
    );
  }
}
