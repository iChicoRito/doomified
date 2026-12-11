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
        const SizedBox(height: DuoSpacing.s3),
        _SetupPermissionCard(
          title: 'Usage Access',
          subtitle: perms.usageAccessGranted
              ? 'Granted'
              : 'Allows foreground app checks',
          icon: LucideIcons.barChart2,
          ready: perms.usageAccessGranted,
          buttonLabel: 'Open Usage Access',
          buttonVariant: perms.usageAccessGranted
              ? DuoButtonVariant.ghost
              : DuoButtonVariant.primary,
          onPressed: native.openUsageAccessSettings,
        ),
        const SizedBox(height: DuoSpacing.s3),
        _SetupPermissionCard(
          title: 'Accessibility Service',
          subtitle: perms.accessibilityConnected
              ? 'Enabled & connected'
              : 'Enable under Downloaded apps',
          icon: LucideIcons.eye,
          ready: perms.accessibilityConnected,
          buttonLabel: 'Open Accessibility',
          buttonVariant: perms.accessibilityConnected
              ? DuoButtonVariant.ghost
              : DuoButtonVariant.info,
          onPressed: native.openAccessibilitySettings,
        ),
        if (perms.restrictedSettingsHint) ...[
          const SizedBox(height: DuoSpacing.s3),
          DuoCard(
            padding: const EdgeInsets.all(DuoSpacing.s3),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const DuoAlert(
                  variant: DuoAlertVariant.warning,
                  title: 'Sideloaded APK Note',
                  message:
                      'If Accessibility is greyed out on Android 13+, open App Info -> 3-dot menu -> "Allow restricted settings" first.',
                ),
                const SizedBox(height: DuoSpacing.s3),
                DuoButton(
                  label: 'Open App Info',
                  variant: DuoButtonVariant.ghost,
                  size: DuoButtonSize.sm,
                  expand: true,
                  onPressed: native.openAppInfoSettings,
                ),
              ],
            ),
          ),
        ] else ...[
          const SizedBox(height: DuoSpacing.s3),
          _SetupPermissionCard(
            title: 'App Info',
            subtitle: 'Allow restricted settings if Accessibility is locked',
            icon: LucideIcons.shieldAlert,
            ready: null,
            buttonLabel: 'Open App Info',
            buttonVariant: DuoButtonVariant.ghost,
            onPressed: native.openAppInfoSettings,
          ),
        ],
        const SizedBox(height: DuoSpacing.s4),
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

class _SetupPermissionCard extends StatelessWidget {
  const _SetupPermissionCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.ready,
    required this.buttonLabel,
    required this.buttonVariant,
    required this.onPressed,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final bool? ready;
  final String buttonLabel;
  final DuoButtonVariant buttonVariant;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = context.duoColors;
    final iconColor = ready == true
        ? colors.success
        : (ready == false ? colors.warningDeep : colors.info);

    return DuoCard(
      variant: ready == true ? DuoCardVariant.green : DuoCardVariant.standard,
      padding: const EdgeInsets.all(DuoSpacing.s3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: iconColor.withValues(alpha: 0.14),
                  borderRadius: DuoRadius.borderSm,
                ),
                child: Icon(icon, size: DuoIconSize.md, color: iconColor),
              ),
              const SizedBox(width: DuoSpacing.s3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: DuoTypography.bodyBold.copyWith(
                        color: colors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: DuoTypography.body.copyWith(
                        fontSize: 12.5,
                        color: colors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              if (ready != null) ...[
                const SizedBox(width: DuoSpacing.s2),
                DuoChip(
                  label: ready! ? 'Ready' : 'Needed',
                  variant:
                      ready! ? DuoChipVariant.success : DuoChipVariant.warning,
                  size: DuoChipSize.sm,
                ),
              ],
            ],
          ),
          const SizedBox(height: DuoSpacing.s3),
          DuoButton(
            label: buttonLabel,
            variant: buttonVariant,
            size: DuoButtonSize.sm,
            expand: true,
            onPressed: onPressed,
          ),
        ],
      ),
    );
  }
}
