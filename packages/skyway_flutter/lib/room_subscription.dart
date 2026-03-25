import 'room_stream.dart';

class RoomSubscription {
  RoomSubscription._(this._raw);

  final Map<String, dynamic> _raw;

  factory RoomSubscription.fromMap(Map<String, dynamic> raw) {
    return RoomSubscription._(Map<String, dynamic>.from(raw));
  }

  String get id => _raw['id']?.toString() ?? '';

  String get publicationId => _raw['publicationId']?.toString() ?? '';

  String get subscriberId => _raw['subscriberId']?.toString() ?? '';

  String get state => _raw['state']?.toString() ?? '';

  String get type => normalizeRemoteStreamType(_raw['type']?.toString() ?? '');

  RemoteStream get stream => remoteStreamFromType(type, subscriptionId: id);

  Map<String, dynamic> toMap() => Map<String, dynamic>.from(_raw);
}
