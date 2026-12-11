import 'dart:io';

import 'package:doomscroll_bindings/bindings.dart' as frb;
import 'package:flutter_rust_bridge/flutter_rust_bridge_for_generated.dart';

import 'native_bridge.dart';

abstract class RustCoreService {
  Future<bool> ensureInitialized(NativeBridge nativeBridge);
  Future<frb.TrackingStatusDto> getTrackingStatus();
  Future<frb.AnalyticsSummaryDto> getAnalyticsSummary({
    required String range,
    required int nowWallMs,
    required int tzOffsetMinutes,
  });
  Future<List<frb.SessionSummaryDto>> getRecentSessions({required int limit});
  Future<List<frb.RealityCheckDto>> getRealityCheck({
    required String range,
    required int nowWallMs,
    required int tzOffsetMinutes,
  });
  Future<frb.AppSettingsDto> getAppSettings();
  Future<void> setTrackingEnabled(bool enabled);
  Future<void> setAppTrackingEnabled(String packageName, bool enabled);
  Future<void> setClassifierThresholds(frb.ClassifierThresholdsDto thresholds);
  Future<void> setThemePreference(String theme);
  Future<String> setUserName(String name);
  Future<void> setOnboardingCompleted(bool completed);
  Future<String?> getStreakCelebratedDay();
  Future<void> setStreakCelebratedDay(String day);
  Future<int> exportBackupToFile(String path);
  Future<frb.BackupImportResultDto> importBackupFromFile(
    String path,
    int tzOffsetMinutes,
  );
  Future<frb.ResetResultDto> resetAllTrackingData({required bool confirm});
}

class FrbRustCoreService implements RustCoreService {
  bool _ready = false;
  Future<bool>? _initFuture;

  @override
  Future<bool> ensureInitialized(NativeBridge nativeBridge) {
    if (_ready) return Future<bool>.value(true);
    return _initFuture ??= _initImpl(nativeBridge);
  }

  Future<bool> _initImpl(NativeBridge nativeBridge) async {
    if (Platform.environment['FLUTTER_TEST'] == 'true') {
      return false;
    }
    try {
      await frb.RustLib.init();
    } catch (_) {
      if (Platform.isWindows) {
        const debugDll = 'rust/target/debug/doomscroll_core.dll';
        if (File(debugDll).existsSync()) {
          try {
            await frb.RustLib.init(
              externalLibrary: ExternalLibrary.open(debugDll),
            );
          } catch (_) {
            return false;
          }
        } else {
          return false;
        }
      } else {
        return false;
      }
    }

    final dbPath = await nativeBridge.getDatabasePath() ??
        '${Directory.systemTemp.path}${Platform.pathSeparator}doomscroll_tracker.db';
    final tzOffsetMin = DateTime.now().timeZoneOffset.inMinutes;
    await frb.initDatabase(dbPath: dbPath, tzOffsetMinutes: tzOffsetMin);
    _ready = true;
    return true;
  }

  @override
  Future<frb.TrackingStatusDto> getTrackingStatus() => frb.getTrackingStatus();

  @override
  Future<frb.AnalyticsSummaryDto> getAnalyticsSummary({
    required String range,
    required int nowWallMs,
    required int tzOffsetMinutes,
  }) {
    return frb.getAnalyticsSummary(
      range: range,
      nowWallMs: nowWallMs,
      tzOffsetMinutes: tzOffsetMinutes,
    );
  }

  @override
  Future<List<frb.SessionSummaryDto>> getRecentSessions({required int limit}) {
    return frb.getRecentSessions(limit: limit);
  }

  @override
  Future<List<frb.RealityCheckDto>> getRealityCheck({
    required String range,
    required int nowWallMs,
    required int tzOffsetMinutes,
  }) {
    return frb.getRealityCheck(
      range: range,
      nowWallMs: nowWallMs,
      tzOffsetMinutes: tzOffsetMinutes,
    );
  }

  @override
  Future<frb.AppSettingsDto> getAppSettings() => frb.getAppSettings();

  @override
  Future<void> setTrackingEnabled(bool enabled) =>
      frb.setTrackingEnabled(enabled: enabled);

  @override
  Future<void> setAppTrackingEnabled(String packageName, bool enabled) =>
      frb.setAppTrackingEnabled(packageName: packageName, enabled: enabled);

  @override
  Future<void> setClassifierThresholds(frb.ClassifierThresholdsDto thresholds) =>
      frb.setClassifierThresholds(thresholds: thresholds);

  @override
  Future<void> setThemePreference(String theme) =>
      frb.setThemePreference(theme: theme);

  @override
  Future<String> setUserName(String name) => frb.setUserName(name: name);

  @override
  Future<void> setOnboardingCompleted(bool completed) =>
      frb.setOnboardingCompleted(completed: completed);

  @override
  Future<String?> getStreakCelebratedDay() => frb.getStreakCelebratedDay();

  @override
  Future<void> setStreakCelebratedDay(String day) =>
      frb.setStreakCelebratedDay(day: day);

  @override
  Future<int> exportBackupToFile(String path) =>
      frb.exportBackupToFile(path: path);

  @override
  Future<frb.BackupImportResultDto> importBackupFromFile(
    String path,
    int tzOffsetMinutes,
  ) {
    return frb.importBackupFromFile(
      path: path,
      tzOffsetMinutes: tzOffsetMinutes,
    );
  }

  @override
  Future<frb.ResetResultDto> resetAllTrackingData({required bool confirm}) =>
      frb.resetAllTrackingData(confirm: confirm);
}
