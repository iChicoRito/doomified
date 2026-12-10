import 'package:doomscroll_bindings/bindings.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../design_system/design_system.dart';
import 'formatters.dart';

class RecentSessionsSection extends StatelessWidget {
  const RecentSessionsSection({
    super.key,
    required this.sessions,
  });

  final List<SessionSummaryDto> sessions;

  @override
  Widget build(BuildContext context) {
    final colors = context.duoColors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Recent Sessions',
          style: DuoTypography.h2.copyWith(color: colors.textPrimary),
        ),
        const SizedBox(height: DuoSpacing.s3),
        if (sessions.isEmpty)
          const DuoStateBlock(
            variant: DuoStateBlockVariant.empty,
            title: 'No sessions recorded yet',
            message:
                'Short-video feed sessions will appear here automatically once you scroll TikTok, Instagram Reels, or Facebook Reels.',
          )
        else
          ...sessions.map((s) {
            final chipVariant = switch (s.classification) {
              'Extreme' || 'Doomscrolling' => DuoChipVariant.danger,
              'Casual' => DuoChipVariant.info,
              _ => DuoChipVariant.neutral,
            };
            final transitionsText = s.estimatedTransitions != null
                ? '${s.estimatedTransitions} videos'
                : 'Counts unavailable';
            final timeText = formatSessionTimestamp(s.startWallMs);

            return Padding(
              padding: const EdgeInsets.only(bottom: DuoSpacing.s3),
              child: DuoCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          LucideIcons.smartphone,
                          size: DuoIconSize.sm,
                          color: colors.textSecondary,
                        ),
                        const SizedBox(width: DuoSpacing.s2),
                        Expanded(
                          child: Text(
                            s.appName,
                            style: DuoTypography.bodyBold.copyWith(
                              color: colors.textPrimary,
                            ),
                          ),
                        ),
                        Text(
                          formatDurationMs(s.activeMs.toInt()),
                          style: DuoTypography.bodyBold.copyWith(
                            color: colors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: DuoSpacing.s2),
                    Wrap(
                      spacing: DuoSpacing.s2,
                      runSpacing: DuoSpacing.s2,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        DuoChip(
                          label: s.classification,
                          variant: chipVariant,
                        ),
                        if (s.isClassificationUncertain)
                          const DuoChip(
                            label: 'Uncertain',
                            variant: DuoChipVariant.warning,
                          ),
                        Text(
                          '$timeText · $transitionsText',
                          style: DuoTypography.body.copyWith(
                            fontSize: 13,
                            color: colors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          }),
      ],
    );
  }
}
