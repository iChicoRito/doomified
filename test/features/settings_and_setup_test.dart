import 'package:doomscroll_tracker/main.dart';
import 'package:doomscroll_tracker/providers/tracking_status_provider.dart';
import 'package:doomscroll_tracker/services/native_bridge.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';

void main() {
  testWidgets(
      'Settings sheet updates toggles, theme, backup feedback, and confirmed reset',
      (tester) async {
    final native = FakeNativeBridge();
    final rust = FakeRustCoreService()..populated = true;

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          nativeBridgeProvider.overrideWithValue(native),
          rustCoreServiceProvider.overrideWithValue(rust),
        ],
        child: const DoomscrollApp(),
      ),
    );
    await tester.pumpAndSettle();

    // Open settings bottom sheet
    await tester.tap(find.bySemanticsLabel('Open settings'));
    await tester.pumpAndSettle();
    expect(find.text('Settings'), findsOneWidget);

    // Toggle Master Tracking off
    await tester.tap(find.text('Master Tracking'));
    await tester.pumpAndSettle();
    expect(rust.settings.trackingEnabled, isFalse);

    // Toggle TikTok off
    await tester.tap(find.text('TikTok').last);
    await tester.pumpAndSettle();
    expect(
      rust.settings.apps
          .firstWhere((a) => a.displayName == 'TikTok')
          .trackingEnabled,
      isFalse,
    );

    // Switch theme to Dark
    await tester.ensureVisible(find.text('DARK'));
    await tester.tap(find.text('DARK'));
    await tester.pumpAndSettle();
    expect(rust.settings.themePreference, 'dark');

    // Export backup
    await tester.ensureVisible(find.text('EXPORT'));
    await tester.tap(find.text('EXPORT'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Backup exported'), findsOneWidget);

    // Invalid restore shows validation error feedback
    rust.importError = 'Unsupported schema_version';
    await tester.ensureVisible(find.text('RESTORE'));
    await tester.tap(find.text('RESTORE'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Restore failed'), findsOneWidget);

    // Reset requires confirmation modal
    await tester.ensureVisible(find.text('RESET ALL DATA'));
    await tester.tap(find.text('RESET ALL DATA'));
    await tester.pumpAndSettle();
    expect(find.text('Reset All Tracking Data?'), findsOneWidget);

    // Cancel first -> no reset
    await tester.tap(find.text('CANCEL'));
    await tester.pumpAndSettle();
    expect(rust.resetCallCount, 0);

    // Confirm reset -> clears data
    await tester.tap(find.text('RESET ALL DATA'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('DELETE DATA'));
    await tester.pumpAndSettle();
    expect(rust.resetCallCount, 1);
    expect(find.textContaining('Cleared 2 sessions'), findsOneWidget);
  });

  testWidgets('Setup modal displays permission status and opens Android settings',
      (tester) async {
    final native = FakeNativeBridge()
      ..permissionStatus = const PermissionStatus(
        usageAccessGranted: false,
        accessibilityEnabled: false,
        accessibilityConnected: false,
        restrictedSettingsHint: true,
      );
    final rust = FakeRustCoreService();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          nativeBridgeProvider.overrideWithValue(native),
          rustCoreServiceProvider.overrideWithValue(rust),
        ],
        child: const DoomscrollApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Permissions required'), findsOneWidget);
    await tester.tap(find.text('COMPLETE SETUP'));
    await tester.pumpAndSettle();

    expect(find.text('Local-Only Setup'), findsOneWidget);
    expect(find.text('Sideloaded APK Note'), findsOneWidget);

    await tester.ensureVisible(find.text('OPEN USAGE ACCESS'));
    await tester.tap(find.text('OPEN USAGE ACCESS'));
    await tester.pump();
    expect(native.openedUsageCount, 1);

    await tester.ensureVisible(find.text('OPEN ACCESSIBILITY'));
    await tester.tap(find.text('OPEN ACCESSIBILITY'));
    await tester.pump();
    expect(native.openedAccessibilityCount, 1);

    await tester.ensureVisible(find.text('OPEN APP INFO'));
    await tester.tap(find.text('OPEN APP INFO'));
    await tester.pump();
    expect(native.openedAppInfoCount, 1);

    // Simulate permissions granted on resume / verify
    native.permissionStatus = const PermissionStatus(
      usageAccessGranted: true,
      accessibilityEnabled: true,
      accessibilityConnected: true,
      restrictedSettingsHint: false,
    );
    await tester.ensureVisible(find.text('VERIFY PERMISSIONS'));
    await tester.tap(find.text('VERIFY PERMISSIONS'));
    await tester.pumpAndSettle();
    expect(find.text('Local-Only Setup'), findsNothing);
    expect(find.text('Tracking active'), findsOneWidget);
  });
}
