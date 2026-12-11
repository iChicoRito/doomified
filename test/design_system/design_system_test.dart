import 'package:doomscroll_tracker/design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons/lucide_icons.dart';

Widget _wrapWithTheme(
  Widget child, {
  Brightness brightness = Brightness.light,
  bool disableAnimations = false,
}) {
  return MediaQuery(
    data: MediaQueryData(disableAnimations: disableAnimations),
    child: MaterialApp(
      theme: DuoTheme.light(),
      darkTheme: DuoTheme.dark(),
      themeMode:
          brightness == Brightness.dark ? ThemeMode.dark : ThemeMode.light,
      home: Scaffold(body: SingleChildScrollView(child: child)),
    ),
  );
}

void main() {
  testWidgets('DuoTheme light and dark provide semantic DuoColors tokens',
      (tester) async {
    late DuoColors lightColors;
    late DuoColors darkColors;

    await tester.pumpWidget(
      _wrapWithTheme(
        Builder(
          builder: (context) {
            lightColors = context.duoColors;
            return const SizedBox.shrink();
          },
        ),
        brightness: Brightness.light,
      ),
    );
    expect(lightColors.isDark, isFalse);
    expect(lightColors.brandPrimary, DuoPalette.green500);
    expect(lightColors.surfaceBase, DuoPalette.white);
    expect(lightColors.textSecondary, DuoPalette.wolf);

    await tester.pumpWidget(
      _wrapWithTheme(
        Builder(
          builder: (context) {
            darkColors = context.duoColors;
            return const SizedBox.shrink();
          },
        ),
        brightness: Brightness.dark,
      ),
    );
    await tester.pumpAndSettle();
    expect(darkColors.isDark, isTrue);
    expect(darkColors.surfaceBase, DuoPalette.darkBase);
    expect(darkColors.surfaceSunken, DuoPalette.darkSunken);
    expect(darkColors.textPrimary, DuoPalette.darkEel);
  });

  testWidgets('DuoButton and DuoIconButton handle press, loading, success, disabled, and >=48dp target',
      (tester) async {
    var tapped = 0;
    var disabledTapped = 0;
    var iconTapped = 0;

    await tester.pumpWidget(
      _wrapWithTheme(
        Column(
          children: [
            DuoButton(
              label: 'Small Action',
              size: DuoButtonSize.sm,
              onPressed: () => tapped++,
            ),
            const DuoButton(
              label: 'Loading',
              isLoading: true,
              onPressed: null,
            ),
            DuoButton(
              label: 'Saved',
              isSuccess: true,
              onPressed: () {},
            ),
            DuoButton(
              label: 'Disabled',
              variant: DuoButtonVariant.disabled,
              onPressed: () => disabledTapped++,
            ),
            DuoIconButton(
              icon: LucideIcons.settings,
              semanticLabel: 'Settings',
              size: DuoButtonSize.sm,
              onPressed: () => iconTapped++,
            ),
          ],
        ),
      ),
    );

    final smallBtnSize = tester.getSize(find.byType(DuoButton).first);
    expect(smallBtnSize.height, greaterThanOrEqualTo(48));
    expect(smallBtnSize.width, greaterThanOrEqualTo(48));

    final smallIconSize = tester.getSize(find.byType(DuoIconButton));
    expect(smallIconSize.height, greaterThanOrEqualTo(48));
    expect(smallIconSize.width, greaterThanOrEqualTo(48));

    await tester.tap(find.text('SMALL ACTION'));
    await tester.pump(const Duration(milliseconds: 200));
    expect(tapped, 1);

    await tester.tap(find.text('DISABLED'));
    await tester.pump(const Duration(milliseconds: 200));
    expect(disabledTapped, 0);

    await tester.tap(find.byIcon(LucideIcons.settings));
    await tester.pump(const Duration(milliseconds: 200));
    expect(iconTapped, 1);

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.byIcon(LucideIcons.check), findsOneWidget);
    expect(find.bySemanticsLabel('Settings'), findsOneWidget);
  });

  testWidgets('DuoToggle, DuoCheckbox, and DuoRadio update state and meet 48dp target',
      (tester) async {
    var toggleVal = false;
    bool? checkVal = false;
    var radioVal = 'day';

    await tester.pumpWidget(
      _wrapWithTheme(
        StatefulBuilder(
          builder: (context, setState) {
            return Column(
              children: [
                DuoToggle(
                  label: 'Enable tracking',
                  value: toggleVal,
                  onChanged: (v) => setState(() => toggleVal = v),
                ),
                DuoCheckbox(
                  label: 'Tristate option',
                  tristate: true,
                  value: checkVal,
                  onChanged: (v) => setState(() => checkVal = v),
                ),
                DuoRadio<String>(
                  label: 'Day',
                  value: 'day',
                  groupValue: radioVal,
                  onChanged: (v) => setState(() => radioVal = v),
                ),
                DuoRadio<String>(
                  label: 'Week',
                  value: 'week',
                  groupValue: radioVal,
                  onChanged: (v) => setState(() => radioVal = v),
                ),
              ],
            );
          },
        ),
      ),
    );

    expect(tester.getSize(find.byType(DuoToggle)).height, greaterThanOrEqualTo(48));
    expect(tester.getSize(find.byType(DuoCheckbox)).height, greaterThanOrEqualTo(48));
    expect(tester.getSize(find.byType(DuoRadio<String>).first).height,
        greaterThanOrEqualTo(48));

    await tester.tap(find.byType(DuoToggle));
    await tester.pumpAndSettle();
    expect(toggleVal, isTrue);

    await tester.tap(find.byType(DuoCheckbox));
    await tester.pumpAndSettle();
    expect(checkVal, isTrue);

    await tester.tap(find.byType(DuoCheckbox));
    await tester.pumpAndSettle();
    expect(checkVal, isNull);

    await tester.tap(find.text('Week'));
    await tester.pumpAndSettle();
    expect(radioVal, 'week');
  });

  testWidgets('DuoTextField and DuoSlider handle input, error, and slider changes',
      (tester) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    var sliderVal = 15.0;

    await tester.pumpWidget(
      _wrapWithTheme(
        StatefulBuilder(
          builder: (context, setState) {
            return Column(
              children: [
                DuoTextField(
                  label: 'Threshold',
                  controller: controller,
                  hintText: 'Enter minutes',
                  errorText: controller.text == 'bad' ? 'Invalid value' : null,
                  leadingIcon: LucideIcons.clock,
                  onChanged: (_) => setState(() {}),
                ),
                DuoSlider(
                  label: 'Duration',
                  value: sliderVal,
                  min: 5,
                  max: 60,
                  valueFormatter: (v) => '${v.round()} min',
                  onChanged: (v) => setState(() => sliderVal = v),
                ),
              ],
            );
          },
        ),
      ),
    );

    await tester.enterText(find.byType(TextField), 'bad');
    await tester.pumpAndSettle();
    expect(find.text('Invalid value'), findsOneWidget);

    expect(find.text('15 min'), findsAtLeastNWidgets(1));
    final sliderBox = find.byType(DuoSlider);
    await tester.drag(sliderBox, const Offset(100, 0));
    await tester.pumpAndSettle();
    expect(sliderVal, greaterThan(15.0));
  });

  testWidgets('Feedback widgets render empty, loading, error, alert, progress, and toast in dark mode',
      (tester) async {
    var retried = false;

    await tester.pumpWidget(
      _wrapWithTheme(
        Builder(
          builder: (context) => Column(
            children: [
              const DuoAlert(
                title: 'Heads up',
                message: 'Local-only mode active',
                variant: DuoAlertVariant.success,
              ),
              const SizedBox(height: 8),
              const DuoProgressBar(value: 0.65, semanticLabel: 'Daily limit'),
              const SizedBox(height: 8),
              const DuoProgressRing(value: 0.5, child: Text('50%')),
              const SizedBox(height: 8),
              const DuoSpinner(),
              const SizedBox(height: 8),
              DuoSkeleton.line(width: 160),
              const SizedBox(height: 8),
              DuoSkeleton.card(height: 60),
              const SizedBox(height: 8),
              const DuoStateBlock(
                variant: DuoStateBlockVariant.empty,
                title: 'No sessions yet',
                message: 'Open a supported app to start tracking.',
              ),
              const SizedBox(height: 8),
              DuoStateBlock(
                variant: DuoStateBlockVariant.error,
                title: 'Load failed',
                message: 'Could not read database.',
                actionLabel: 'Retry',
                onAction: () => retried = true,
              ),
              DuoButton(
                label: 'Show Toast',
                onPressed: () => DuoToast.show(
                  context,
                  message: 'Backup exported',
                  variant: DuoAlertVariant.info,
                ),
              ),
            ],
          ),
        ),
        brightness: Brightness.dark,
      ),
    );

    expect(find.text('Local-only mode active'), findsOneWidget);
    expect(find.text('No sessions yet'), findsOneWidget);
    expect(find.text('Load failed'), findsOneWidget);

    await tester.ensureVisible(find.text('RETRY'));
    await tester.tap(find.text('RETRY'));
    await tester.pump();
    expect(retried, isTrue);

    await tester.ensureVisible(find.text('SHOW TOAST'));
    await tester.tap(find.text('SHOW TOAST'));
    await tester.pump();
    expect(find.text('Backup exported'), findsOneWidget);
  });

  testWidgets('Display, navigation, and overlay widgets work and respect disableAnimations',
      (tester) async {
    var selectedTab = 0;
    var range = 'day';

    await tester.pumpWidget(
      _wrapWithTheme(
        StatefulBuilder(
          builder: (context, setState) {
            return Column(
              children: [
                const DuoCard(
                  variant: DuoCardVariant.green,
                  child: Text('Green Card'),
                ),
                const DuoMetricTile(
                  label: 'Feed Time',
                  value: '42m',
                  trendLabel: '+12%',
                  trendVariant: DuoChipVariant.danger,
                  icon: LucideIcons.flame,
                ),
                const Row(
                  children: [
                    DuoChip(label: 'Casual', variant: DuoChipVariant.info),
                    SizedBox(width: 8),
                    DuoBadge(label: '3'),
                  ],
                ),
                DuoListItem(
                  title: 'TikTok',
                  subtitle: 'Tracking active',
                  leadingIcon: LucideIcons.video,
                  showChevron: true,
                  onTap: () {},
                ),
                DuoDivider.labeled('Today'),
                DuoDivider.dashed(),
                DuoTabs(
                  tabs: const ['Overview', 'Sessions'],
                  selectedIndex: selectedTab,
                  onChanged: (i) => setState(() => selectedTab = i),
                ),
                DuoSegmentedControl<String>(
                  segments: const {'day': 'Day', 'week': 'Week', 'month': 'Month'},
                  selected: range,
                  onChanged: (v) => setState(() => range = v),
                ),
                const DuoTooltip(
                  message: 'Local-only storage',
                  child: Icon(LucideIcons.shieldCheck),
                ),
                DuoButton(
                  label: 'Open Modal',
                  onPressed: () => DuoModal.show<void>(
                    context,
                    title: 'Confirm Reset',
                    child: const Text('Clear all sessions?'),
                  ),
                ),
                DuoButton(
                  label: 'Open Sheet',
                  onPressed: () => DuoBottomSheet.show<void>(
                    context,
                    title: 'Settings',
                    child: const Text('Sheet body'),
                  ),
                ),
              ],
            );
          },
        ),
        disableAnimations: true,
      ),
    );

    await tester.tap(find.text('SESSIONS'));
    await tester.pump();
    expect(selectedTab, 1);

    await tester.tap(find.text('WEEK'));
    await tester.pump();
    expect(range, 'week');

    await tester.ensureVisible(find.text('OPEN MODAL'));
    await tester.tap(find.text('OPEN MODAL'));
    await tester.pumpAndSettle();
    expect(find.text('Confirm Reset'), findsOneWidget);
    await tester.tap(find.byTooltip('Close dialog'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('OPEN SHEET'));
    await tester.tap(find.text('OPEN SHEET'));
    await tester.pumpAndSettle();
    expect(find.text('Sheet body'), findsOneWidget);

    expect(
      DuoMotion.resolve(
        tester.element(find.byType(Scaffold)),
        DuoMotion.expressive,
      ),
      Duration.zero,
    );
  });

  testWidgets('Ported components render and animate cleanly (particles, streak, select, textarea, avatar, accordion, charts, bottom nav)',
      (tester) async {
    int streakCount = 5;
    String? selectedOption = 'a';
    int navIndex = 0;

    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(disableAnimations: false),
        child: MaterialApp(
          theme: DuoTheme.light(),
          builder: (context, child) => DuoParticleOverlay(
            child: child ?? const SizedBox.shrink(),
          ),
          home: StatefulBuilder(
            builder: (context, setState) {
              return Scaffold(
                body: SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      DuoStreakPill(
                        count: streakCount,
                        state: DuoStreakState.active,
                        tag: 'Hot',
                        onTap: () => setState(() => streakCount++),
                      ),
                      const SizedBox(height: 12),
                      const DuoAvatarGroup(
                        avatars: [
                          DuoAvatar(initials: 'A', size: DuoAvatarSize.sm),
                          DuoAvatar(
                            initials: 'B',
                            size: DuoAvatarSize.sm,
                            variant: DuoAvatarVariant.info,
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      const DuoTextArea(
                        label: 'Notes',
                        hintText: 'Write something',
                        maxLength: 50,
                      ),
                      const SizedBox(height: 12),
                      DuoSelect<String>(
                        label: 'Target',
                        value: selectedOption,
                        options: const [
                          DuoSelectOption(value: 'a', label: 'TikTok'),
                          DuoSelectOption(value: 'b', label: 'Instagram'),
                        ],
                        onChanged: (v) => setState(() => selectedOption = v),
                      ),
                      const SizedBox(height: 12),
                      const DuoAccordion(
                        items: [
                          DuoAccordionItem(
                            title: 'How does it work?',
                            body: '100% local tracking.',
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      const DuoAnimatedBarChart(
                        points: [
                          DuoBarSeriesPoint(
                            label: 'Mon',
                            primaryValue: 20,
                            secondaryValue: 10,
                          ),
                        ],
                        primaryColor: DuoPalette.blue500,
                        secondaryColor: DuoPalette.red500,
                      ),
                      const SizedBox(height: 12),
                      const DuoHeatmap(levels: [0, 1, 2, 3, 4, 2, 1]),
                    ],
                  ),
                ),
                bottomNavigationBar: DuoBottomNavBar(
                  currentIndex: navIndex,
                  onTap: (i) => setState(() => navIndex = i),
                  items: const [
                    DuoBottomNavItem(
                      label: 'Dashboard',
                      icon: LucideIcons.layoutDashboard,
                    ),
                    DuoBottomNavItem(
                      label: 'Play',
                      icon: LucideIcons.play,
                      isHighlighted: true,
                    ),
                    DuoBottomNavItem(
                      label: 'Settings',
                      icon: LucideIcons.settings,
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );

    await tester.pump(const Duration(milliseconds: 200));

    // Tap streak pill -> increments count and spawns flameBurst particles
    await tester.tap(find.byType(DuoStreakPill));
    await tester.pump(const Duration(milliseconds: 100));
    expect(streakCount, 6);

    // Tap accordion -> expands body
    await tester.ensureVisible(find.text('How does it work?'));
    await tester.tap(find.text('How does it work?'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('100% local tracking.'), findsOneWidget);

    // Tap bottom nav Settings tab (index 2)
    await tester.tap(find.text('Settings'));
    await tester.pump(const Duration(milliseconds: 200));
    expect(navIndex, 2);

    // DuoSlider tap-to-jump triggers smooth 500ms slide + settle bounce
    double jumpVal = 10;
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(disableAnimations: false),
        child: MaterialApp(
          theme: DuoTheme.light(),
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 300,
                child: StatefulBuilder(
                  builder: (context, setState) {
                    return DuoSlider(
                      label: 'Jump',
                      value: jumpVal,
                      min: 0,
                      max: 100,
                      onChanged: (v) => setState(() => jumpVal = v),
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tapAt(tester.getCenter(find.byType(DuoSlider)) + const Offset(80, 0));
    await tester.pump(const Duration(milliseconds: 250));
    await tester.pumpAndSettle();
    expect(jumpVal, greaterThan(50));
  });
}
