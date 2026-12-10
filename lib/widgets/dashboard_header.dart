import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../design_system/design_system.dart';
import '../providers/tracking_status_provider.dart';

class DashboardHeader extends StatelessWidget {
  const DashboardHeader({
    super.key,
    required this.trackingState,
    required this.trackingEnabled,
    required this.onRefresh,
    required this.onOpenSettings,
    required this.onOpenSetup,
  });

  final TrackingOverviewState trackingState;
  final bool trackingEnabled;
  final VoidCallback onRefresh;
  final VoidCallback onOpenSettings;
  final VoidCallback onOpenSetup;

  @override
  Widget build(BuildContext context) {
    final colors = context.duoColors;
    final permsReady = trackingState.permissions.isReady;

    final (statusLabel, statusVariant, statusIcon) = !permsReady
        ? ('Setup needed', DuoChipVariant.warning, LucideIcons.alertTriangle)
        : (trackingEnabled
            ? ('Tracking active', DuoChipVariant.success, LucideIcons.activity)
            : ('Tracking paused', DuoChipVariant.neutral, LucideIcons.pause));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Doomscroll Tracker',
                style: DuoTypography.h1.copyWith(color: colors.textPrimary),
              ),
            ),
            DuoIconButton(
              icon: LucideIcons.refreshCw,
              semanticLabel: 'Refresh dashboard',
              size: DuoButtonSize.sm,
              onPressed: onRefresh,
            ),
            const SizedBox(width: DuoSpacing.s2),
            DuoIconButton(
              icon: LucideIcons.settings,
              semanticLabel: 'Open settings',
              size: DuoButtonSize.sm,
              onPressed: onOpenSettings,
            ),
          ],
        ),
        const SizedBox(height: DuoSpacing.s2),
        Wrap(
          spacing: DuoSpacing.s2,
          runSpacing: DuoSpacing.s2,
          children: [
            GestureDetector(
              onTap: permsReady ? null : onOpenSetup,
              child: DuoChip(
                label: statusLabel,
                variant: statusVariant,
                icon: statusIcon,
              ),
            ),
            const DuoChip(
              label: 'Local-only',
              variant: DuoChipVariant.info,
              icon: LucideIcons.shieldCheck,
            ),
          ],
        ),
      ],
    );
  }
}
