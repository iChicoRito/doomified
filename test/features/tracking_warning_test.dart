import 'package:doomscroll_bindings/bindings.dart';
import 'package:doomscroll_tracker/main.dart';
import 'package:doomscroll_tracker/modals/tracking_warning_modal.dart';
import 'package:doomscroll_tracker/providers/tracking_status_provider.dart';
import 'package:doomscroll_tracker/services/native_bridge.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';

const _ready = PermissionStatus(
  usageAccessGranted: true,
  accessibilityEnabled: true,
  accessibilityConnected: true,
  restrictedSettingsHint: false,
);

AppSettingsDto _settings({bool tracking = true, bool tiktok = true}) {
  final base = FakeRustCoreService().settings;
  return AppSettingsDto(
    trackingEnabled: tracking,
    themePreference: base.themePreference,
    userName: base.userName,
    onboardingCompleted: base.onboardingCompleted,
    thresholds: base.thresholds,
    apps: [
      for (final a in base.apps)
        AppPreferenceDto(
          packageName: a.packageName,
          displayName: a.displayName,
          trackingEnabled: a.displayName == 'TikTok'
              ? tiktok
              : a.trackingEnabled,
        ),
    ],
  );
}

void main() {
  test('trackingIssues lists each reason tracking cannot record', () {
    expect(
      trackingIssues(
        permissions: _ready,
        settings: _settings(),
        appName: 'TikTok',
      ),
      isEmpty,
    );

    final issues = trackingIssues(
      permissions: const PermissionStatus(
        usageAccessGranted: false,
        accessibilityEnabled: true,
        accessibilityConnected: false,
        restrictedSettingsHint: false,
      ),
      settings: _settings(tracking: false, tiktok: false),
      appName: 'TikTok',
    );
    expect(issues, [
      'Usage Access is not granted.',
      'The Doomified accessibility service is not on.',
      'Tracking is paused in Settings.',
      'TikTok tracking is turned off in Settings.',
    ]);

    // Another app being off does not warn for TikTok.
    expect(
      trackingIssues(
        permissions: _ready,
        settings: _settings(tiktok: false),
        appName: 'Instagram',
      ),
      isEmpty,
    );
  });

  testWidgets('Play warns before launching when setup is not done', (
    tester,
  ) async {
    final native = FakeNativeBridge()
      ..permissionStatus = const PermissionStatus(
        usageAccessGranted: true,
        accessibilityEnabled: false,
        accessibilityConnected: false,
        restrictedSettingsHint: false,
      );
    final rust = FakeRustCoreService()..populated = true;

    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(disableAnimations: true),
        child: ProviderScope(
          overrides: [
            nativeBridgeProvider.overrideWithValue(native),
            rustCoreServiceProvider.overrideWithValue(rust),
          ],
          child: const DoomscrollApp(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Play'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('PLAY NOW'));
    await tester.tap(find.text('PLAY NOW'));
    await tester.pumpAndSettle();

    expect(find.text('Tracking is not ready'), findsOneWidget);
    expect(
      find.text('The Doomified accessibility service is not on.'),
      findsOneWidget,
    );
    expect(find.text('FINISH SETUP'), findsOneWidget);
    expect(native.launchedPackages, isEmpty);

    await tester.tap(find.text('OPEN ANYWAY'));
    await tester.pumpAndSettle();
    expect(find.text('Tracking is not ready'), findsNothing);
    expect(native.launchedPackages, hasLength(1));
  });
}
