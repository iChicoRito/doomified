import 'package:flutter/services.dart';

class PermissionStatus {
  const PermissionStatus({
    required this.usageAccessGranted,
    required this.accessibilityEnabled,
    required this.accessibilityConnected,
    required this.restrictedSettingsHint,
  });

  const PermissionStatus.empty()
      : usageAccessGranted = false,
        accessibilityEnabled = false,
        accessibilityConnected = false,
        restrictedSettingsHint = false;

  final bool usageAccessGranted;
  final bool accessibilityEnabled;
  final bool accessibilityConnected;
  final bool restrictedSettingsHint;

  bool get isReady =>
      usageAccessGranted && accessibilityEnabled && accessibilityConnected;
}

class InstalledAppInfo {
  const InstalledAppInfo({
    required this.packageName,
    required this.displayName,
    required this.installed,
    this.resolvedPackageName,
    this.iconBytes,
  });

  final String packageName;
  final String? resolvedPackageName;
  final String displayName;
  final bool installed;
  final Uint8List? iconBytes;
}

class LaunchResult {
  const LaunchResult({required this.launched, this.error});

  final bool launched;
  final String? error;
}

abstract class NativeBridge {
  Future<PermissionStatus> getPermissionStatus();
  Future<bool> openUsageAccessSettings();
  Future<bool> openAccessibilitySettings();
  Future<bool> openAppInfoSettings();
  Future<List<InstalledAppInfo>> getInstalledApps();
  Future<LaunchResult> launchApp(String packageName);
  Future<String?> getDatabasePath();
  Future<String?> getDefaultBackupPath();
}

class MethodChannelNativeBridge implements NativeBridge {
  static const MethodChannel _channel =
      MethodChannel('com.doomscroll.tracker/native');

  static const List<InstalledAppInfo> _defaultApps = [
    InstalledAppInfo(
      packageName: 'com.zhiliaoapp.musically',
      displayName: 'TikTok',
      installed: false,
    ),
    InstalledAppInfo(
      packageName: 'com.instagram.android',
      displayName: 'Instagram',
      installed: false,
    ),
    InstalledAppInfo(
      packageName: 'com.facebook.katana',
      displayName: 'Facebook',
      installed: false,
    ),
  ];

  @override
  Future<PermissionStatus> getPermissionStatus() async {
    try {
      final raw = await _channel.invokeMapMethod<String, dynamic>(
        'getPermissionStatus',
      );
      if (raw == null) return const PermissionStatus.empty();
      return PermissionStatus(
        usageAccessGranted: raw['usageAccessGranted'] == true,
        accessibilityEnabled: raw['accessibilityEnabled'] == true,
        accessibilityConnected: raw['accessibilityConnected'] == true,
        restrictedSettingsHint: raw['restrictedSettingsHint'] == true,
      );
    } on MissingPluginException {
      return const PermissionStatus.empty();
    } on PlatformException {
      return const PermissionStatus.empty();
    }
  }

  @override
  Future<bool> openUsageAccessSettings() =>
      _invokeBool('openUsageAccessSettings');

  @override
  Future<bool> openAccessibilitySettings() =>
      _invokeBool('openAccessibilitySettings');

  @override
  Future<bool> openAppInfoSettings() => _invokeBool('openAppInfoSettings');

  @override
  Future<List<InstalledAppInfo>> getInstalledApps() async {
    try {
      final rawList = await _channel.invokeListMethod<dynamic>(
        'getInstalledApps',
      );
      if (rawList == null) return _defaultApps;
      return rawList.whereType<Map<dynamic, dynamic>>().map((m) {
        final icon = m['iconBytes'];
        return InstalledAppInfo(
          packageName: m['packageName']?.toString() ?? '',
          resolvedPackageName: m['resolvedPackageName']?.toString(),
          displayName: m['displayName']?.toString() ?? '',
          installed: m['installed'] == true,
          iconBytes: icon is Uint8List ? icon : null,
        );
      }).toList();
    } on MissingPluginException {
      return _defaultApps;
    } on PlatformException {
      return _defaultApps;
    }
  }

  @override
  Future<LaunchResult> launchApp(String packageName) async {
    try {
      final raw = await _channel.invokeMapMethod<String, dynamic>(
        'launchApp',
        {'packageName': packageName},
      );
      if (raw == null) {
        return const LaunchResult(
          launched: false,
          error: 'Native launcher unavailable.',
        );
      }
      return LaunchResult(
        launched: raw['launched'] == true,
        error: raw['error']?.toString(),
      );
    } on MissingPluginException {
      return const LaunchResult(
        launched: false,
        error: 'App launcher unavailable in this environment.',
      );
    } on PlatformException catch (e) {
      return LaunchResult(
        launched: false,
        error: e.message ?? 'Failed to launch app.',
      );
    }
  }

  @override
  Future<String?> getDatabasePath() => _invokeString('getDatabasePath');

  @override
  Future<String?> getDefaultBackupPath() =>
      _invokeString('getDefaultBackupPath');

  Future<bool> _invokeBool(String method) async {
    try {
      final res = await _channel.invokeMethod<bool>(method);
      return res ?? true;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  Future<String?> _invokeString(String method) async {
    try {
      return await _channel.invokeMethod<String>(method);
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }
}
