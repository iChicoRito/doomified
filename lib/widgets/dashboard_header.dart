import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../design_system/design_system.dart';
import '../providers/tracking_status_provider.dart';

class DashboardHeader extends StatelessWidget {
  const DashboardHeader({
    super.key,
    required this.userName,
    required this.streakDays,
    required this.trackingState,
    required this.trackingEnabled,
  });

  final String userName;
  final int streakDays;
  final TrackingOverviewState trackingState;
  final bool trackingEnabled;

  @override
  Widget build(BuildContext context) {
    final colors = context.duoColors;
    final permsReady = trackingState.permissions.isReady;
    final displayName = userName.trim().isEmpty ? 'Scroller' : userName.trim();
    final initial = displayName[0];

    final showPaused = permsReady && !trackingEnabled;

    final streakState = streakDays >= 7
        ? DuoStreakState.blazing
        : (streakDays > 0 ? DuoStreakState.active : DuoStreakState.inactive);

    return Row(
      children: [
        DuoAvatar(
          initials: initial,
          size: DuoAvatarSize.md,
          variant: DuoAvatarVariant.primary,
        ),
        const SizedBox(width: DuoSpacing.s3),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Hey, $displayName',
                overflow: TextOverflow.ellipsis,
                style: DuoTypography.h1.copyWith(
                  fontSize: 22,
                  color: colors.textPrimary,
                ),
              ),
              if (showPaused) ...[
                const SizedBox(height: 3),
                const DuoChip(
                  label: 'Tracking paused',
                  variant: DuoChipVariant.neutral,
                  size: DuoChipSize.sm,
                  icon: LucideIcons.pause,
                ),
              ],
            ],
          ),
        ),
        DuoStreakPill(
          count: streakDays,
          state: streakState,
          size: DuoStreakSize.sm,
        ),
      ],
    );
  }
}
