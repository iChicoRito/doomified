import 'dart:io';

import 'package:doomscroll_bindings/bindings.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_rust_bridge/flutter_rust_bridge_for_generated.dart';
import 'package:lucide_icons/lucide_icons.dart';

Future<bool>? _rustInitFuture;
bool _rustReady = false;

Future<bool> ensureRustCoreInitialized() {
  if (_rustReady) {
    return Future<bool>.value(true);
  }
  return _rustInitFuture ??= _initRustCoreImpl();
}

Future<bool> _initRustCoreImpl() async {
  if (Platform.environment['FLUTTER_TEST'] == 'true') {
    return false;
  }
  try {
    await RustLib.init();
    _rustReady = true;
    return true;
  } catch (_) {
    if (Platform.isWindows) {
      const debugDll = 'rust/target/debug/doomscroll_core.dll';
      if (File(debugDll).existsSync()) {
        try {
          await RustLib.init(
            externalLibrary: ExternalLibrary.open(debugDll),
          );
          _rustReady = true;
          return true;
        } catch (_) {
          // Fall through to unavailable state.
        }
      }
    }
    return false;
  }
}

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ProviderScope(child: DoomscrollPoCApp()));
}

class DoomscrollPoCApp extends StatelessWidget {
  const DoomscrollPoCApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Doomscroll Tracker',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        fontFamily: 'Nunito',
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF58CC02),
          surface: Colors.white,
        ),
        scaffoldBackgroundColor: const Color(0xFFF7F7F7),
      ),
      home: const PoCHomeScreen(),
    );
  }
}

class _PermissionStatus {
  const _PermissionStatus({
    required this.usageAccessGranted,
    required this.accessibilityEnabled,
    required this.accessibilityConnected,
    required this.restrictedSettingsHint,
  });

  const _PermissionStatus.empty()
      : usageAccessGranted = false,
        accessibilityEnabled = false,
        accessibilityConnected = false,
        restrictedSettingsHint = false;

  final bool usageAccessGranted;
  final bool accessibilityEnabled;
  final bool accessibilityConnected;
  final bool restrictedSettingsHint;
}

class PoCHomeScreen extends StatefulWidget {
  const PoCHomeScreen({super.key});

  @override
  State<PoCHomeScreen> createState() => _PoCHomeScreenState();
}

class _PoCHomeScreenState extends State<PoCHomeScreen>
    with WidgetsBindingObserver {
  static const _channel = MethodChannel('com.doomscroll.tracker/native');
  _PermissionStatus _status = const _PermissionStatus.empty();
  TrackingStatusDto? _rustStatus;
  String? _rustCoreLabel;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refreshStatus();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _refreshStatus();
    }
  }

  Future<void> _refreshStatus() async {
    _PermissionStatus nextStatus = _status;
    try {
      final raw = await _channel.invokeMapMethod<String, dynamic>(
        'getPermissionStatus',
      );
      if (raw != null) {
        nextStatus = _PermissionStatus(
          usageAccessGranted: raw['usageAccessGranted'] == true,
          accessibilityEnabled: raw['accessibilityEnabled'] == true,
          accessibilityConnected: raw['accessibilityConnected'] == true,
          restrictedSettingsHint: raw['restrictedSettingsHint'] == true,
        );
      }
    } on MissingPluginException {
      // Expected in widget tests without an Android host.
    } on PlatformException {
      // Fall back to existing state on transient platform errors.
    }

    TrackingStatusDto? rustStatus = _rustStatus;
    String? rustCoreLabel = _rustCoreLabel;
    if (await ensureRustCoreInitialized()) {
      try {
        rustCoreLabel = coreScaffoldStatus();
        rustStatus = await getTrackingStatus();
      } catch (_) {
        // Keep previous snapshot if FFI call fails transiently.
      }
    }

    if (!mounted) return;
    setState(() {
      _status = nextStatus;
      _rustStatus = rustStatus;
      _rustCoreLabel = rustCoreLabel;
      _loading = false;
    });
  }

  Future<void> _invokeAction(String method) async {
    try {
      await _channel.invokeMethod<void>(method);
    } on MissingPluginException {
      // No-op in headless widget tests.
    } on PlatformException {
      // No-op if settings intent could not resolve.
    }
  }

  @override
  Widget build(BuildContext context) {
    final green = const Color(0xFF58CC02);
    final amber = const Color(0xFFFF9600);
    final accessibilityOk =
        _status.accessibilityEnabled && _status.accessibilityConnected;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Doomscroll Tracker',
          style: TextStyle(fontWeight: FontWeight.w900),
        ),
        actions: [
          IconButton(
            onPressed: _refreshStatus,
            tooltip: 'Refresh permission status',
            icon: const Icon(LucideIcons.refreshCw),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFE5E5E5), width: 2),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Phase 1 PoC — Local-Only Signal Logger',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                  ),
                  SizedBox(height: 6),
                  Text(
                    'Captures sanitized window, view-ID, and scroll metadata '
                    'for TikTok, Instagram, and Facebook in Logcat tag '
                    'DoomscrollSignal without storing text or media.',
                    style: TextStyle(fontSize: 14, color: Color(0xFF4B4B4B)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            _StatusCard(
              title: 'Usage Access',
              subtitle: _status.usageAccessGranted
                  ? 'Granted'
                  : 'Required to reconcile foreground app',
              ok: _status.usageAccessGranted,
              okColor: green,
              warnColor: amber,
            ),
            const SizedBox(height: 10),
            _StatusCard(
              title: 'Accessibility Service',
              subtitle: accessibilityOk
                  ? 'Enabled & connected'
                  : (_status.accessibilityEnabled
                      ? 'Enabled, awaiting OS connection'
                      : 'Disabled (enable under Downloaded apps)'),
              ok: accessibilityOk,
              okColor: green,
              warnColor: amber,
            ),
            if (_status.restrictedSettingsHint) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF3E0),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: amber, width: 1.5),
                ),
                child: const Text(
                  'Sideloaded APK hint (Android 13+ / HyperOS): if Accessibility '
                  'is greyed out, open App Info -> 3-dot menu (or scroll down) '
                  'and tap "Allow restricted settings" first.',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                ),
              ),
            ],
            const SizedBox(height: 16),
            FilledButton(
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
                backgroundColor: green,
              ),
              onPressed: _loading
                  ? null
                  : () => _invokeAction('openUsageAccessSettings'),
              child: const Text('Open Usage Access Settings'),
            ),
            const SizedBox(height: 10),
            FilledButton(
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
                backgroundColor: const Color(0xFF1CB0F6),
              ),
              onPressed: _loading
                  ? null
                  : () => _invokeAction('openAccessibilitySettings'),
              child: const Text('Open Accessibility Settings'),
            ),
            const SizedBox(height: 10),
            OutlinedButton(
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
              ),
              onPressed:
                  _loading ? null : () => _invokeAction('openAppInfoSettings'),
              child: const Text('Open App Info (Restricted Settings)'),
            ),
            const SizedBox(height: 16),
            _StatusCard(
              title: 'Rust Tracking Core',
              subtitle: _buildRustSubtitle(),
              ok: _rustStatus != null,
              okColor: green,
              warnColor: amber,
            ),
          ],
        ),
      ),
    );
  }

  String _buildRustSubtitle() {
    final s = _rustStatus;
    if (s == null) {
      return 'Awaiting native core initialization';
    }
    final active = s.activeSession;
    final activeLabel = active == null
        ? 'Idle'
        : '${active.appName} (${active.classification}, '
            '${(active.activeMs.toInt() / 1000).toStringAsFixed(1)}s, '
            '${active.estimatedTransitions ?? "?"} swipes)';
    return '${_rustCoreLabel ?? "ready"} · events: ${s.eventsIngested} · '
        'completed: ${s.completedSessionCount} · transitions: ${s.totalEstimatedTransitions} · '
        'active: $activeLabel';
  }
}

class _StatusCard extends StatelessWidget {
  const _StatusCard({
    required this.title,
    required this.subtitle,
    required this.ok,
    required this.okColor,
    required this.warnColor,
  });

  final String title;
  final String subtitle;
  final bool ok;
  final Color okColor;
  final Color warnColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE5E5E5), width: 2),
      ),
      child: Row(
        children: [
          Icon(
            ok ? LucideIcons.checkCircle2 : LucideIcons.alertCircle,
            color: ok ? okColor : warnColor,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 13,
                    color: Color(0xFF777777),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
