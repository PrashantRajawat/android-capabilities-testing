import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

void main() {
  runApp(const ScrollTaxApp());
}

class ScrollTaxApp extends StatelessWidget {
  const ScrollTaxApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ScrollTax',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF0F8B8D),
          brightness: Brightness.light,
        ),
        useMaterial3: true,
      ),
      home: const CapabilityBench(),
    );
  }
}

class CapabilityBench extends StatefulWidget {
  const CapabilityBench({super.key});

  @override
  State<CapabilityBench> createState() => _CapabilityBenchState();
}

class _CapabilityBenchState extends State<CapabilityBench> {
  static const _methods = MethodChannel('scrolltax/accessibility');
  static const _events = EventChannel('scrolltax/foreground_events');

  final Map<String, TargetAppSession> _sessions = {
    'com.zhiliaoapp.musically': TargetAppSession('TikTok'),
    'com.ss.android.ugc.trill': TargetAppSession('TikTok'),
    'com.instagram.android': TargetAppSession('Instagram'),
    'com.twitter.android': TargetAppSession('X'),
  };

  StreamSubscription<dynamic>? _eventSubscription;
  Timer? _timer;
  String _status = 'Waiting for Android events';
  String? _foregroundPackage;
  DateTime? _foregroundStartedAt;
  bool _overlayAllowed = false;
  bool _autoBlock = true;

  @override
  void initState() {
    super.initState();
    _refreshOverlayPermission();
    _eventSubscription = _events.receiveBroadcastStream().listen(
      _handleForegroundEvent,
      onError: (Object error) {
        setState(() => _status = 'Event stream error: $error');
      },
    );
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted && _foregroundPackage != null) {
        setState(() {});
      }
    });
  }

  @override
  void dispose() {
    _eventSubscription?.cancel();
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _invoke(String method) async {
    try {
      await _methods.invokeMethod<void>(method);
      if (method == 'openOverlaySettings') {
        await Future<void>.delayed(const Duration(milliseconds: 400));
        await _refreshOverlayPermission();
      }
    } on PlatformException catch (error) {
      setState(() => _status = '${error.code}: ${error.message}');
    }
  }

  Future<void> _refreshOverlayPermission() async {
    try {
      final allowed = await _methods.invokeMethod<bool>('canDrawOverlays');
      setState(() => _overlayAllowed = allowed ?? false);
    } on PlatformException catch (_) {
      setState(() => _overlayAllowed = false);
    }
  }

  void _handleForegroundEvent(dynamic event) {
    final data = Map<String, dynamic>.from(event as Map);
    final packageName = data['packageName'] as String? ?? 'unknown';
    final label = data['label'] as String? ?? packageName;
    final isTarget = data['isTarget'] as bool? ?? false;
    final now = DateTime.now();

    _closePreviousSession(now);

    setState(() {
      _foregroundPackage = packageName;
      _foregroundStartedAt = now;
      _status = isTarget
          ? '$label detected in foreground'
          : 'Foreground app: $packageName';
    });
  }

  void _closePreviousSession(DateTime now) {
    final packageName = _foregroundPackage;
    final startedAt = _foregroundStartedAt;
    if (packageName == null || startedAt == null) {
      return;
    }

    final session = _sessions[packageName];
    if (session == null) {
      return;
    }

    session.total += now.difference(startedAt);
    session.lastSeen = startedAt;
  }

  String _durationLabel(Duration duration) {
    final seconds = duration.inSeconds;
    final minutes = seconds ~/ 60;
    final remainder = seconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${remainder.toString().padLeft(2, '0')}';
  }

  Duration _visibleDuration(String packageName, TargetAppSession session) {
    var total = session.total;
    if (_foregroundPackage == packageName && _foregroundStartedAt != null) {
      total += DateTime.now().difference(_foregroundStartedAt!);
    }
    return total;
  }

  @override
  Widget build(BuildContext context) {
    final groupedSessions = <String, Duration>{};
    for (final entry in _sessions.entries) {
      groupedSessions.update(
        entry.value.name,
        (value) => value + _visibleDuration(entry.key, entry.value),
        ifAbsent: () => _visibleDuration(entry.key, entry.value),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('ScrollTax Capability Bench'),
        actions: [
          IconButton(
            tooltip: 'Refresh overlay permission',
            onPressed: _refreshOverlayPermission,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(_status, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 16),
          SwitchListTile(
            value: _autoBlock,
            onChanged: (value) async {
              setState(() => _autoBlock = value);
              await _methods.invokeMethod<void>('setAutoBlock', value);
            },
            title: const Text('Auto-block target apps'),
            subtitle: const Text(
              'Native overlay appears when a target app opens.',
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              FilledButton.icon(
                onPressed: () => _invoke('openAccessibilitySettings'),
                icon: const Icon(Icons.accessibility_new),
                label: const Text('Accessibility'),
              ),
              FilledButton.icon(
                onPressed: () => _invoke('openOverlaySettings'),
                icon: const Icon(Icons.layers),
                label: const Text('Overlay Permission'),
              ),
              OutlinedButton.icon(
                onPressed: () => _invoke('showBlockingOverlay'),
                icon: const Icon(Icons.block),
                label: const Text('Test Blocker'),
              ),
              OutlinedButton.icon(
                onPressed: () => _invoke('hideBlockingOverlay'),
                icon: const Icon(Icons.close),
                label: const Text('Hide Blocker'),
              ),
            ],
          ),
          const SizedBox(height: 24),
          _StatusTile(
            title: 'System Alert Window',
            value: _overlayAllowed ? 'Allowed' : 'Not allowed',
            ok: _overlayAllowed,
          ),
          _StatusTile(
            title: 'Foreground package',
            value: _foregroundPackage ?? 'None yet',
            ok: _foregroundPackage != null,
          ),
          const SizedBox(height: 24),
          Text(
            'Target App Time',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          for (final entry in groupedSessions.entries)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(entry.key),
              trailing: Text(
                _durationLabel(entry.value),
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
          const Divider(height: 32),
          const Text(
            'Android package targets: TikTok, Instagram, and X. This prototype measures only while the Flutter process is alive; native persistence should be added after the OS-capability test passes.',
          ),
        ],
      ),
    );
  }
}

class TargetAppSession {
  TargetAppSession(this.name);

  final String name;
  Duration total = Duration.zero;
  DateTime? lastSeen;
}

class _StatusTile extends StatelessWidget {
  const _StatusTile({
    required this.title,
    required this.value,
    required this.ok,
  });

  final String title;
  final String value;
  final bool ok;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(
        ok ? Icons.check_circle : Icons.info,
        color: ok ? Colors.green.shade700 : Colors.orange.shade700,
      ),
      title: Text(title),
      subtitle: Text(value),
    );
  }
}
