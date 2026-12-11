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
    final doomRatio =
        todayFeedMs > 0 ? (todayDoomMs / todayFeedMs).clamp(0.0, 1.0) : 0.0;

    final (deltaLabel, deltaColor) = _formatDelta(deltaMs, deltaPct, colors);

    return DuoCard(
      variant: DuoCardVariant.elevated,
      padding: const EdgeInsets.all(DuoSpacing.s4),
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
              Expanded(
                child: Text(
                  'TIME SCROLLING TODAY',
                  style: DuoTypography.caption.copyWith(
                    fontSize: 10.5,
                    color: colors.textSecondary,
                  ),
                ),
              ),
              Text(
                deltaLabel,
                style: DuoTypography.bodyBold.copyWith(
                  fontSize: 12,
                  color: deltaColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: DuoSpacing.s2),
          Text(
            formatDurationMs(todayFeedMs),
            style: DuoTypography.display.copyWith(color: colors.textPrimary),
          ),
          const SizedBox(height: DuoSpacing.s2),
          DuoProgressBar(
            value: doomRatio,
            color: todayDoomMs > 0 ? colors.danger : colors.brandPrimary,
            deepColor:
                todayDoomMs > 0 ? colors.dangerDeep : colors.brandPrimaryDeep,
            height: 10,
            showShimmer: todayDoomMs > 0,
            semanticLabel: 'Doomscroll ratio',
          ),
          const SizedBox(height: DuoSpacing.s2),
          DuoChip(
            label: '${formatDurationMs(todayDoomMs)} of doomscrolling',
            variant:
                todayDoomMs > 0 ? DuoChipVariant.danger : DuoChipVariant.success,
            size: DuoChipSize.sm,
            icon: LucideIcons.flame,
          ),
          if (summary.hasUncertainSessions) ...[
            const SizedBox(height: DuoSpacing.s3),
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

  (String, Color) _formatDelta(int deltaMs, double? deltaPct, DuoColors colors) {
    if (deltaPct == null) {
      return ('No baseline', colors.textSecondary);
    }
    if (deltaMs == 0) {
      return ('0% vs yday', colors.textSecondary);
    }
    final pctAbs = deltaPct.abs().round();
    if (deltaMs > 0) {
      return ('+$pctAbs% vs yday', colors.dangerText);
    }
    return ('-$pctAbs% vs yday', colors.successText);
  }
}
