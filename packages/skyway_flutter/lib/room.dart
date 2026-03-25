import 'dart:async';

import 'skyway_flutter_platform_interface.dart';
import 'local_room_member.dart';
import 'room_publication.dart';

typedef RoomEventCallback = FutureOr<void> Function(Map<String, dynamic> event);
typedef RoomPublicationEventCallback =
    FutureOr<void> Function(RoomPublication publication);
typedef RoomPublicationListChangedCallback =
    FutureOr<void> Function(int publicationCount);

class Room {
  Room.base(Map<String, dynamic> raw) : _raw = Map<String, dynamic>.from(raw);

  final Map<String, dynamic> _raw;
  StreamSubscription<Map<String, dynamic>>? _handlerSubscription;

  RoomEventCallback? _onEventHandler;
  RoomPublicationListChangedCallback? _onPublicationListChangedHandler;
  RoomPublicationEventCallback? _onStreamPublishedHandler;
  RoomPublicationEventCallback? _onStreamUnpublishedHandler;
  RoomPublicationEventCallback? _onPublicationEnabledHandler;
  RoomPublicationEventCallback? _onPublicationDisabledHandler;
  RoomPublicationEventCallback? _onPublicationMetadataUpdatedHandler;

  factory Room.fromMap(Map<String, dynamic> raw) {
    return Room.base(raw);
  }

  RoomEventCallback? get onEventHandler => _onEventHandler;
  set onEventHandler(RoomEventCallback? handler) {
    _onEventHandler = handler;
    _syncHandlerSubscription();
  }

  RoomPublicationListChangedCallback? get onPublicationListChangedHandler =>
      _onPublicationListChangedHandler;
  set onPublicationListChangedHandler(
    RoomPublicationListChangedCallback? handler,
  ) {
    _onPublicationListChangedHandler = handler;
    _syncHandlerSubscription();
  }

  RoomPublicationEventCallback? get onStreamPublishedHandler =>
      _onStreamPublishedHandler;
  set onStreamPublishedHandler(RoomPublicationEventCallback? handler) {
    _onStreamPublishedHandler = handler;
    _syncHandlerSubscription();
  }

  RoomPublicationEventCallback? get onStreamUnpublishedHandler =>
      _onStreamUnpublishedHandler;
  set onStreamUnpublishedHandler(RoomPublicationEventCallback? handler) {
    _onStreamUnpublishedHandler = handler;
    _syncHandlerSubscription();
  }

  RoomPublicationEventCallback? get onPublicationEnabledHandler =>
      _onPublicationEnabledHandler;
  set onPublicationEnabledHandler(RoomPublicationEventCallback? handler) {
    _onPublicationEnabledHandler = handler;
    _syncHandlerSubscription();
  }

  RoomPublicationEventCallback? get onPublicationDisabledHandler =>
      _onPublicationDisabledHandler;
  set onPublicationDisabledHandler(RoomPublicationEventCallback? handler) {
    _onPublicationDisabledHandler = handler;
    _syncHandlerSubscription();
  }

  RoomPublicationEventCallback? get onPublicationMetadataUpdatedHandler =>
      _onPublicationMetadataUpdatedHandler;
  set onPublicationMetadataUpdatedHandler(
    RoomPublicationEventCallback? handler,
  ) {
    _onPublicationMetadataUpdatedHandler = handler;
    _syncHandlerSubscription();
  }

  String get id => _raw['id']?.toString() ?? '';

  String get name => _raw['name']?.toString() ?? '';

  String get type {
    final rawType = _raw['type']?.toString().toLowerCase() ?? 'p2p';
    if (rawType.contains('sfu')) return 'sfu';
    if (rawType.contains('p2p')) return 'p2p';
    if (RegExp(r'rawvalue:\s*1').hasMatch(rawType)) return 'sfu';
    if (RegExp(r'rawvalue:\s*0').hasMatch(rawType)) return 'p2p';
    return rawType;
  }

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
    final rawMember = await SkywayFlutterPlatform.instance.joinRoom(
      roomName: resolvedRoomName,
      roomType: type,
      memberName: memberName,
      memberMetadata: memberMetadata,
    );
    final joinedRoomType = rawMember['roomType']?.toString() ?? type;
    return LocalRoomMember.fromMap(
      roomName: resolvedRoomName,
      roomType: joinedRoomType,
      raw: rawMember,
    );
  }

  Stream<Map<String, dynamic>> _events() =>
      SkywayFlutterPlatform.instance.roomEvents();

  StreamSubscription<Map<String, dynamic>> _addEventListener(
    RoomEventCallback onEvent,
  ) {
    return _events().listen((event) {
      if (_isRoomEvent(event)) {
        final result = onEvent(event);
        if (result is Future<void>) {
          unawaited(result);
        }
      }
    });
  }

  bool get _hasAnyHandler =>
      _onEventHandler != null ||
      _onPublicationListChangedHandler != null ||
      _onStreamPublishedHandler != null ||
      _onStreamUnpublishedHandler != null ||
      _onPublicationEnabledHandler != null ||
      _onPublicationDisabledHandler != null ||
      _onPublicationMetadataUpdatedHandler != null;

  void _syncHandlerSubscription() {
    if (_hasAnyHandler) {
      _handlerSubscription ??= _addEventListener(_dispatchEventToHandlers);
      return;
    }

    final sub = _handlerSubscription;
    if (sub != null) {
      _handlerSubscription = null;
      unawaited(sub.cancel());
    }
  }

  void _dispatchEventToHandlers(Map<String, dynamic> event) {
    final genericResult = _onEventHandler?.call(event);
    if (genericResult is Future<void>) {
      unawaited(genericResult);
    }

    final eventType = (event['event'] ?? event['type'])?.toString() ?? '';
    final payload = _extractPayload(event);

    switch (eventType) {
      case 'roomPublicationListDidChange':
        final result = _onPublicationListChangedHandler?.call(
          _parseCount(payload['publicationCount']),
        );
        if (result is Future<void>) {
          unawaited(result);
        }
        break;
      case 'roomDidPublishStream':
        final result = _onStreamPublishedHandler?.call(
          RoomPublication.fromMap(payload),
        );
        if (result is Future<void>) {
          unawaited(result);
        }
        break;
      case 'roomDidUnpublishStream':
        final result = _onStreamUnpublishedHandler?.call(
          RoomPublication.fromMap(payload),
        );
        if (result is Future<void>) {
          unawaited(result);
        }
        break;
      case 'roomPublicationDidEnable':
        final result = _onPublicationEnabledHandler?.call(
          RoomPublication.fromMap(payload),
        );
        if (result is Future<void>) {
          unawaited(result);
        }
        break;
      case 'roomPublicationDidDisable':
        final result = _onPublicationDisabledHandler?.call(
          RoomPublication.fromMap(payload),
        );
        if (result is Future<void>) {
          unawaited(result);
        }
        break;
      case 'roomPublicationDidUpdateMetadata':
        final result = _onPublicationMetadataUpdatedHandler?.call(
          RoomPublication.fromMap(payload),
        );
        if (result is Future<void>) {
          unawaited(result);
        }
        break;
    }
  }

  Map<String, dynamic> _extractPayload(Map<String, dynamic> event) {
    final data = event['data'];
    if (data is Map) {
      return Map<String, dynamic>.from(data);
    }
    return Map<String, dynamic>.from(event);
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
