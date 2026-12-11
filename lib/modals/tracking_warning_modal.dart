import 'package:doomscroll_bindings/bindings.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../design_system/design_system.dart';
import '../services/native_bridge.dart';

enum TrackingWarningChoice { finishSetup, turnOnTracking, openAnyway }

/// Why tracking will not record [appName] right now. Empty means ready.
/// Apps are matched by display name because TikTok may be a regional package.
List<String> trackingIssues({
  required PermissionStatus permissions,
  required AppSettingsDto settings,
  required String appName,
}) {
  final appOff = settings.apps.any(
    (a) => a.displayName == appName && !a.trackingEnabled,
  );
  return [
    if (!permissions.usageAccessGranted) 'Usage Access is not granted.',
    if (!permissions.accessibilityConnected)
      'The Doomified accessibility service is not on.',
    if (!settings.trackingEnabled) 'Tracking is paused in Settings.',
    if (appOff) '$appName tracking is turned off in Settings.',
  ];
}

class TrackingWarningModal {
  /// Shows the warning. [needsSetup] means a permission is missing, which only
  /// the Setup screen can fix; otherwise the fix is turning tracking back on.
  static Future<TrackingWarningChoice?> show(
    BuildContext context, {
    required String appName,
    required List<String> issues,
    required bool needsSetup,
  }) {
    final colors = context.duoColors;
    return DuoModal.show<TrackingWarningChoice>(
      context,
      title: 'Tracking is not ready',
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DuoAlert(
            variant: DuoAlertVariant.warning,
            message:
                'If you open $appName now, this session will not be counted.',
          ),
          const SizedBox(height: DuoSpacing.s3),
          for (final issue in issues)
            Padding(
              padding: const EdgeInsets.only(bottom: DuoSpacing.s2),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    LucideIcons.alertCircle,
                    size: 18,
                    color: colors.warning,
                  ),
                  const SizedBox(width: DuoSpacing.s2),
                  Expanded(
                    child: Text(
                      issue,
                      style: DuoTypography.body.copyWith(
                        color: colors.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
      actions: [
        DuoButton(
          label: 'Open Anyway',
          variant: DuoButtonVariant.ghost,
          size: DuoButtonSize.sm,
          onPressed: () =>
              Navigator.of(context).pop(TrackingWarningChoice.openAnyway),
        ),
        DuoButton(
          label: needsSetup ? 'Finish Setup' : 'Turn On Tracking',
          variant: DuoButtonVariant.primary,
          size: DuoButtonSize.sm,
          onPressed: () => Navigator.of(context).pop(
            needsSetup
                ? TrackingWarningChoice.finishSetup
                : TrackingWarningChoice.turnOnTracking,
          ),
        ),
      ],
    );
  }
}
