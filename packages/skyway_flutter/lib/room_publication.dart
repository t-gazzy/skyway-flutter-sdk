import 'room_stream.dart';

class RoomPublication {
  RoomPublication._(this._raw);

  final Map<String, dynamic> _raw;

  factory RoomPublication.fromMap(Map<String, dynamic> raw) {
    return RoomPublication._(Map<String, dynamic>.from(raw));
  }

  String get publicationId =>
      (_raw['publicationId'] ?? _raw['id'])?.toString() ?? '';

  String get id => publicationId;

  String get publisherId => _raw['publisherId']?.toString() ?? '';

  String get type => normalizeRemoteStreamType(_raw['type']?.toString() ?? '');

  String get state => _raw['state']?.toString() ?? '';

  RemoteStream get stream => remoteStreamFromType(type);

  Map<String, dynamic> toMap() => Map<String, dynamic>.from(_raw);
}
