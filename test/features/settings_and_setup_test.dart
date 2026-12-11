import 'package:doomscroll_tracker/main.dart';
import 'package:doomscroll_tracker/providers/tracking_status_provider.dart';
import 'package:doomscroll_tracker/services/native_bridge.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';

import 'fakes.dart';

Widget _buildTestApp(FakeNativeBridge native, FakeRustCoreService rust) {
  return MediaQuery(
    data: const MediaQueryData(disableAnimations: true),
    child: ProviderScope(
      overrides: [
        nativeBridgeProvider.overrideWithValue(native),
        rustCoreServiceProvider.overrideWithValue(rust),
      ],
      child: const DoomscrollApp(),
    ),
  );
}

void main() {
  testWidgets(
      'Settings tab updates profile name, toggles, theme, backup feedback, and confirmed reset',
      (tester) async {
    PackageInfo.setMockInitialValues(
      appName: 'Doomified',
      packageName: 'com.doomified.app',
      version: '1.0.0',
      buildNumber: '1',
      buildSignature: '',
    );
    final native = FakeNativeBridge();
    final rust = FakeRustCoreService()..populated = true;

    await tester.pumpWidget(_buildTestApp(native, rust));
    await tester.pumpAndSettle();

    // Switch to Settings tab via bottom nav bar
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    expect(find.text('Settings'), findsNWidgets(2));
    expect(find.text('PROFILE'), findsOneWidget);

    // Update Display Name
    await tester.enterText(find.byType(TextField).first, 'Jordan');
    await tester.tap(find.text('SAVE'));
    await tester.pumpAndSettle();
    expect(rust.settings.userName, 'Jordan');

    // Toggle Master Tracking off
    await tester.ensureVisible(find.text('Master Tracking'));
    await tester.tap(find.text('Master Tracking'));
    await tester.pumpAndSettle();
    expect(rust.settings.trackingEnabled, isFalse);

    // Toggle TikTok off
    await tester.ensureVisible(find.text('TikTok').last);
    await tester.tap(find.text('TikTok').last);
    await tester.pumpAndSettle();
    expect(
      rust.settings.apps
          .firstWhere((a) => a.displayName == 'TikTok')
          .trackingEnabled,
      isFalse,
    );

    // Switch theme to Dark
    await tester.drag(find.byType(ListView).last, const Offset(0, -350));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('DARK'));
    await tester.tap(find.text('DARK'));
    await tester.pumpAndSettle();
    expect(rust.settings.themePreference, 'dark');

    // Export backup
    await tester.ensureVisible(find.text('EXPORT'));
    await tester.tap(find.text('EXPORT'));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView).last, const Offset(0, 1500));
    await tester.pumpAndSettle();
    expect(find.textContaining('Backup exported'), findsOneWidget);

    // Invalid restore shows validation error feedback
    rust.importError = 'Unsupported schema_version';
    await tester.drag(find.byType(ListView).last, const Offset(0, -1500));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('RESTORE'));
    await tester.tap(find.text('RESTORE'));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView).last, const Offset(0, 1500));
    await tester.pumpAndSettle();
    expect(find.textContaining('Restore failed'), findsOneWidget);

    // Reset requires confirmation modal
    await tester.drag(find.byType(ListView).last, const Offset(0, -1500));
    await tester.pumpAndSettle();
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
    await tester.drag(find.byType(ListView).last, const Offset(0, 1500));
    await tester.pumpAndSettle();
    expect(find.textContaining('Cleared 2 sessions'), findsOneWidget);

    // About section shows the build version and developer
    await tester.dragUntilVisible(
      find.text('Mark Adrianne Salunga'),
      find.byType(ListView).last,
      const Offset(0, -300),
    );
    await tester.pumpAndSettle();
    expect(find.text('ABOUT'), findsOneWidget);
    expect(find.text('1.0.0 (1)'), findsOneWidget);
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

    await tester.pumpWidget(_buildTestApp(native, rust));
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
    expect(find.text('Permissions required'), findsNothing);
  });
}
