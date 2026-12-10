import 'package:doomscroll_bindings/bindings.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../design_system/design_system.dart';
import 'formatters.dart';

class HeroStatCard extends StatelessWidget {
  const HeroStatCard({
    super.key,
    required this.summary,
  });

  final AnalyticsSummaryDto summary;

  @override
  Widget build(BuildContext context) {
    final colors = context.duoColors;
    final todayFeedMs = summary.dayOverDay.todayFeedMs.toInt();
    final todayDoomMs = summary.dayOverDay.todayDoomscrollMs.toInt();
    final deltaMs = summary.dayOverDay.feedDeltaMs;
    final deltaPct = summary.dayOverDay.feedDeltaPercent;

    final (deltaLabel, deltaVariant) = _formatDelta(deltaMs, deltaPct);

    return DuoCard(
      variant: DuoCardVariant.elevated,
      padding: const EdgeInsets.all(DuoSpacing.s5),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                LucideIcons.clock,
                size: DuoIconSize.sm,
                color: colors.textSecondary,
              ),
              const SizedBox(width: DuoSpacing.s2),
              Text(
                'TODAY\'S SHORT-VIDEO FEED TIME',
                style: DuoTypography.caption.copyWith(
                  color: colors.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: DuoSpacing.s2),
          Text(
            formatDurationMs(todayFeedMs),
            style: DuoTypography.display.copyWith(color: colors.textPrimary),
          ),
          const SizedBox(height: DuoSpacing.s3),
          Wrap(
            spacing: DuoSpacing.s2,
            runSpacing: DuoSpacing.s2,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              DuoChip(
                label: 'Classified Doomscrolling: ${formatDurationMs(todayDoomMs)}',
                variant: todayDoomMs > 0
                    ? DuoChipVariant.danger
                    : DuoChipVariant.success,
                icon: LucideIcons.flame,
              ),
              DuoChip(
                label: deltaLabel,
                variant: deltaVariant,
              ),
            ],
          ),
          if (summary.hasUncertainSessions) ...[
            const SizedBox(height: DuoSpacing.s4),
            const DuoAlert(
              variant: DuoAlertVariant.warning,
              title: 'Uncertain classification',
              message:
                  'Some sessions had unavailable scroll-transition counts and were not labeled as doomscrolling.',
            ),
          ],
        ],
      ),
    );
  }

  (String, DuoChipVariant) _formatDelta(int deltaMs, double? deltaPct) {
    if (deltaPct == null) {
      return ('No yesterday baseline', DuoChipVariant.neutral);
    }
    if (deltaMs == 0) {
      return ('Same as yesterday', DuoChipVariant.neutral);
    }
    final pctAbs = deltaPct.abs().round();
    if (deltaMs > 0) {
      return ('+$pctAbs% vs yesterday', DuoChipVariant.danger);
    }
    return ('-$pctAbs% vs yesterday', DuoChipVariant.success);
  }
}
