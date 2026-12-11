import 'dart:io';

import 'package:doomscroll_bindings/bindings.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'dashboard_provider.dart';
import 'tracking_status_provider.dart';

class SettingsState {
  const SettingsState({
    required this.settings,
    this.hasLoaded = false,
    this.isLoading = false,
    this.isBusy = false,
    this.feedbackMessage,
    this.feedbackIsError = false,
  });

  factory SettingsState.initial() {
    return SettingsState(
      settings: AppSettingsDto(
        trackingEnabled: true,
        themePreference: 'system',
        userName: 'Scroller',
        onboardingCompleted: false,
        thresholds: ClassifierThresholdsDto(
          doomscrollMinDurationMs: BigInt.from(15 * 60 * 1000),
          doomscrollMinTransitions: 20,
          extremeMinDurationMs: BigInt.from(60 * 60 * 1000),
        ),
        apps: const [
          AppPreferenceDto(
            packageName: 'com.zhiliaoapp.musically',
            displayName: 'TikTok',
            trackingEnabled: true,
          ),
          AppPreferenceDto(
            packageName: 'com.instagram.android',
            displayName: 'Instagram',
            trackingEnabled: true,
          ),
          AppPreferenceDto(
            packageName: 'com.facebook.katana',
            displayName: 'Facebook',
            trackingEnabled: true,
          ),
        ],
      ),
    );
  }

  final AppSettingsDto settings;
  final bool hasLoaded;
  final bool isLoading;
  final bool isBusy;
  final String? feedbackMessage;
  final bool feedbackIsError;

  SettingsState copyWith({
    AppSettingsDto? settings,
    bool? hasLoaded,
    bool? isLoading,
    bool? isBusy,
    String? feedbackMessage,
    bool? feedbackIsError,
    bool clearFeedback = false,
  }) {
    return SettingsState(
      settings: settings ?? this.settings,
      hasLoaded: hasLoaded ?? this.hasLoaded,
      isLoading: isLoading ?? this.isLoading,
      isBusy: isBusy ?? this.isBusy,
      feedbackMessage:
          clearFeedback ? null : (feedbackMessage ?? this.feedbackMessage),
      feedbackIsError:
          clearFeedback ? false : (feedbackIsError ?? this.feedbackIsError),
    );
  }
}

class SettingsNotifier extends Notifier<SettingsState> {
  @override
  SettingsState build() {
    return SettingsState.initial();
  }

  void clearFeedback() {
    state = state.copyWith(clearFeedback: true);
  }

  Future<void> load() async {
    state = state.copyWith(isLoading: true);
    final native = ref.read(nativeBridgeProvider);
    final rust = ref.read(rustCoreServiceProvider);
    try {
      if (await rust.ensureInitialized(native)) {
        final loaded = await rust.getAppSettings();
        state = state.copyWith(
          settings: loaded,
          hasLoaded: true,
          isLoading: false,
        );
      } else {
        state = state.copyWith(hasLoaded: true, isLoading: false);
      }
    } catch (e) {
      state = state.copyWith(
        hasLoaded: true,
        isLoading: false,
        feedbackMessage: e.toString(),
        feedbackIsError: true,
      );
    }
  }

  AppSettingsDto _copySettings(
    AppSettingsDto base, {
    bool? trackingEnabled,
    String? themePreference,
    String? userName,
    bool? onboardingCompleted,
    ClassifierThresholdsDto? thresholds,
    List<AppPreferenceDto>? apps,
  }) {
    return AppSettingsDto(
      trackingEnabled: trackingEnabled ?? base.trackingEnabled,
      themePreference: themePreference ?? base.themePreference,
      userName: userName ?? base.userName,
      onboardingCompleted: onboardingCompleted ?? base.onboardingCompleted,
      thresholds: thresholds ?? base.thresholds,
      apps: apps ?? base.apps,
    );
  }

  Future<void> setTrackingEnabled(bool enabled) async {
    final prev = state.settings;
    state = state.copyWith(
      settings: _copySettings(prev, trackingEnabled: enabled),
      clearFeedback: true,
    );
    try {
      await ref.read(rustCoreServiceProvider).setTrackingEnabled(enabled);
      await ref.read(trackingStatusProvider.notifier).refresh();
    } catch (e) {
      state = state.copyWith(
        settings: prev,
        feedbackMessage: e.toString(),
        feedbackIsError: true,
      );
    }
  }

  Future<void> setAppTrackingEnabled(String packageName, bool enabled) async {
    final prev = state.settings;
    final nextApps = prev.apps
        .map((a) => a.packageName == packageName
            ? AppPreferenceDto(
                packageName: a.packageName,
                displayName: a.displayName,
                trackingEnabled: enabled,
              )
            : a)
        .toList();
    state = state.copyWith(
      settings: _copySettings(prev, apps: nextApps),
      clearFeedback: true,
    );
    try {
      await ref
          .read(rustCoreServiceProvider)
          .setAppTrackingEnabled(packageName, enabled);
    } catch (e) {
      state = state.copyWith(
        settings: prev,
        feedbackMessage: e.toString(),
        feedbackIsError: true,
      );
    }
  }

  Future<void> setThresholds(ClassifierThresholdsDto thresholds) async {
    final prev = state.settings;
    state = state.copyWith(
      settings: _copySettings(prev, thresholds: thresholds),
      clearFeedback: true,
    );
    try {
      await ref
          .read(rustCoreServiceProvider)
          .setClassifierThresholds(thresholds);
    } catch (e) {
      state = state.copyWith(
        settings: prev,
        feedbackMessage: e.toString(),
        feedbackIsError: true,
      );
    }
  }

  Future<void> setThemePreference(String theme) async {
    final prev = state.settings;
    state = state.copyWith(
      settings: _copySettings(prev, themePreference: theme),
      clearFeedback: true,
    );
    try {
      await ref.read(rustCoreServiceProvider).setThemePreference(theme);
    } catch (e) {
      state = state.copyWith(
        settings: prev,
        feedbackMessage: e.toString(),
        feedbackIsError: true,
      );
    }
  }

  Future<void> setUserName(String name) async {
    final prev = state.settings;
    final trimmed = name.trim();
    final optimistic = trimmed.isEmpty ? 'Scroller' : trimmed;
    state = state.copyWith(
      settings: _copySettings(prev, userName: optimistic),
      clearFeedback: true,
    );
    try {
      final saved = await ref.read(rustCoreServiceProvider).setUserName(name);
      state = state.copyWith(
        settings: _copySettings(state.settings, userName: saved),
      );
    } catch (e) {
      state = state.copyWith(
        settings: prev,
        feedbackMessage: e.toString(),
        feedbackIsError: true,
      );
    }
  }

  Future<void> setOnboardingCompleted(bool completed) async {
    final prev = state.settings;
    state = state.copyWith(
      settings: _copySettings(prev, onboardingCompleted: completed),
      clearFeedback: true,
    );
    try {
      await ref
          .read(rustCoreServiceProvider)
          .setOnboardingCompleted(completed);
    } catch (e) {
      state = state.copyWith(
        settings: prev,
        feedbackMessage: e.toString(),
        feedbackIsError: true,
      );
    }
  }

  Future<void> exportBackup() async {
    state = state.copyWith(isBusy: true, clearFeedback: true);
    try {
      final path = await _resolveBackupPath();
      final count =
          await ref.read(rustCoreServiceProvider).exportBackupToFile(path);
      state = state.copyWith(
        isBusy: false,
        feedbackMessage: 'Backup exported ($count sessions) to $path',
        feedbackIsError: false,
      );
    } catch (e) {
      state = state.copyWith(
        isBusy: false,
        feedbackMessage: 'Export failed: $e',
        feedbackIsError: true,
      );
    }
  }

  Future<void> importBackup() async {
    state = state.copyWith(isBusy: true, clearFeedback: true);
    try {
      final path = await _resolveBackupPath();
      final tz = DateTime.now().timeZoneOffset.inMinutes;
      final res = await ref
          .read(rustCoreServiceProvider)
          .importBackupFromFile(path, tz);
      await load();
      await ref.read(dashboardProvider.notifier).refresh();
      state = state.copyWith(
        isBusy: false,
        feedbackMessage:
            'Backup restored (${res.sessionsImported} sessions imported)',
        feedbackIsError: false,
      );
    } catch (e) {
      state = state.copyWith(
        isBusy: false,
        feedbackMessage: 'Restore failed: $e',
        feedbackIsError: true,
      );
    }
  }

  Future<void> resetAllData() async {
    state = state.copyWith(isBusy: true, clearFeedback: true);
    try {
      final res = await ref
          .read(rustCoreServiceProvider)
          .resetAllTrackingData(confirm: true);
      await ref.read(dashboardProvider.notifier).refresh();
      await ref.read(trackingStatusProvider.notifier).refresh();
      state = state.copyWith(
        isBusy: false,
        feedbackMessage:
            'Cleared ${res.sessionsDeleted} sessions. Settings preserved.',
        feedbackIsError: false,
      );
    } catch (e) {
      state = state.copyWith(
        isBusy: false,
        feedbackMessage: 'Reset failed: $e',
        feedbackIsError: true,
      );
    }
  }

  Future<String> _resolveBackupPath() async {
    final nativePath =
        await ref.read(nativeBridgeProvider).getDefaultBackupPath();
    if (nativePath != null && nativePath.isNotEmpty) {
      return nativePath;
    }
    return '${Directory.systemTemp.path}${Platform.pathSeparator}doomscroll_backup.json';
  }
}

final settingsProvider =
    NotifierProvider<SettingsNotifier, SettingsState>(
  SettingsNotifier.new,
);
