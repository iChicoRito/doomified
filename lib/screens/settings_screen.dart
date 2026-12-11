import 'package:doomscroll_bindings/bindings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../design_system/design_system.dart';
import '../providers/settings_provider.dart';
import '../providers/tracking_status_provider.dart';

/// Dedicated Settings tab with card-grouped sections, Profile Name editor,
/// cel-smoke toggles, blob-physics threshold sliders, and animated theme switcher.
class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  final TextEditingController _nameController = TextEditingController();
  final Future<PackageInfo> _packageInfo = PackageInfo.fromPlatform();
  String _lastSyncedName = '';
  bool _nameSavedSuccess = false;

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _saveName(SettingsNotifier notifier) async {
    await notifier.setUserName(_nameController.text);
    if (!mounted) return;
    setState(() => _nameSavedSuccess = true);
    DuoToast.show(
      context,
      message: 'Display name updated',
      variant: DuoAlertVariant.success,
    );
    Future<void>.delayed(const Duration(milliseconds: 1400), () {
      if (mounted) setState(() => _nameSavedSuccess = false);
    });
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

  @override
  Widget build(BuildContext context) {
    final colors = context.duoColors;
    final settingsState = ref.watch(settingsProvider);
    final trackingState = ref.watch(trackingStatusProvider);
    final notifier = ref.read(settingsProvider.notifier);
    final native = ref.read(nativeBridgeProvider);

    final settings = settingsState.settings;
    if (_lastSyncedName != settings.userName) {
      _lastSyncedName = settings.userName;
      _nameController.text = settings.userName;
    }

    final doomMinutes =
        (settings.thresholds.doomscrollMinDurationMs.toInt() / 60000)
            .clamp(5.0, 60.0);
    final doomTransitions =
        settings.thresholds.doomscrollMinTransitions.toDouble().clamp(5.0, 100.0);
    final extremeMinutes =
        (settings.thresholds.extremeMinDurationMs.toInt() / 60000)
            .clamp(30.0, 180.0);

    final initialChar =
        settings.userName.isNotEmpty ? settings.userName[0] : 'S';

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(DuoSpacing.s4),
          children: [
            DuoReveal(
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Settings',
                          style: DuoTypography.h1.copyWith(
                            color: colors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Customize tracking, thresholds & local storage',
                          style: DuoTypography.body.copyWith(
                            fontSize: 13.5,
                            color: colors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: DuoSpacing.s4),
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
            // 1. Profile Card
            DuoReveal(
              delay: const Duration(milliseconds: 40),
              child: DuoCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        DuoAvatar(
                          initials: initialChar,
                          size: DuoAvatarSize.md,
                          variant: DuoAvatarVariant.info,
                        ),
                        const SizedBox(width: DuoSpacing.s3),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'PROFILE',
                                style: DuoTypography.caption.copyWith(
                                  color: colors.textSecondary,
                                ),
                              ),
                              Text(
                                settings.userName,
                                style: DuoTypography.h2.copyWith(
                                  color: colors.textPrimary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: DuoSpacing.s4),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(
                          child: DuoTextField(
                            label: 'Display Name',
                            controller: _nameController,
                            hintText: 'Type your name or nickname',
                            maxLength: 32,
                            textInputAction: TextInputAction.done,
                            onSubmitted: (_) => _saveName(notifier),
                          ),
                        ),
                        const SizedBox(width: DuoSpacing.s3),
                        DuoButton(
                          label: _nameSavedSuccess ? 'Saved' : 'Save',
                          variant: DuoButtonVariant.primary,
                          size: DuoButtonSize.md,
                          isSuccess: _nameSavedSuccess,
                          onPressed: () => _saveName(notifier),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: DuoSpacing.s4),
            // 2. Tracking Controls Card
            DuoReveal(
              delay: const Duration(milliseconds: 80),
              child: DuoCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'TRACKING',
                      style: DuoTypography.caption.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: DuoSpacing.s2),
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
                          onChanged: (enabled) => notifier.setAppTrackingEnabled(
                            app.packageName,
                            enabled,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: DuoSpacing.s4),
            // 3. Doomscroll Thresholds Card
            DuoReveal(
              delay: const Duration(milliseconds: 120),
              child: DuoCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'DOOMSCROLL THRESHOLDS',
                      style: DuoTypography.caption.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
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
                            settings.thresholds.extremeMinDurationMs <
                                    nextDoomMs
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
                    const SizedBox(height: DuoSpacing.s3),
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
                    const SizedBox(height: DuoSpacing.s3),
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
                  ],
                ),
              ),
            ),
            const SizedBox(height: DuoSpacing.s4),
            // 4. Appearance Card
            DuoReveal(
              delay: const Duration(milliseconds: 160),
              child: DuoCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'APPEARANCE',
                      style: DuoTypography.caption.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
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
                  ],
                ),
              ),
            ),
            const SizedBox(height: DuoSpacing.s4),
            // 5. Permissions & Service Card
            DuoReveal(
              delay: const Duration(milliseconds: 200),
              child: DuoCard(
                padding: const EdgeInsets.symmetric(
                  horizontal: DuoSpacing.s2,
                  vertical: DuoSpacing.s3,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: DuoSpacing.s3,
                      ),
                      child: Text(
                        'PERMISSIONS & SERVICE',
                        style: DuoTypography.caption.copyWith(
                          color: colors.textSecondary,
                        ),
                      ),
                    ),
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
                      trailing: DuoChip(
                        label: trackingState.permissions.usageAccessGranted
                            ? 'Ready'
                            : 'Needed',
                        variant: trackingState.permissions.usageAccessGranted
                            ? DuoChipVariant.success
                            : DuoChipVariant.warning,
                        size: DuoChipSize.sm,
                      ),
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
                      leadingColor:
                          trackingState.permissions.accessibilityConnected
                              ? colors.success
                              : colors.warningDeep,
                      trailing: DuoChip(
                        label: trackingState.permissions.accessibilityConnected
                            ? 'Ready'
                            : 'Needed',
                        variant:
                            trackingState.permissions.accessibilityConnected
                                ? DuoChipVariant.success
                                : DuoChipVariant.warning,
                        size: DuoChipSize.sm,
                      ),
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
                  ],
                ),
              ),
            ),
            const SizedBox(height: DuoSpacing.s4),
            // 6. Local Backup & Danger Zone Card
            DuoReveal(
              delay: const Duration(milliseconds: 240),
              child: DuoCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'LOCAL BACKUP',
                      style: DuoTypography.caption.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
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
                    const SizedBox(height: DuoSpacing.s5),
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
            ),
            const SizedBox(height: DuoSpacing.s4),
            // 7. About Card
            DuoReveal(
              delay: const Duration(milliseconds: 280),
              child: DuoCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'ABOUT',
                      style: DuoTypography.caption.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: DuoSpacing.s3),
                    FutureBuilder<PackageInfo>(
                      future: _packageInfo,
                      builder: (context, snapshot) {
                        final info = snapshot.data;
                        return _AboutRow(
                          label: 'Version',
                          value: info == null
                              ? '—'
                              : '${info.version} (${info.buildNumber})',
                        );
                      },
                    ),
                    const SizedBox(height: DuoSpacing.s2),
                    const _AboutRow(
                      label: 'Developer',
                      value: 'Mark Adrianne Salunga',
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: DuoSpacing.s6),
          ],
        ),
      ),
    );
  }
}

class _AboutRow extends StatelessWidget {
  const _AboutRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final colors = context.duoColors;
    return Row(
      children: [
        Text(
          label,
          style: DuoTypography.body.copyWith(color: colors.textSecondary),
        ),
        const SizedBox(width: DuoSpacing.s3),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: DuoTypography.bodyBold.copyWith(color: colors.textPrimary),
          ),
        ),
      ],
    );
  }
}
