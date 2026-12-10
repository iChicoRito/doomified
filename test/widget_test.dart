import 'package:doomscroll_tracker/main.dart';
import 'package:doomscroll_tracker/providers/tracking_status_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'features/fakes.dart';

void main() {
  testWidgets('DoomscrollApp renders DashboardScreen cleanly',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          nativeBridgeProvider.overrideWithValue(FakeNativeBridge()),
          rustCoreServiceProvider.overrideWithValue(FakeRustCoreService()),
        ],
        child: const DoomscrollApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Doomscroll Tracker'), findsOneWidget);
    expect(find.text('Choose your poison'), findsOneWidget);
  });
}
