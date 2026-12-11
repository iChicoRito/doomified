import 'package:doomscroll_bindings/bindings.dart';
import 'package:flutter/material.dart';

import '../design_system/design_system.dart';
import '../widgets/doomified_mascot.dart';
import '../widgets/formatters.dart';

/// Milestone days get their own fixed message.
const _milestones = <int, (String, String)>{
  1: (
    'Day 1 on the books',
    'You looked at the numbers. That is the hard part.',
  ),
  7: (
    'One full week',
    'Seven days of honest numbers. You know your scroll better than most.',
  ),
  14: (
    'Two weeks strong',
    'Fourteen days of knowing, not guessing.',
  ),
  30: (
    'A whole month',
    'Thirty days of honest numbers. That is a real habit of noticing.',
  ),
};

/// `{n}` is replaced with the streak count. One is picked per day.
const _messages = <String>[
  'Noticing is the first step. {n} days in a row.',
  'The scroll is real, and now so are the numbers.',
  'No judgment, just data. {n} days of it.',
  'Another day, another honest count.',
  'You checked in again. {n} days and counting.',
  'Knowing your habit beats guessing it.',
  'Want to make tomorrow a lighter one?',
  'Your thumb has a story. You are reading it.',
  'Small check-ins add up. This is day {n}.',
  'Seeing it clearly is how change starts.',
];

/// Title and message for a streak on a given local day. The same day always
/// gets the same message; the next day gets a different one.
({String title, String message}) streakMessage(int streakDays, DateTime day) {
  if (streakDays <= 0) {
    return (
      title: 'No streak yet',
      message: 'Your streak starts on the first day Doomified counts your scroll.',
    );
  }
  final milestone = _milestones[streakDays];
  if (milestone != null) return (title: milestone.$1, message: milestone.$2);

  final dayIndex = DateTime.utc(day.year, day.month, day.day)
      .difference(DateTime.utc(2000))
      .inDays;
  final template = _messages[dayIndex % _messages.length];
  return (
    title: '$streakDays-day streak',
    message: template.replaceAll('{n}', '$streakDays'),
  );
}

/// Opens the full-screen streak page for [summary].
Future<void> openStreakScreen(
  BuildContext context,
  AnalyticsSummaryDto? summary,
) {
  final today = summary != null && summary.dailySeries.isNotEmpty
      ? summary.dailySeries.last
      : null;
  return Navigator.of(context).push(
    MaterialPageRoute<void>(
      fullscreenDialog: true,
      builder: (_) => StreakScreen(
        streakDays: computeStreakDays(summary),
        todayFeedMs: summary?.dayOverDay.todayFeedMs.toInt() ?? 0,
        todaySwipes: today?.estimatedTransitions ?? 0,
        day: DateTime.now(),
      ),
    ),
  );
}

class StreakScreen extends StatelessWidget {
  const StreakScreen({
    super.key,
    required this.streakDays,
    required this.todayFeedMs,
    required this.todaySwipes,
    required this.day,
  });

  final int streakDays;
  final int todayFeedMs;
  final int todaySwipes;
  final DateTime day;

  @override
  Widget build(BuildContext context) {
    final colors = context.duoColors;
    final copy = streakMessage(streakDays, day);
    final state = streakDays >= 7
        ? DuoStreakState.blazing
        : (streakDays > 0 ? DuoStreakState.active : DuoStreakState.inactive);

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(DuoSpacing.s6),
          child: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    children: [
                      const SizedBox(height: DuoSpacing.s4),
                      DoomifiedAnimatedMascot(
                        // Key: a new pose needs a new WebView page.
                        key: ValueKey(streakDays > 0),
                        pose: streakDays > 0
                            ? DoomifiedPose.streak
                            : DoomifiedPose.shock,
                        size: 240,
                      ),
                      const SizedBox(height: DuoSpacing.s4),
                      DuoStreakPill(
                        count: streakDays,
                        state: state,
                        size: DuoStreakSize.lg,
                      ),
                      const SizedBox(height: DuoSpacing.s5),
                      Text(
                        copy.title,
                        textAlign: TextAlign.center,
                        style: DuoTypography.display.copyWith(
                          fontSize: 32,
                          height: 1.12,
                          letterSpacing: -1.0,
                          color: colors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: DuoSpacing.s3),
                      Text(
                        copy.message,
                        textAlign: TextAlign.center,
                        style: DuoTypography.body.copyWith(
                          fontSize: 16,
                          height: 1.45,
                          color: colors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: DuoSpacing.s4),
                      Text(
                        'Today: ${formatDurationMs(todayFeedMs)} watched · '
                        '$todaySwipes swipes',
                        textAlign: TextAlign.center,
                        style: DuoTypography.bodyBold.copyWith(
                          fontSize: 14,
                          color: colors.textTertiary,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: DuoSpacing.s4),
              DuoButton(
                label: 'Got it',
                variant: DuoButtonVariant.primary,
                size: DuoButtonSize.lg,
                expand: true,
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
