import 'package:doomscroll_bindings/bindings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../design_system/design_system.dart';
import '../providers/settings_provider.dart';
import '../providers/tracking_status_provider.dart';

class SettingsSheet extends ConsumerWidget {
  const SettingsSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.duoColors;
    final settingsState = ref.watch(settingsProvider);
    final trackingState = ref.watch(trackingStatusProvider);
    final notifier = ref.read(settingsProvider.notifier);
    final native = ref.read(nativeBridgeProvider);

    final settings = settingsState.settings;
    final doomMinutes =
        (settings.thresholds.doomscrollMinDurationMs.toInt() / 60000).clamp(5.0, 60.0);
    final doomTransitions =
        settings.thresholds.doomscrollMinTransitions.toDouble().clamp(5.0, 100.0);
    final extremeMinutes =
        (settings.thresholds.extremeMinDurationMs.toInt() / 60000).clamp(30.0, 180.0);

    final maxHeight = MediaQuery.sizeOf(context).height * 0.78;

    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: maxHeight),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (settingsState.feedbackMessage != null) ...[
              DuoAlert(
                variant: settingsState.feedbackIsError
                    ? DuoAlertVariant.error
                    : DuoAlertVariant.success,
                message: settingsState.feedbackMessage!,
                onDismiss: notifier.clearFeedback,
              ),
              const SizedBox(height: DuoSpacing.s4),
            ],
            DuoToggle(
              label: 'Master Tracking',
              value: settings.trackingEnabled,
              onChanged: notifier.setTrackingEnabled,
            ),
            const SizedBox(height: DuoSpacing.s3),
            DuoDivider.labeled('Tracked Apps'),
            const SizedBox(height: DuoSpacing.s2),
            ...settings.apps.map(
              (app) => Padding(
                padding: const EdgeInsets.only(bottom: DuoSpacing.s1),
                child: DuoToggle(
                  label: app.displayName,
                  value: app.trackingEnabled,
                  onChanged: (enabled) =>
                      notifier.setAppTrackingEnabled(app.packageName, enabled),
                ),
              ),
            ),
            const SizedBox(height: DuoSpacing.s3),
            DuoDivider.labeled('Doomscroll Thresholds'),
            const SizedBox(height: DuoSpacing.s3),
            DuoSlider(
              label: 'Doomscroll Duration',
              value: doomMinutes,
              min: 5,
              max: 60,
              divisions: 11,
              valueFormatter: (v) => '${v.round()} min',
              onChanged: (v) {
                final nextDoomMs = BigInt.from(v.round() * 60000);
                final nextExtremeMs =
                    settings.thresholds.extremeMinDurationMs < nextDoomMs
                        ? nextDoomMs
                        : settings.thresholds.extremeMinDurationMs;
                notifier.setThresholds(
                  ClassifierThresholdsDto(
                    doomscrollMinDurationMs: nextDoomMs,
                    doomscrollMinTransitions:
                        settings.thresholds.doomscrollMinTransitions,
                    extremeMinDurationMs: nextExtremeMs,
                  ),
                );
              },
            ),
            const SizedBox(height: DuoSpacing.s2),
            DuoSlider(
              label: 'Video Transitions',
              value: doomTransitions,
              min: 5,
              max: 100,
              divisions: 19,
              valueFormatter: (v) => '${v.round()} videos',
              onChanged: (v) {
                notifier.setThresholds(
                  ClassifierThresholdsDto(
                    doomscrollMinDurationMs:
                        settings.thresholds.doomscrollMinDurationMs,
                    doomscrollMinTransitions: v.round(),
                    extremeMinDurationMs:
                        settings.thresholds.extremeMinDurationMs,
                  ),
                );
              },
            ),
            const SizedBox(height: DuoSpacing.s2),
            DuoSlider(
              label: 'Extreme Threshold',
              value: extremeMinutes,
              min: 30,
              max: 180,
              divisions: 15,
              valueFormatter: (v) => '${v.round()} min',
              onChanged: (v) {
                final nextExtremeMs = BigInt.from(v.round() * 60000);
                notifier.setThresholds(
                  ClassifierThresholdsDto(
                    doomscrollMinDurationMs:
                        settings.thresholds.doomscrollMinDurationMs,
                    doomscrollMinTransitions:
                        settings.thresholds.doomscrollMinTransitions,
                    extremeMinDurationMs: nextExtremeMs <
                            settings.thresholds.doomscrollMinDurationMs
                        ? settings.thresholds.doomscrollMinDurationMs
                        : nextExtremeMs,
                  ),
                );
              },
            ),
            const SizedBox(height: DuoSpacing.s3),
            DuoDivider.labeled('Appearance'),
            const SizedBox(height: DuoSpacing.s3),
            DuoSegmentedControl<String>(
              segments: const {
                'system': 'System',
                'light': 'Light',
                'dark': 'Dark',
              },
              selected: settings.themePreference,
              onChanged: notifier.setThemePreference,
            ),
            const SizedBox(height: DuoSpacing.s4),
            DuoDivider.labeled('Permissions & Service'),
            const SizedBox(height: DuoSpacing.s2),
            DuoListItem(
              title: 'Usage Access',
              subtitle: trackingState.permissions.usageAccessGranted
                  ? 'Granted'
                  : 'Required for foreground reconciliation',
              leadingIcon: LucideIcons.barChart2,
              leadingColor: trackingState.permissions.usageAccessGranted
                  ? colors.success
                  : colors.warningDeep,
              showChevron: true,
              onTap: native.openUsageAccessSettings,
            ),
            DuoListItem(
              title: 'Accessibility Service',
              subtitle: trackingState.permissions.accessibilityConnected
                  ? 'Enabled & connected'
                  : (trackingState.permissions.accessibilityEnabled
                      ? 'Enabled, awaiting connection'
                      : 'Disabled'),
              leadingIcon: LucideIcons.eye,
              leadingColor: trackingState.permissions.accessibilityConnected
                  ? colors.success
                  : colors.warningDeep,
              showChevron: true,
              onTap: native.openAccessibilitySettings,
            ),
            DuoListItem(
              title: 'App Info (Restricted Settings)',
              subtitle: 'Allow restricted settings for sideloaded APKs',
              leadingIcon: LucideIcons.shieldAlert,
              leadingColor: colors.info,
              showChevron: true,
              onTap: native.openAppInfoSettings,
            ),
            const SizedBox(height: DuoSpacing.s4),
            DuoDivider.labeled('Local Backup'),
            const SizedBox(height: DuoSpacing.s3),
            Row(
              children: [
                Expanded(
                  child: DuoButton(
                    label: 'Export',
                    variant: DuoButtonVariant.info,
                    icon: LucideIcons.download,
                    isLoading: settingsState.isBusy,
                    onPressed: notifier.exportBackup,
                  ),
                ),
                const SizedBox(width: DuoSpacing.s3),
                Expanded(
                  child: DuoButton(
                    label: 'Restore',
                    variant: DuoButtonVariant.ghost,
                    icon: LucideIcons.upload,
                    isLoading: settingsState.isBusy,
                    onPressed: notifier.importBackup,
                  ),
                ),
              ],
            ),
            const SizedBox(height: DuoSpacing.s4),
            DuoDivider.labeled('Danger Zone'),
            const SizedBox(height: DuoSpacing.s3),
            DuoButton(
              label: 'Reset All Data',
              variant: DuoButtonVariant.danger,
              icon: LucideIcons.trash2,
              expand: true,
              isLoading: settingsState.isBusy,
              onPressed: () => _confirmReset(context, notifier),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmReset(
    BuildContext context,
    SettingsNotifier notifier,
  ) async {
    final confirmed = await DuoModal.show<bool>(
      context,
      title: 'Reset All Tracking Data?',
      child: const Text(
        'This permanently deletes all recorded sessions, scroll events, and daily stats. Your app definitions and settings will be preserved.',
      ),
      actions: [
        DuoButton(
          label: 'Cancel',
          variant: DuoButtonVariant.ghost,
          size: DuoButtonSize.sm,
          onPressed: () => Navigator.of(context).pop(false),
        ),
        DuoButton(
          label: 'Delete Data',
          variant: DuoButtonVariant.danger,
          size: DuoButtonSize.sm,
          onPressed: () => Navigator.of(context).pop(true),
        ),
      ],
    );

    if (confirmed == true) {
      await notifier.resetAllData();
    }
  }
}
