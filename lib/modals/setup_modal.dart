import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../design_system/design_system.dart';
import '../providers/tracking_status_provider.dart';

class SetupModal extends ConsumerWidget {
  const SetupModal({super.key});

  static Future<void> show(BuildContext context) {
    return DuoModal.show<void>(
      context,
      title: 'Local-Only Setup',
      child: const SetupModal(),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.duoColors;
    final trackingState = ref.watch(trackingStatusProvider);
    final perms = trackingState.permissions;
    final native = ref.read(nativeBridgeProvider);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const DuoAlert(
          variant: DuoAlertVariant.info,
          message:
              'All tracking stays 100% on-device. No internet permission, no accounts, and no text or video content is ever stored.',
        ),
        const SizedBox(height: DuoSpacing.s4),
        DuoListItem(
          title: 'Usage Access',
          subtitle: perms.usageAccessGranted
              ? 'Granted'
              : 'Tap below to allow foreground app checks',
          leadingIcon: LucideIcons.barChart2,
          leadingColor:
              perms.usageAccessGranted ? colors.success : colors.warningDeep,
          trailing: DuoChip(
            label: perms.usageAccessGranted ? 'Ready' : 'Needed',
            variant: perms.usageAccessGranted
                ? DuoChipVariant.success
                : DuoChipVariant.warning,
          ),
        ),
        DuoListItem(
          title: 'Accessibility Service',
          subtitle: perms.accessibilityConnected
              ? 'Enabled & connected'
              : 'Enable under Downloaded apps',
          leadingIcon: LucideIcons.eye,
          leadingColor:
              perms.accessibilityConnected ? colors.success : colors.warningDeep,
          trailing: DuoChip(
            label: perms.accessibilityConnected ? 'Ready' : 'Needed',
            variant: perms.accessibilityConnected
                ? DuoChipVariant.success
                : DuoChipVariant.warning,
          ),
        ),
        if (perms.restrictedSettingsHint) ...[
          const SizedBox(height: DuoSpacing.s2),
          const DuoAlert(
            variant: DuoAlertVariant.warning,
            title: 'Sideloaded APK Note',
            message:
                'If Accessibility is greyed out on Android 13+, open App Info -> 3-dot menu -> "Allow restricted settings" first.',
          ),
        ],
        const SizedBox(height: DuoSpacing.s4),
        DuoButton(
          label: 'Open Usage Access',
          variant: DuoButtonVariant.primary,
          expand: true,
          onPressed: native.openUsageAccessSettings,
        ),
        const SizedBox(height: DuoSpacing.s2),
        DuoButton(
          label: 'Open Accessibility',
          variant: DuoButtonVariant.info,
          expand: true,
          onPressed: native.openAccessibilitySettings,
        ),
        const SizedBox(height: DuoSpacing.s2),
        DuoButton(
          label: 'Open App Info',
          variant: DuoButtonVariant.ghost,
          expand: true,
          onPressed: native.openAppInfoSettings,
        ),
        const SizedBox(height: DuoSpacing.s3),
        DuoButton(
          label: perms.isReady ? 'Done' : 'Verify Permissions',
          variant: perms.isReady
              ? DuoButtonVariant.success
              : DuoButtonVariant.primary,
          expand: true,
          onPressed: () async {
            await ref.read(trackingStatusProvider.notifier).refresh();
            if (context.mounted &&
                ref.read(trackingStatusProvider).permissions.isReady) {
              Navigator.of(context).pop();
            }
          },
        ),
      ],
    );
  }
}
