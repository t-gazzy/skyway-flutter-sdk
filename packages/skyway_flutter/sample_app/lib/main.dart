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
  static const _appId = String.fromEnvironment('SKYWAY_APP_ID');
  static const _secretKey = String.fromEnvironment('SKYWAY_SECRET_KEY');

  final _roomIdController = TextEditingController();
  bool _isSetupDone = false;
  bool _isJoining = false;
  String _setupStatus = '初期化中...';

  @override
  void initState() {
    super.initState();
    _setupForDev();
  }

  @override
  void dispose() {
    _roomIdController.dispose();
    super.dispose();
  }

  Future<void> _setupForDev() async {
    try {
      if (_appId.isEmpty || _secretKey.isEmpty) {
        _applySetupResult('SKYWAY_APP_ID / SKYWAY_SECRET_KEY が未設定', false);
        return;
      }
      final ok = await _plugin.setupForDev(
        appId: _appId,
        secretKey: _secretKey,
      );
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
    final roomId = _roomIdController.text.trim();
    if (roomId.isEmpty) {
      _showToast('Room ID を入力してください');
      return;
    }

    setState(() => _isJoining = true);
    try {
      await _plugin.findOrCreateRoom(name: roomId);
      final memberInfo = await _plugin.joinRoom(roomName: roomId);
      if (!mounted) return;
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => RoomScreen(
            roomId: roomId,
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
    final canJoin = _isSetupDone && !_isJoining;
    return Scaffold(
      appBar: AppBar(title: const Text('SkyWay Sample App')),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Room ID を入力',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 8),
            Text(
              '起動直後のホーム画面です。Room ID を入力して Join します。',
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
              controller: _roomIdController,
              enabled: canJoin,
              decoration: const InputDecoration(
                labelText: 'Room ID',
                hintText: 'Enter room ID',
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
    required this.memberInfo,
    required this.plugin,
  });

  final String roomId;
  final Map<String, dynamic> memberInfo;
  final SkywayFlutter plugin;

  @override
  State<RoomScreen> createState() => _RoomScreenState();
}

class _RoomScreenState extends State<RoomScreen> {
  Map<String, dynamic>? _myPublication;
  bool _isPublishing = false;

  // publicationId -> subscriptionInfo
  final Map<String, Map<String, dynamic>> _subscriptions = {};

  late final Stream<Map<String, dynamic>> _events;

  String get _myMemberId => widget.memberInfo['id']?.toString() ?? '';

  @override
  void initState() {
    super.initState();
    _events = widget.plugin.roomEvents().asBroadcastStream();
    _listenEvents();
  }

  void _listenEvents() {
    _events.listen((event) async {
      final type = event['type']?.toString();
      if (type != 'roomDidPublishStream') return;

      final publicationId = event['publicationId']?.toString() ?? '';
      final publisherId = event['publisherId']?.toString() ?? '';

      // 自分のPublicationは無視する
      if (publisherId == _myMemberId) return;
      if (_myPublication != null &&
          publicationId == _myPublication!['publicationId']?.toString())
        return;

      // 重複subscribeを防ぐ
      if (_subscriptions.containsKey(publicationId)) return;

      await _subscribe(publicationId);
    });
  }

  Future<void> _subscribe(String publicationId) async {
    try {
      final sub = await widget.plugin.subscribePublication(
        publicationId: publicationId,
      );
      if (!mounted) return;
      setState(() => _subscriptions[publicationId] = sub);
    } on PlatformException catch (e) {
      _showToast('Subscribe 失敗: ${e.message ?? e.code}');
    } catch (e) {
      _showToast('Subscribe 失敗: $e');
    }
  }

  Future<void> _publishAudio() async {
    setState(() => _isPublishing = true);
    try {
      final pub = await widget.plugin.publishAudio();
      if (!mounted) return;
      setState(() => _myPublication = pub);
    } on PlatformException catch (e) {
      _showToast('Publish 失敗: ${e.message ?? e.code}');
    } catch (e) {
      _showToast('Publish 失敗: $e');
    } finally {
      if (mounted) setState(() => _isPublishing = false);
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
    return Scaffold(
      appBar: AppBar(title: Text('Room: ${widget.roomId}')),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _SectionHeader('自分'),
            _InfoRow('Member ID', _myMemberId),
            _InfoRow(
              'Audio',
              _myPublication != null
                  ? 'Publishing (${_myPublication!['publicationId'] ?? '-'})'
                  : '未配信',
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: (_myPublication == null && !_isPublishing)
                  ? _publishAudio
                  : null,
              icon: _isPublishing
                  ? const SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.mic),
              label: Text(_myPublication != null ? 'Audio 配信中' : 'Audio'),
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
                  'sub',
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
  const _InfoRow(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Text('$label: ', style: const TextStyle(fontWeight: FontWeight.bold)),
          Expanded(child: Text(value, overflow: TextOverflow.ellipsis)),
        ],
      ),
    );
  }
}
