import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:doomscroll_tracker/main.dart';

void main() {
  testWidgets('Phase 1 PoC permission harness renders status rows and actions',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: DoomscrollPoCApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Doomscroll Tracker'), findsOneWidget);
    expect(find.textContaining('Phase 1 PoC'), findsOneWidget);
    expect(find.text('Usage Access'), findsOneWidget);
    expect(find.text('Accessibility Service'), findsOneWidget);

    final usageBtn = find.widgetWithText(
      FilledButton,
      'Open Usage Access Settings',
    );
    final accessibilityBtn = find.widgetWithText(
      FilledButton,
      'Open Accessibility Settings',
    );
    final appInfoBtn = find.widgetWithText(
      OutlinedButton,
      'Open App Info (Restricted Settings)',
    );

    expect(usageBtn, findsOneWidget);
    expect(accessibilityBtn, findsOneWidget);
    expect(appInfoBtn, findsOneWidget);

    expect(tester.getSize(usageBtn).height, greaterThanOrEqualTo(48.0));
    expect(tester.getSize(accessibilityBtn).height, greaterThanOrEqualTo(48.0));
    expect(tester.getSize(appInfoBtn).height, greaterThanOrEqualTo(48.0));
  });
}
