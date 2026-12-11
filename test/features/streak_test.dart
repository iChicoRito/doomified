import 'package:doomscroll_tracker/main.dart';
import 'package:doomscroll_tracker/providers/tracking_status_provider.dart';
import 'package:doomscroll_tracker/screens/streak_screen.dart';
import 'package:doomscroll_tracker/widgets/formatters.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';

void main() {
  test('streakMessage uses milestones, stays fixed per day, varies by day', () {
    final day = DateTime(2026, 12, 12);

    expect(streakMessage(0, day).title, 'No streak yet');
    expect(streakMessage(1, day).title, 'Day 1 on the books');
    expect(streakMessage(7, day).title, 'One full week');

    final today = streakMessage(3, day);
    expect(today.title, '3-day streak');
    expect(today.message, isNot(contains('{n}')));
    expect(streakMessage(3, DateTime(2026, 12, 12, 23, 59)), today);

    final week = {
      for (var i = 0; i < 7; i++)
        streakMessage(3, day.add(Duration(days: i))).message,
    };
    expect(week.length, 7);
  });

  testWidgets('Shell shows the streak page once per day', (tester) async {
    final native = FakeNativeBridge();
    final rust = FakeRustCoreService()
      ..populated = true
      ..streakCelebratedDay = null;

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

    expect(find.byType(StreakScreen), findsOneWidget);
    expect(find.text('2-day streak'), findsOneWidget);
    expect(rust.streakCelebratedDay, formatLocalDay(DateTime.now()));

    await tester.tap(find.text('GOT IT'));
    await tester.pumpAndSettle();
    expect(find.byType(StreakScreen), findsNothing);

    // Coming back to the app the same day does not show it again.
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(find.byType(StreakScreen), findsNothing);
  });
}
