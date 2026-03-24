import 'room.dart';
import 'skyway_flutter_platform_interface.dart';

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
}
