import 'package:doomscroll_tracker/main.dart';
import 'package:doomscroll_tracker/providers/tracking_status_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'features/fakes.dart';

void main() {
  testWidgets(
      'DoomscrollApp renders MainShellScreen with 3-button navbar (Dashboard, Play, Settings)',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(disableAnimations: true),
        child: ProviderScope(
          overrides: [
            nativeBridgeProvider.overrideWithValue(FakeNativeBridge()),
            rustCoreServiceProvider.overrideWithValue(FakeRustCoreService()),
          ],
          child: const DoomscrollApp(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Hey, Scroller'), findsOneWidget);
    expect(find.text('Dashboard'), findsOneWidget);
    expect(find.text('Play'), findsOneWidget);
    expect(find.text('Settings'), findsOneWidget);

    // Tapping center Play button opens PlayAppsSheet with the 3 apps
    await tester.tap(find.text('Play'));
    await tester.pumpAndSettle();
    expect(find.text('Launch & Track'), findsOneWidget);
    expect(find.text('TikTok'), findsOneWidget);
    expect(find.text('Instagram'), findsOneWidget);
    expect(find.text('Facebook'), findsOneWidget);
  });
}
