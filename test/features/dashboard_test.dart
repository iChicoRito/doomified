import 'package:doomscroll_tracker/main.dart';
import 'package:doomscroll_tracker/providers/tracking_status_provider.dart';
import 'package:doomscroll_tracker/services/native_bridge.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';

void main() {
  testWidgets('Dashboard renders empty state and clean reality check',
      (tester) async {
    final native = FakeNativeBridge();
    final rust = FakeRustCoreService()..populated = false;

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

    expect(find.text('Doomscroll Tracker'), findsOneWidget);
    expect(find.text('Choose your poison'), findsOneWidget);
    expect(find.text('Not installed on device'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Zero short-video drift'), 300);
    expect(find.text('Zero short-video drift'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('No sessions recorded yet'), 300);
    expect(find.text('No sessions recorded yet'), findsOneWidget);
  });

  testWidgets(
      'Dashboard renders populated stats, uncertain alert, range switching, and launcher error toast',
      (tester) async {
    final native = FakeNativeBridge()
      ..launchResult = const LaunchResult(
        launched: false,
        error: 'Unable to open TikTok',
      );
    final rust = FakeRustCoreService()
      ..populated = true
      ..hasUncertain = true;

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

    expect(find.text('25m'), findsOneWidget);
    expect(find.text('Classified Doomscrolling: 18m'), findsOneWidget);
    expect(find.text('Uncertain classification'), findsOneWidget);

    // Tap TikTok Open button -> fails and shows error toast
    await tester.drag(find.byType(ListView), const Offset(0, -350));
    await tester.pumpAndSettle();
    final openTikTok = find.bySemanticsLabel(RegExp('Open TikTok'));
    await tester.tap(openTikTok);
    await tester.pump();
    expect(native.launchedPackages, ['com.zhiliaoapp.musically']);
    expect(find.text('Unable to open TikTok'), findsOneWidget);

    // Tap disabled Facebook button -> should not call native.launchApp
    await tester.drag(find.byType(ListView), const Offset(0, -250));
    await tester.pumpAndSettle();
    final openFacebook = find.bySemanticsLabel(RegExp('Open Facebook'));
    await tester.tap(openFacebook);
    await tester.pump();
    expect(native.launchedPackages, ['com.zhiliaoapp.musically']);

    // Switch Day -> Week
    await tester.drag(find.byType(ListView), const Offset(0, -300));
    await tester.pumpAndSettle();
    await tester.tap(find.text('WEEK'));
    await tester.pumpAndSettle();
    expect(rust.queriedRanges, contains('week'));

    // Verify Reality Check section
    await tester.scrollUntilVisible(find.text('~12 book pages'), 200);
    expect(find.text('~12 book pages'), findsOneWidget);
  });

  testWidgets('Dashboard renders cleanly in dark theme', (tester) async {
    final native = FakeNativeBridge();
    final rust = FakeRustCoreService()..populated = true;
    await rust.setThemePreference('dark');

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

    final materialApp = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(materialApp.themeMode, ThemeMode.dark);
    expect(find.text('25m'), findsOneWidget);
  });
}
