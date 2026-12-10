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

    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: DuoMetricTile(
                label: 'Estimated Videos',
                value: '$transitions',
                trendLabel: '${rate.toStringAsFixed(1)}/min',
                trendVariant: DuoChipVariant.info,
                icon: LucideIcons.play,
                accentColor: colors.info,
              ),
            ),
            const SizedBox(width: DuoSpacing.s3),
            Expanded(
              child: DuoMetricTile(
                label: 'Sessions',
                value: '${summary.sessionCount}',
                trendLabel: 'Avg ${formatDurationMs(summary.averageSessionMs.toInt())}',
                trendVariant: DuoChipVariant.neutral,
                icon: LucideIcons.layers,
                accentColor: colors.brandPrimary,
              ),
            ),
          ],
        ),
        const SizedBox(height: DuoSpacing.s3),
        Row(
          children: [
            Expanded(
              child: DuoMetricTile(
                label: 'Longest Session',
                value: formatDurationMs(summary.longestSessionMs.toInt()),
                icon: LucideIcons.timer,
                accentColor: colors.warningDeep,
              ),
            ),
            const SizedBox(width: DuoSpacing.s3),
            Expanded(
              child: DuoMetricTile(
                label: 'Lifetime Damage',
                value: formatDurationMs(summary.lifetimeFeedMs.toInt()),
                trendLabel:
                    '${formatDurationMs(summary.lifetimeDoomscrollMs.toInt())} doom',
                trendVariant: summary.lifetimeDoomscrollMs > BigInt.zero
                    ? DuoChipVariant.danger
                    : DuoChipVariant.success,
                icon: LucideIcons.flame,
                accentColor: colors.danger,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
