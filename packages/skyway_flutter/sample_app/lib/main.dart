import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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

// ---------------------------------------------------------------------------
// HomeScreen
// ---------------------------------------------------------------------------

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _plugin = SkywayFlutter();
  static const _defaultAppId = String.fromEnvironment('SKYWAY_APP_ID');
  static const _defaultSecretKey = String.fromEnvironment('SKYWAY_SECRET_KEY');

  final _appIdController = TextEditingController(text: _defaultAppId);
  final _secretKeyController = TextEditingController(text: _defaultSecretKey);
  final _roomIdController = TextEditingController();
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
      final ok = await _plugin.setupForDev(appId: appId, secretKey: secretKey);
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

      final roomInfo = await _plugin.findOrCreateRoom(name: roomName);
      final roomId = roomInfo['id']?.toString() ?? '';
      final memberInfo = await _plugin.joinRoom(roomName: roomName);
      if (!mounted) return;
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => RoomScreen(
            roomId: roomId,
            roomName: roomName,
            memberInfo: memberInfo,
            plugin: _plugin,
          ),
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
      body: Padding(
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
  const RoomScreen({
    super.key,
    required this.roomId,
    required this.roomName,
    required this.memberInfo,
    required this.plugin,
  });

  final String roomId;
  final String roomName;
  final Map<String, dynamic> memberInfo;
  final SkywayFlutter plugin;

  @override
  State<RoomScreen> createState() => _RoomScreenState();
}

class _RoomScreenState extends State<RoomScreen> {
  Map<String, dynamic>? _myAudioPublication;
  Map<String, dynamic>? _myVideoPublication;
  bool _isPublishingAudio = false;
  bool _isPublishingVideo = false;
  bool _isSyncingPublications = false;
  final Set<String> _myPublicationIds = {};

  // publicationId -> subscriptionInfo
  final Map<String, Map<String, dynamic>> _subscriptions = {};

  late final Stream<Map<String, dynamic>> _events;

  String get _myMemberId => widget.memberInfo['id']?.toString() ?? '';

  @override
  void initState() {
    super.initState();
    _events = widget.plugin.roomEvents().asBroadcastStream();
    _listenEvents();
    _syncPublications();
  }

  void _listenEvents() {
    _events.listen((event) async {
      final eventType = (event['event'] ?? event['type'])?.toString();
      if (eventType == null) return;

      if (eventType == 'roomPublicationListDidChange') {
        await _syncPublications();
        return;
      }

      if (eventType != 'roomDidPublishStream') return;

      final data = event['data'];
      final payload = data is Map
          ? Map<String, dynamic>.from(data)
          : Map<String, dynamic>.from(event);

      // Android: id / publisherId, iOS: publicationId / publisherId
      final publicationId =
          (payload['publicationId'] ?? payload['id'])?.toString() ?? '';
      final publisherId = payload['publisherId']?.toString() ?? '';
      final publicationType = payload['type']?.toString();
      if (publicationId.isEmpty) return;

      // 自分のPublicationは無視する
      if (publisherId == _myMemberId) return;
      if (_myPublicationIds.contains(publicationId)) return;

      // 重複subscribeを防ぐ
      if (_subscriptions.containsKey(publicationId)) return;

      await _subscribe(publicationId, publicationType: publicationType);
      await _syncPublications();
    });
  }

  Future<void> _syncPublications() async {
    if (_isSyncingPublications) return;
    _isSyncingPublications = true;

    try {
      final publications = await widget.plugin.listPublications();

      for (final publication in publications) {
        final publicationId = publication['publicationId']?.toString() ?? '';
        final publisherId = publication['publisherId']?.toString() ?? '';
        final publicationType = publication['type']?.toString();
        if (publicationId.isEmpty) continue;
        if (publisherId == _myMemberId) continue;
        if (_myPublicationIds.contains(publicationId)) continue;
        if (_subscriptions.containsKey(publicationId)) continue;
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
    try {
      final sub = await widget.plugin.subscribePublication(
        publicationId: publicationId,
      );
      if (!mounted) return;
      setState(() {
        _subscriptions[publicationId] = {
          ...sub,
          if (publicationType != null) 'type': publicationType,
        };
      });
    } on PlatformException catch (e) {
      _showToast('Subscribe 失敗: ${e.message ?? e.code}');
    } catch (e) {
      _showToast('Subscribe 失敗: $e');
    }
  }

  Future<void> _publishAudio() async {
    setState(() => _isPublishingAudio = true);
    try {
      final pub = await widget.plugin.publishAudio();
      if (!mounted) return;
      setState(() {
        _myAudioPublication = pub;
        final publicationId = pub['publicationId']?.toString();
        if (publicationId != null && publicationId.isNotEmpty) {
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
      final pub = await widget.plugin.publishVideo();
      if (!mounted) return;
      setState(() {
        _myVideoPublication = pub;
        final publicationId = pub['publicationId']?.toString();
        if (publicationId != null && publicationId.isNotEmpty) {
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
      appBar: AppBar(title: Text('Room: ${widget.roomName}')),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _SectionHeader('自分'),
            _InfoRow('Room Name', widget.roomName),
            _InfoRow(
              'Room ID',
              widget.roomId,
              trailing: IconButton(
                tooltip: 'Copy Room ID',
                icon: const Icon(Icons.copy, size: 18),
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: widget.roomId));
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
              child: _buildRemoteVideoView(),
            ),
            const SizedBox(height: 24),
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
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}
