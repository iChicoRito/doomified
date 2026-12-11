import 'package:doomscroll_tracker/design_system/design_system.dart';
import 'package:doomscroll_tracker/main.dart';
import 'package:doomscroll_tracker/providers/tracking_status_provider.dart';
import 'package:doomscroll_tracker/services/native_bridge.dart';
import 'package:doomscroll_tracker/widgets/doomified_mascot.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';

Widget _buildOnboardingApp(FakeNativeBridge native, FakeRustCoreService rust) {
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
      'Three-screen onboarding flow validates name, permissions, and navigates to Dashboard',
      (tester) async {
    final native = FakeNativeBridge()
      ..permissionStatus = const PermissionStatus(
        usageAccessGranted: false,
        accessibilityEnabled: false,
        accessibilityConnected: false,
        restrictedSettingsHint: false,
      );
    final rust = FakeRustCoreService();
    await rust.setOnboardingCompleted(false);

    await tester.pumpWidget(_buildOnboardingApp(native, rust));
    await tester.pumpAndSettle();

    // Screen 1: Value Proposition & Privacy
    expect(find.byType(DoomifiedMascot), findsOneWidget);
    expect(find.text('Track the scroll. No judgment.'), findsOneWidget);
    expect(
      find.text('100% Private • Works Offline • No Account Needed'),
      findsOneWidget,
    );
    await tester.tap(find.text('LET’S GO'));
    await tester.pumpAndSettle();

    // Screen 2: Name Input
    expect(
      find.text('First things first—what should we call you?'),
      findsOneWidget,
    );
    final continueFinder = find.widgetWithText(DuoButton, 'CONTINUE');
    expect(tester.widget<DuoButton>(continueFinder).onPressed, isNull);

    // Enter name -> Continue becomes enabled
    await tester.enterText(find.byType(TextField), 'Maya');
    await tester.pump();
    expect(tester.widget<DuoButton>(continueFinder).onPressed, isNotNull);

    await tester.tap(continueFinder);
    await tester.pumpAndSettle();

    // Screen 3: Dynamic name substitution + Permission Cards
    expect(find.text('Let’s get Maya’s tracker ready.'), findsOneWidget);
    expect(find.text('App Activity Access'), findsOneWidget);
    expect(find.text('Screen Scroll Detection'), findsOneWidget);

    final startFinder = find.widgetWithText(DuoButton, 'START TRACKING');
    expect(tester.widget<DuoButton>(startFinder).onPressed, isNull);
    expect(
      tester.widget<DuoButton>(startFinder).variant,
      DuoButtonVariant.disabled,
    );

    // Tap both "Turn On" buttons -> launch Android settings
    final turnOnButtons = find.text('TURN ON');
    expect(turnOnButtons, findsNWidgets(2));
    await tester.ensureVisible(turnOnButtons.at(0));
    await tester.tap(turnOnButtons.at(0));
    await tester.pump();
    expect(native.openedUsageCount, 1);

    await tester.ensureVisible(turnOnButtons.at(1));
    await tester.tap(turnOnButtons.at(1));
    await tester.pump();
    expect(native.openedAccessibilityCount, 1);

    // Simulate returning from Android settings with both permissions granted
    native.permissionStatus = const PermissionStatus(
      usageAccessGranted: true,
      accessibilityEnabled: true,
      accessibilityConnected: true,
      restrictedSettingsHint: false,
    );
    final element = tester.element(find.byType(DoomscrollApp));
    ProviderScope.containerOf(element)
        .read(trackingStatusProvider.notifier)
        .refresh();
    await tester.pumpAndSettle();

    // Start Tracking turns bright green (primary) and enabled
    expect(
      tester.widget<DuoButton>(startFinder).variant,
      DuoButtonVariant.primary,
    );
    expect(tester.widget<DuoButton>(startFinder).onPressed, isNotNull);

    await tester.tap(startFinder);
    await tester.pumpAndSettle();

    expect(rust.settings.onboardingCompleted, isTrue);
    expect(rust.settings.userName, 'Maya');
    expect(find.text('Hey, Maya'), findsOneWidget);
  });

  testWidgets('Onboarding Screen 2 "Skip for now" defaults name to "Scroller"',
      (tester) async {
    final native = FakeNativeBridge();
    final rust = FakeRustCoreService();
    await rust.setOnboardingCompleted(false);

    await tester.pumpWidget(_buildOnboardingApp(native, rust));
    await tester.pumpAndSettle();

    await tester.tap(find.text('LET’S GO'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Skip for now'));
    await tester.pumpAndSettle();

    expect(find.text('Let’s get Scroller’s tracker ready.'), findsOneWidget);
  });
}
