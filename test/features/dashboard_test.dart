import 'package:doomscroll_tracker/design_system/design_system.dart';
import 'package:doomscroll_tracker/main.dart';
import 'package:doomscroll_tracker/providers/tracking_status_provider.dart';
import 'package:doomscroll_tracker/services/native_bridge.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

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
  testWidgets('Dashboard renders compact empty state and clean reality check',
      (tester) async {
    final native = FakeNativeBridge();
    final rust = FakeRustCoreService()..populated = false;

    await tester.pumpWidget(_buildTestApp(native, rust));
    await tester.pumpAndSettle();

    expect(find.text('Hey, Scroller'), findsOneWidget);
    // Top bar: no refresh button and no tracking/setup status badges.
    expect(find.bySemanticsLabel('Refresh dashboard'), findsNothing);
    expect(find.text('Tracking active'), findsNothing);
    expect(find.text('Setup needed'), findsNothing);
    await tester.scrollUntilVisible(find.text('Zero short-video drift'), 300);
    expect(find.text('Zero short-video drift'), findsOneWidget);
    // The Recent section is gone.
    expect(find.text('No sessions recorded yet'), findsNothing);
    expect(find.text('Recent'), findsNothing);
  });

  testWidgets(
      'Dashboard renders populated stats, animated bar & donut charts, range switching, and Play sheet launcher',
      (tester) async {
    final native = FakeNativeBridge()
      ..launchResult = const LaunchResult(
        launched: false,
        error: 'Unable to open TikTok',
      );
    final rust = FakeRustCoreService()
      ..populated = true
      ..hasUncertain = true;
    await rust.setUserName('Alex');

    await tester.pumpWidget(_buildTestApp(native, rust));
    await tester.pumpAndSettle();

    expect(find.text('Hey, Alex'), findsOneWidget);
    expect(find.text('25m'), findsAtLeastNWidgets(1));
    expect(find.text('18m of doomscrolling'), findsOneWidget);
    expect(find.text('Uncertain classification'), findsOneWidget);

    // Switch Day -> Week and verify bar & donut charts are rendered
    await tester.scrollUntilVisible(find.text('WEEK'), 250);
    await tester.tap(find.text('WEEK'));
    await tester.pumpAndSettle();
    expect(rust.queriedRanges, contains('week'));
    expect(find.byType(DuoAnimatedBarChart), findsOneWidget);
    expect(find.byType(DuoAnimatedLineChart), findsOneWidget);
    expect(find.byType(DuoAnimatedDonutChart), findsOneWidget);
    expect(find.text('DAILY SCROLL TIME'), findsOneWidget);
    expect(find.text('YOUR SCROLL TREND'), findsOneWidget);
    expect(find.text('TIME BY APP'), findsOneWidget);

    // Verify personalized Reality Check section
    await tester.scrollUntilVisible(find.text('~12 book pages'), 200);
    expect(find.text("Alex's Reality Check"), findsOneWidget);
    expect(find.text('~12 book pages'), findsOneWidget);

    // Tap center Play button in bottom navbar -> switches to PlayScreen
    await tester.tap(find.text('Play'));
    await tester.pumpAndSettle();
    expect(find.text('Launch & Track'), findsOneWidget);
    // Ranked tiles #2 (silver) and #3 (copper) carry medal pills.
    expect(find.text('#2'), findsOneWidget);
    expect(find.text('#3'), findsOneWidget);

    // Tap TikTok Play Now button -> fails and shows error toast
    await tester.ensureVisible(find.text('PLAY NOW'));
    await tester.tap(find.text('PLAY NOW'));
    await tester.pump();
    expect(native.launchedPackages, ['com.zhiliaoapp.musically']);
    expect(find.text('Unable to open TikTok'), findsOneWidget);

    // Tap disabled Facebook button -> should not call native.launchApp
    final openFacebook = find.bySemanticsLabel(RegExp('Open Facebook'));
    await tester.ensureVisible(openFacebook);
    await tester.tap(openFacebook);
    await tester.pump();
    expect(native.launchedPackages, ['com.zhiliaoapp.musically']);
  });

  testWidgets('Dashboard renders cleanly in dark theme', (tester) async {
    final native = FakeNativeBridge();
    final rust = FakeRustCoreService()..populated = true;
    await rust.setThemePreference('dark');

    await tester.pumpWidget(_buildTestApp(native, rust));
    await tester.pumpAndSettle();

    final materialApp = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(materialApp.themeMode, ThemeMode.dark);
    expect(find.text('25m'), findsAtLeastNWidgets(1));
  });

  testWidgets('PlayScreen dynamically ranks platform with highest scrolls to #1',
      (tester) async {
    final native = FakeNativeBridge();
    final rust = FakeRustCoreService()
      ..populated = true
      ..instagramLeads = true;

    await tester.pumpWidget(_buildTestApp(native, rust));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Play'));
    await tester.pumpAndSettle();

    expect(find.text('SCROLL ARENA'), findsOneWidget);
    expect(find.text('#1 MOST SCROLLED'), findsOneWidget);
    expect(find.text('#2'), findsOneWidget);
    expect(find.text('#3'), findsOneWidget);

    // Since Instagram has 42 videos vs TikTok's 12, tapping PLAY NOW launches Instagram
    await tester.ensureVisible(find.text('PLAY NOW'));
    await tester.tap(find.text('PLAY NOW'));
    await tester.pump();
    expect(native.launchedPackages, ['com.instagram.android']);
  });
}
