import 'dart:io';

import 'package:doomscroll_bindings/bindings.dart';
import 'package:flutter_rust_bridge/flutter_rust_bridge_for_generated.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('flutter_rust_bridge loads doomscroll_core and queries tracking engine',
      () async {
    expect(
      Platform.isWindows,
      isTrue,
      reason: 'Host FFI test targets the built Windows doomscroll_core.dll',
    );
    const dllPath = 'rust/target/debug/doomscroll_core.dll';
    expect(File(dllPath).existsSync(), isTrue);

    await RustLib.init(
      externalLibrary: ExternalLibrary.open(dllPath),
    );

    expect(coreScaffoldStatus(), equals('doomscroll_core:ready'));

    final status = await getTrackingStatus();
    expect(status.trackingEnabled, isTrue);
    expect(status.eventsIngested, BigInt.zero);
    expect(status.completedSessionCount, 0);

    final initialThresholds = await getClassifierThresholds();
    expect(
      initialThresholds.doomscrollMinDurationMs,
      BigInt.from(15 * 60 * 1000),
    );
    expect(initialThresholds.doomscrollMinTransitions, 20);
    expect(
      initialThresholds.extremeMinDurationMs,
      BigInt.from(60 * 60 * 1000),
    );

    final updatedThresholds = ClassifierThresholdsDto(
      doomscrollMinDurationMs: BigInt.from(10 * 60 * 1000),
      doomscrollMinTransitions: 12,
      extremeMinDurationMs: BigInt.from(45 * 60 * 1000),
    );
    await setClassifierThresholds(thresholds: updatedThresholds);
    expect(await getClassifierThresholds(), equals(updatedThresholds));

    await setClassifierThresholds(thresholds: initialThresholds);
    expect(await getClassifierThresholds(), equals(initialThresholds));

    final recent = await getRecentSessions(limit: 10);
    expect(recent, isEmpty);

    // Phase 3 SQLite persistence, analytics, Reality Check, backup, and reset.
    final tempDir = Directory.systemTemp.createTempSync('doomscroll_frb_test_');
    addTearDown(() {
      try {
        if (tempDir.existsSync()) {
          tempDir.deleteSync(recursive: true);
        }
      } catch (_) {
        // On Windows the process-global SQLite handle stays open until test exit.
      }
    });
    final dbPath = '${tempDir.path}${Platform.pathSeparator}test.db';
    final initRes = await initDatabase(dbPath: dbPath, tzOffsetMinutes: 0);
    expect(initRes.recoveredSessions, 0);

    final settings = await getAppSettings();
    expect(settings.trackingEnabled, isTrue);
    expect(settings.themePreference, 'system');
    expect(settings.apps.length, 3);

    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final summary = await getAnalyticsSummary(
      range: 'day',
      nowWallMs: nowMs,
      tzOffsetMinutes: 0,
    );
    expect(summary.totalFeedMs, BigInt.zero);
    expect(summary.perApp.length, 3);

    final reality = await getRealityCheck(
      range: 'day',
      nowWallMs: nowMs,
      tzOffsetMinutes: 0,
    );
    expect(reality, isNotEmpty);
    expect(reality.first.id, 'clean_slate');

    final backupJson = await exportBackupJson();
    expect(backupJson, contains('"schema_version": 1'));
    final imported = await importBackupJson(
      payload: backupJson,
      tzOffsetMinutes: 0,
    );
    expect(imported.schemaVersion, 1);

    final resetRes = await resetAllTrackingData(confirm: true);
    expect(resetRes.sessionsDeleted, BigInt.zero);
  });
}
