import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:skyway_flutter/skyway_flutter.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SkyWay Sample App',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
        useMaterial3: true,
      ),
      home: const HomeScreen(),
    );
  }
}

enum RoomMode { p2p, sfu }

// ---------------------------------------------------------------------------
// HomeScreen
// ---------------------------------------------------------------------------

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const _defaultAppId = String.fromEnvironment('SKYWAY_APP_ID');
  static const _defaultSecretKey = String.fromEnvironment('SKYWAY_SECRET_KEY');

  final _appIdController = TextEditingController(text: _defaultAppId);
  final _secretKeyController = TextEditingController(text: _defaultSecretKey);
  final _roomIdController = TextEditingController();
  RoomMode _roomMode = RoomMode.p2p;
  bool _isSetupDone = false;
  bool _isJoining = false;
  String _setupStatus = 'App ID / Secret Key を入力してください';

  @override
  void initState() {
    super.initState();
  }

  @override
  void dispose() {
    _appIdController.dispose();
    _secretKeyController.dispose();
    _roomIdController.dispose();
    super.dispose();
  }

  Future<void> _setupForDev() async {
    final appId = _appIdController.text.trim();
    final secretKey = _secretKeyController.text.trim();

    try {
      if (appId.isEmpty || secretKey.isEmpty) {
        _applySetupResult('App ID / Secret Key を入力してください', false);
        return;
      }
      final ok = await Context.setupForDev(appId: appId, secretKey: secretKey);
      _applySetupResult(ok ? 'SkyWay 初期化完了' : 'SkyWay 初期化失敗', ok);
    } on PlatformException catch (e) {
      _applySetupResult('初期化エラー: ${e.message}', false);
    } catch (e) {
      _applySetupResult('初期化エラー: $e', false);
    }
  }

  void _applySetupResult(String msg, bool success) {
    if (!mounted) return;
    setState(() {
      _setupStatus = msg;
      _isSetupDone = success;
    });
  }

  Future<void> _joinRoom() async {
    final roomName = _roomIdController.text.trim();
    if (roomName.isEmpty) {
      _showToast('Room Name を入力してください');
      return;
    }

    setState(() => _isJoining = true);
    try {
      if (!_isSetupDone) {
        await _setupForDev();
      }
      if (!_isSetupDone) {
        _showToast('setupForDev に失敗しました');
        return;
      }

      final Room room = switch (_roomMode) {
        RoomMode.p2p => await P2PRoom.findOrCreate(name: roomName),
        RoomMode.sfu => await SFURoom.findOrCreate(name: roomName),
      };
      final localMember = await room.join();
      if (!mounted) return;
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => RoomScreen(room: room, localMember: localMember),
        ),
      );
    } on PlatformException catch (e) {
      _showToast('エラー: ${e.message ?? e.code}');
    } catch (e) {
      _showToast('エラー: $e');
    } finally {
      if (mounted) setState(() => _isJoining = false);
    }
  }

  void _showToast(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), duration: const Duration(seconds: 3)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final canJoin = !_isJoining;
    return Scaffold(
      appBar: AppBar(title: const Text('SkyWay Sample App')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'App ID / Secret Key / Room Name を入力',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 8),
            Text(
              '入力した App ID / Secret Key で setupForDev を実行し、Room Name で Join します。',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 24),
            Chip(
              label: Text(_setupStatus),
              backgroundColor: _isSetupDone
                  ? Colors.green[100]
                  : Colors.orange[100],
            ),
            const SizedBox(height: 24),
            TextField(
              controller: _appIdController,
              enabled: canJoin,
              decoration: const InputDecoration(
                labelText: 'App ID',
                hintText: 'Enter App ID',
                border: OutlineInputBorder(),
              ),
              textInputAction: TextInputAction.next,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _secretKeyController,
              enabled: canJoin,
              decoration: const InputDecoration(
                labelText: 'Secret Key',
                hintText: 'Enter Secret Key',
                border: OutlineInputBorder(),
              ),
              obscureText: true,
              textInputAction: TextInputAction.next,
            ),
            const SizedBox(height: 12),
            SegmentedButton<RoomMode>(
              segments: const [
                ButtonSegment<RoomMode>(
                  value: RoomMode.p2p,
                  label: Text('P2P'),
                ),
                ButtonSegment<RoomMode>(
                  value: RoomMode.sfu,
                  label: Text('SFU'),
                ),
              ],
              selected: <RoomMode>{_roomMode},
              showSelectedIcon: false,
              onSelectionChanged: canJoin
                  ? (selection) {
                      setState(() {
                        _roomMode = selection.first;
                      });
                    }
                  : null,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _roomIdController,
              enabled: canJoin,
              decoration: const InputDecoration(
                labelText: 'Room Name',
                hintText: 'Enter room name',
                border: OutlineInputBorder(),
              ),
              onSubmitted: (_) => _joinRoom(),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: canJoin ? _joinRoom : null,
              child: _isJoining
                  ? const SizedBox.square(
                      dimension: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Text('Join'),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// RoomScreen
// ---------------------------------------------------------------------------

class RoomScreen extends StatefulWidget {
  const RoomScreen({super.key, required this.room, required this.localMember});

  final Room room;
  final LocalRoomMember localMember;

  @override
  State<RoomScreen> createState() => _RoomScreenState();
}

class _RoomScreenState extends State<RoomScreen> {
  Map<String, dynamic>? _myAudioPublication;
  Map<String, dynamic>? _myVideoPublication;
  Map<String, dynamic>? _myDataPublication;
  LocalDataStream? _localDataStream;
  bool _isPublishingAudio = false;
  bool _isPublishingVideo = false;
  bool _isPublishingData = false;
  bool _isSendingData = false;
  bool _isSyncingPublications = false;
  final Set<String> _myPublicationIds = {};
  final Set<String> _subscribingPublicationIds = {};
  final TextEditingController _dataMessageController = TextEditingController();
  final List<String> _receivedDataMessages = [];

  // publicationId -> subscriptionInfo
  final Map<String, Map<String, dynamic>> _subscriptions = {};
  final Map<String, RemoteDataStream> _remoteDataStreams = {};

  late final Widget _remoteVideoView;

  String get _myMemberId => widget.localMember.id;

  bool get _isSfuRoom => widget.localMember.isSfu;

  Future<bool> _ensureAndroidMediaPermissions() async {
    if (defaultTargetPlatform != TargetPlatform.android) {
      return true;
    }

    final statuses = await [Permission.microphone, Permission.camera].request();

    final micGranted = statuses[Permission.microphone]?.isGranted ?? false;
    final cameraGranted = statuses[Permission.camera]?.isGranted ?? false;
    return micGranted && cameraGranted;
  }

  @override
  void initState() {
    super.initState();
    _remoteVideoView = _buildRemoteVideoView();
    widget.room.onStreamPublishedHandler = _onStreamPublished;
    widget.room.onPublicationListChangedHandler = _onPublicationListChanged;
    _syncPublications();
  }

  @override
  void dispose() {
    _dataMessageController.dispose();
    for (final stream in _remoteDataStreams.values) {
      stream.onDataHandler = null;
    }
    _remoteDataStreams.clear();
    widget.room.onStreamPublishedHandler = null;
    widget.room.onPublicationListChangedHandler = null;
    super.dispose();
  }

  Future<void> _onStreamPublished(RoomPublication publication) async {
    final publicationId = publication.publicationId;
    final publisherId = publication.publisherId;
    final publicationType = publication.type;
    if (publicationId.isEmpty) return;

    // 自分のPublicationは無視する
    if (publisherId == _myMemberId) return;
    if (_myPublicationIds.contains(publicationId)) return;

    // 重複subscribeを防ぐ
    if (_subscriptions.containsKey(publicationId)) return;
    if (_subscribingPublicationIds.contains(publicationId)) return;

    await _subscribe(publicationId, publicationType: publicationType);
  }

  Future<void> _onPublicationListChanged(int _) async {
    await _syncPublications();
  }

  Future<void> _syncPublications() async {
    if (_isSyncingPublications) return;
    _isSyncingPublications = true;

    try {
      final publications = await widget.room.listPublications();

      for (final publication in publications) {
        final publicationId = publication.publicationId;
        final publisherId = publication.publisherId;
        final publicationType = publication.type;
        if (publicationId.isEmpty) continue;
        if (publisherId == _myMemberId) continue;
        if (_myPublicationIds.contains(publicationId)) continue;
        if (_subscriptions.containsKey(publicationId)) continue;
        if (_subscribingPublicationIds.contains(publicationId)) continue;
        await _subscribe(publicationId, publicationType: publicationType);
      }
    } catch (_) {
    } finally {
      _isSyncingPublications = false;
    }
  }

  Future<void> _subscribe(
    String publicationId, {
    String? publicationType,
  }) async {
    if (_subscribingPublicationIds.contains(publicationId)) {
      return;
    }
    _subscribingPublicationIds.add(publicationId);

    try {
      final sub = await widget.localMember.subscribe(
        publicationId: publicationId,
      );
      if (!mounted) return;
      setState(() {
        final subscriptionData = sub.toMap();
        if (publicationType != null) {
          subscriptionData['type'] = publicationType;
        }
        _subscriptions[publicationId] = {...subscriptionData};
      });

      final stream = sub.stream;
      if (stream is RemoteVideoStream) {
        await stream.attach(_remoteVideoView);
      }
      if (stream is RemoteDataStream) {
        _remoteDataStreams[sub.id]?.onDataHandler = null;
        _remoteDataStreams[sub.id] = stream;
        stream.onDataHandler = (data) {
          if (!mounted) return;
          setState(() {
            _receivedDataMessages.add(data);
          });
        };
      }
    } on PlatformException catch (e) {
      _showToast('Subscribe 失敗: ${e.message ?? e.code}');
    } catch (e) {
      _showToast('Subscribe 失敗: $e');
    } finally {
      _subscribingPublicationIds.remove(publicationId);
    }
  }

  Future<void> _publishData() async {
    if (_isSfuRoom) {
      _showToast('SFU Room では Data publish は利用できません');
      return;
    }
    setState(() => _isPublishingData = true);
    try {
      final dataStream = _localDataStream ?? LocalDataStream();
      final publication = await widget.localMember.publish(stream: dataStream);

      if (!mounted) return;
      setState(() {
        _localDataStream = dataStream;
        _myDataPublication = publication.toMap();
        final publicationId = publication.publicationId;
        if (publicationId.isNotEmpty) {
          _myPublicationIds.add(publicationId);
        }
      });
    } on PlatformException catch (e) {
      _showToast('Data publish失敗: ${e.message ?? e.code}');
    } catch (e) {
      _showToast('Data publish失敗: $e');
    } finally {
      if (mounted) {
        setState(() => _isPublishingData = false);
      }
    }
  }

  Future<void> _sendDataMessage() async {
    final message = _dataMessageController.text.trim();
    if (message.isEmpty || _isSendingData) {
      return;
    }

    if (_myDataPublication == null || _localDataStream == null) {
      _showToast('先にDataをPublishしてください');
      return;
    }

    setState(() => _isSendingData = true);
    try {
      final stream = _localDataStream;
      if (stream == null) {
        throw StateError('Data stream is not initialized');
      }
      final ok = await stream.write(message);
      if (!ok) {
        throw StateError('Failed to send data');
      }
      if (!mounted) return;
      setState(() {
        _dataMessageController.clear();
      });
    } on PlatformException catch (e) {
      _showToast('Data送信失敗: ${e.message ?? e.code}');
    } catch (e) {
      _showToast('Data送信失敗: $e');
    } finally {
      if (mounted) {
        setState(() => _isSendingData = false);
      }
    }
  }

  Future<void> _publishAudio() async {
    setState(() => _isPublishingAudio = true);
    try {
      final granted = await _ensureAndroidMediaPermissions();
      if (!granted) {
        _showToast('マイク/カメラ権限を許可してください');
        return;
      }
      const source = MicrophoneSource();
      final stream = source.createStream();
      final pub = await widget.localMember.publish(stream: stream);
      if (!mounted) return;
      setState(() {
        _myAudioPublication = pub.toMap();
        final publicationId = pub.publicationId;
        if (publicationId.isNotEmpty) {
          _myPublicationIds.add(publicationId);
        }
      });
    } on PlatformException catch (e) {
      _showToast('Publish 失敗: ${e.message ?? e.code}');
    } catch (e) {
      _showToast('Publish 失敗: $e');
    } finally {
      if (mounted) setState(() => _isPublishingAudio = false);
    }
  }

  Future<void> _publishVideo() async {
    setState(() => _isPublishingVideo = true);
    try {
      final granted = await _ensureAndroidMediaPermissions();
      if (!granted) {
        _showToast('マイク/カメラ権限を許可してください');
        return;
      }
      const source = CameraSource();
      final stream = source.createStream();
      final pub = await widget.localMember.publish(stream: stream);
      if (!mounted) return;
      setState(() {
        _myVideoPublication = pub.toMap();
        final publicationId = pub.publicationId;
        if (publicationId.isNotEmpty) {
          _myPublicationIds.add(publicationId);
        }
      });
    } on PlatformException catch (e) {
      _showToast('Publish 失敗: ${e.message ?? e.code}');
    } catch (e) {
      _showToast('Publish 失敗: $e');
    } finally {
      if (mounted) setState(() => _isPublishingVideo = false);
    }
  }

  void _showToast(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), duration: const Duration(seconds: 3)),
    );
  }

  Widget _buildRemoteVideoView() {
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return const AndroidView(viewType: 'skyway_flutter/remote_video_view');
      case TargetPlatform.iOS:
        return const UiKitView(viewType: 'skyway_flutter/remote_video_view');
      default:
        return const Center(
          child: Text(
            'Remote video renderer is supported on iOS/Android only.',
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Room: ${widget.room.name}')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _SectionHeader('自分'),
            _InfoRow('Room Name', widget.room.name),
            _InfoRow(
              'Room ID',
              widget.room.id,
              trailing: IconButton(
                tooltip: 'Copy Room ID',
                icon: const Icon(Icons.copy, size: 18),
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: widget.room.id));
                  _showToast('Room ID をコピーしました');
                },
              ),
            ),
            _InfoRow('Member ID', _myMemberId),
            _InfoRow(
              'Audio',
              _myAudioPublication != null
                  ? 'Publishing (${_myAudioPublication!['publicationId'] ?? '-'})'
                  : '未配信',
            ),
            _InfoRow(
              'Video',
              _myVideoPublication != null
                  ? 'Publishing (${_myVideoPublication!['publicationId'] ?? '-'})'
                  : '未配信',
            ),
            _InfoRow(
              'Data',
              _myDataPublication != null
                  ? 'Publishing (${_myDataPublication!['publicationId'] ?? '-'})'
                  : '未配信',
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed:
                        (_myAudioPublication == null && !_isPublishingAudio)
                        ? _publishAudio
                        : null,
                    icon: _isPublishingAudio
                        ? const SizedBox.square(
                            dimension: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.mic),
                    label: Text(
                      _myAudioPublication != null ? 'Audio 配信中' : 'Audio',
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton.icon(
                    onPressed:
                        (_myVideoPublication == null && !_isPublishingVideo)
                        ? _publishVideo
                        : null,
                    icon: _isPublishingVideo
                        ? const SizedBox.square(
                            dimension: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.videocam),
                    label: Text(
                      _myVideoPublication != null ? 'Video 配信中' : 'Video',
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton.icon(
                    onPressed:
                        (!_isSfuRoom &&
                            _myDataPublication == null &&
                            !_isPublishingData)
                        ? _publishData
                        : null,
                    icon: _isPublishingData
                        ? const SizedBox.square(
                            dimension: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.chat),
                    label: Text(
                      _isSfuRoom
                          ? 'Data (SFU不可)'
                          : (_myDataPublication != null ? 'Data 配信中' : 'Data'),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _dataMessageController,
                    enabled: _myDataPublication != null,
                    decoration: const InputDecoration(
                      labelText: 'Data Message',
                      border: OutlineInputBorder(),
                    ),
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => _sendDataMessage(),
                  ),
                ),
                const SizedBox(width: 12),
                FilledButton(
                  onPressed: (_myDataPublication != null && !_isSendingData)
                      ? _sendDataMessage
                      : null,
                  child: _isSendingData
                      ? const SizedBox.square(
                          dimension: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Send'),
                ),
              ],
            ),
            const SizedBox(height: 20),
            _SectionHeader('Remote Video'),
            Container(
              height: 220,
              decoration: BoxDecoration(
                color: Colors.black,
                borderRadius: BorderRadius.circular(12),
              ),
              clipBehavior: Clip.antiAlias,
              child: _remoteVideoView,
            ),
            const SizedBox(height: 24),
            _SectionHeader('受信メッセージ (${_receivedDataMessages.length})'),
            if (_receivedDataMessages.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: Text('対向からのデータメッセージを待機中...'),
              )
            else
              ..._receivedDataMessages.reversed
                  .take(8)
                  .map((message) => _InfoRow('message', message)),
            const SizedBox(height: 12),
            _SectionHeader('受信中の Publication (${_subscriptions.length})'),
            if (_subscriptions.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: Text('他メンバーの Publication を待機中...'),
              )
            else
              ..._subscriptions.entries.map(
                (e) => _InfoRow(
                  e.value['type']?.toString() ?? 'sub',
                  '${e.key.substring(0, 8)}... (${e.value['state'] ?? '-'})',
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader(this.title);
  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Text(
        title,
        style: Theme.of(context).textTheme.titleSmall?.copyWith(
          color: Theme.of(context).colorScheme.primary,
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow(this.label, this.value, {this.trailing});

  final String label;
  final String value;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Text('$label: ', style: const TextStyle(fontWeight: FontWeight.bold)),
          Expanded(child: Text(value, overflow: TextOverflow.ellipsis)),
          ...?(trailing != null ? [trailing!] : null),
        ],
      ),
    );
  }
}
