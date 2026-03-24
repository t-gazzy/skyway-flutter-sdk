import 'room.dart';
import 'skyway_flutter_platform_interface.dart';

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
}
