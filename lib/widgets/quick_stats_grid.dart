import 'package:doomscroll_bindings/bindings.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../design_system/design_system.dart';
import 'formatters.dart';

class QuickStatsGrid extends StatelessWidget {
  const QuickStatsGrid({
    super.key,
    required this.summary,
  });

  final AnalyticsSummaryDto summary;

  @override
  Widget build(BuildContext context) {
    final colors = context.duoColors;
    final transitions = summary.totalEstimatedTransitions;
    final rate = summary.transitionsPerMinute;
    final hasLifetimeDoom = summary.lifetimeDoomscrollMs > BigInt.zero;

    const tilePadding = EdgeInsets.all(DuoSpacing.s3);

    return Column(
      children: [
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: DuoMetricTile(
                  label: 'Estimated Videos',
                  value: '$transitions',
                  numericTarget: transitions,
                  padding: tilePadding,
                  subtitle: '${rate.toStringAsFixed(1)}/min pace',
                  subtitleColor: colors.infoText,
                  icon: LucideIcons.play,
                  accentColor: colors.info,
                ),
              ),
              const SizedBox(width: DuoSpacing.s2),
              Expanded(
                child: DuoMetricTile(
                  label: 'Sessions',
                  value: '${summary.sessionCount}',
                  numericTarget: summary.sessionCount,
                  padding: tilePadding,
                  subtitle:
                      'Avg ${formatDurationMs(summary.averageSessionMs.toInt())}',
                  icon: LucideIcons.layers,
                  accentColor: colors.brandPrimary,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: DuoSpacing.s2),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: DuoMetricTile(
                  label: 'Longest Session',
                  value: formatDurationMs(summary.longestSessionMs.toInt()),
                  padding: tilePadding,
                  subtitle: 'Peak single session',
                  icon: LucideIcons.timer,
                  accentColor: colors.warningDeep,
                ),
              ),
              const SizedBox(width: DuoSpacing.s2),
              Expanded(
                child: DuoMetricTile(
                  label: 'Lifetime Damage',
                  value: formatDurationMs(summary.lifetimeFeedMs.toInt()),
                  padding: tilePadding,
                  subtitle:
                      '${formatDurationMs(summary.lifetimeDoomscrollMs.toInt())} doom',
                  subtitleColor:
                      hasLifetimeDoom ? colors.dangerText : colors.successText,
                  icon: LucideIcons.flame,
                  accentColor: colors.danger,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
