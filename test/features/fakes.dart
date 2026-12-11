import 'package:doomscroll_bindings/bindings.dart';
import 'package:doomscroll_tracker/services/native_bridge.dart';
import 'package:doomscroll_tracker/services/rust_core_service.dart';
import 'package:doomscroll_tracker/widgets/formatters.dart';

class FakeNativeBridge implements NativeBridge {
  PermissionStatus permissionStatus = const PermissionStatus(
    usageAccessGranted: true,
    accessibilityEnabled: true,
    accessibilityConnected: true,
    restrictedSettingsHint: false,
  );

  List<InstalledAppInfo> installedApps = const [
    InstalledAppInfo(
      packageName: 'com.zhiliaoapp.musically',
      resolvedPackageName: 'com.zhiliaoapp.musically',
      displayName: 'TikTok',
      installed: true,
    ),
    InstalledAppInfo(
      packageName: 'com.instagram.android',
      resolvedPackageName: 'com.instagram.android',
      displayName: 'Instagram',
      installed: true,
    ),
    InstalledAppInfo(
      packageName: 'com.facebook.katana',
      displayName: 'Facebook',
      installed: false,
    ),
  ];

  LaunchResult launchResult = const LaunchResult(launched: true);
  final List<String> launchedPackages = [];
  int openedUsageCount = 0;
  int openedAccessibilityCount = 0;
  int openedAppInfoCount = 0;

  @override
  Future<PermissionStatus> getPermissionStatus() async => permissionStatus;

  @override
  Future<bool> openUsageAccessSettings() async {
    openedUsageCount++;
    return true;
  }

  @override
  Future<bool> openAccessibilitySettings() async {
    openedAccessibilityCount++;
    return true;
  }

  @override
  Future<bool> openAppInfoSettings() async {
    openedAppInfoCount++;
    return true;
  }

  @override
  Future<List<InstalledAppInfo>> getInstalledApps() async => installedApps;

  @override
  Future<LaunchResult> launchApp(String packageName) async {
    launchedPackages.add(packageName);
    return launchResult;
  }

  @override
  Future<String?> getDatabasePath() async => '/tmp/test_doomscroll.db';

  @override
  Future<String?> getDefaultBackupPath() async => '/tmp/test_backup.json';
}

class FakeRustCoreService implements RustCoreService {
  bool ready = true;
  bool hasUncertain = false;
  bool populated = false;
  bool instagramLeads = false;
  String? importError;
  int resetCallCount = 0;
  final List<String> queriedRanges = [];

  AppSettingsDto settings = AppSettingsDto(
    trackingEnabled: true,
    themePreference: 'system',
    userName: 'Scroller',
    onboardingCompleted: true,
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
  );

  @override
  Future<bool> ensureInitialized(NativeBridge nativeBridge) async => ready;

  @override
  Future<TrackingStatusDto> getTrackingStatus() async {
    return TrackingStatusDto(
      trackingEnabled: settings.trackingEnabled,
      eventsIngested: populated ? BigInt.from(120) : BigInt.zero,
      hasActiveSession: false,
      activeSession: null,
      completedSessionCount: populated ? 2 : 0,
      totalFeedMs: populated ? BigInt.from(25 * 60 * 1000) : BigInt.zero,
      totalDoomscrollMs:
          populated ? BigInt.from(18 * 60 * 1000) : BigInt.zero,
      totalEstimatedTransitions: populated ? 36 : 0,
    );
  }

  @override
  Future<AnalyticsSummaryDto> getAnalyticsSummary({
    required String range,
    required int nowWallMs,
    required int tzOffsetMinutes,
  }) async {
    queriedRanges.add(range);
    if (!populated) {
      return AnalyticsSummaryDto(
        range: range,
        startDate: '2026-12-10',
        endDate: '2026-12-10',
        totalFeedMs: BigInt.zero,
        totalDoomscrollMs: BigInt.zero,
        sessionCount: 0,
        longestSessionMs: BigInt.zero,
        averageSessionMs: BigInt.zero,
        totalEstimatedTransitions: 0,
        transitionsPerMinute: 0,
        hasUncertainSessions: hasUncertain,
        perApp: const [],
        dailySeries: const [],
        dayOverDay: DayOverDayComparisonDto(
          todayFeedMs: BigInt.zero,
          yesterdayFeedMs: BigInt.zero,
          feedDeltaMs: 0,
          feedDeltaPercent: null,
          todayDoomscrollMs: BigInt.zero,
          yesterdayDoomscrollMs: BigInt.zero,
          doomscrollDeltaMs: 0,
        ),
        lifetimeFeedMs: BigInt.zero,
        lifetimeDoomscrollMs: BigInt.zero,
      );
    }

    final multiplier = range == 'week' ? 3 : (range == 'month' ? 5 : 1);
    final feedMs = BigInt.from(25 * 60 * 1000 * multiplier);
    final doomMs = BigInt.from(18 * 60 * 1000 * multiplier);

    return AnalyticsSummaryDto(
      range: range,
      startDate: '2026-12-04',
      endDate: '2026-12-10',
      totalFeedMs: feedMs,
      totalDoomscrollMs: doomMs,
      sessionCount: 2 * multiplier,
      longestSessionMs: BigInt.from(18 * 60 * 1000),
      averageSessionMs: BigInt.from(12 * 60 * 1000),
      totalEstimatedTransitions: 36 * multiplier,
      transitionsPerMinute: 1.44,
      hasUncertainSessions: hasUncertain,
      perApp: instagramLeads
          ? [
              AppBreakdownDto(
                packageName: 'com.instagram.android',
                displayName: 'Instagram',
                feedMs: BigInt.from(22 * 60 * 1000 * multiplier),
                doomscrollMs: doomMs,
                sessionCount: multiplier,
                estimatedTransitions: 42 * multiplier,
              ),
              AppBreakdownDto(
                packageName: 'com.zhiliaoapp.musically',
                displayName: 'TikTok',
                feedMs: BigInt.from(8 * 60 * 1000 * multiplier),
                doomscrollMs: BigInt.zero,
                sessionCount: multiplier,
                estimatedTransitions: 12 * multiplier,
              ),
            ]
          : [
              AppBreakdownDto(
                packageName: 'com.zhiliaoapp.musically',
                displayName: 'TikTok',
                feedMs: BigInt.from(18 * 60 * 1000 * multiplier),
                doomscrollMs: doomMs,
                sessionCount: multiplier,
                estimatedTransitions: 26 * multiplier,
              ),
              AppBreakdownDto(
                packageName: 'com.instagram.android',
                displayName: 'Instagram',
                feedMs: BigInt.from(7 * 60 * 1000 * multiplier),
                doomscrollMs: BigInt.zero,
                sessionCount: multiplier,
                estimatedTransitions: 10 * multiplier,
              ),
            ],
      dailySeries: [
        DailyTrendPointDto(
          localDate: '2026-12-09',
          feedMs: BigInt.from(10 * 60 * 1000),
          doomscrollMs: BigInt.zero,
          sessionCount: 1,
          estimatedTransitions: 10,
        ),
        DailyTrendPointDto(
          localDate: '2026-12-10',
          feedMs: BigInt.from(25 * 60 * 1000),
          doomscrollMs: BigInt.from(18 * 60 * 1000),
          sessionCount: 2,
          estimatedTransitions: 36,
        ),
      ],
      dayOverDay: DayOverDayComparisonDto(
        todayFeedMs: BigInt.from(25 * 60 * 1000),
        yesterdayFeedMs: BigInt.from(10 * 60 * 1000),
        feedDeltaMs: 15 * 60 * 1000,
        feedDeltaPercent: 150.0,
        todayDoomscrollMs: BigInt.from(18 * 60 * 1000),
        yesterdayDoomscrollMs: BigInt.zero,
        doomscrollDeltaMs: 18 * 60 * 1000,
      ),
      lifetimeFeedMs: BigInt.from(90 * 60 * 1000),
      lifetimeDoomscrollMs: BigInt.from(40 * 60 * 1000),
    );
  }

  @override
  Future<List<SessionSummaryDto>> getRecentSessions({required int limit}) async {
    if (!populated) return const [];
    return [
      SessionSummaryDto(
        id: BigInt.one,
        appName: 'TikTok',
        packageName: 'com.zhiliaoapp.musically',
        startWallMs: 1700000000000,
        endWallMs: 1700001080000,
        activeMs: BigInt.from(18 * 60 * 1000),
        estimatedTransitions: 26,
        classification: 'Doomscrolling',
        isClassificationUncertain: hasUncertain,
        confidence: hasUncertain ? 'Uncertain' : 'High',
      ),
    ];
  }

  @override
  Future<List<RealityCheckDto>> getRealityCheck({
    required String range,
    required int nowWallMs,
    required int tzOffsetMinutes,
  }) async {
    if (!populated) {
      return const [
        RealityCheckDto(
          id: 'clean_slate',
          title: 'Zero short-video drift',
          description: 'No short-form feed time recorded yet.',
          metricLabel: '0 min',
          category: 'rest',
        ),
      ];
    }
    return const [
      RealityCheckDto(
        id: 'book_pages',
        title: '~12 book pages',
        description: 'At 2 minutes per page, your feed time equals 12 pages.',
        metricLabel: '12 pages',
        category: 'reading',
      ),
    ];
  }

  @override
  Future<AppSettingsDto> getAppSettings() async => settings;

  @override
  Future<void> setTrackingEnabled(bool enabled) async {
    settings = AppSettingsDto(
      trackingEnabled: enabled,
      themePreference: settings.themePreference,
      userName: settings.userName,
      onboardingCompleted: settings.onboardingCompleted,
      thresholds: settings.thresholds,
      apps: settings.apps,
    );
  }

  @override
  Future<void> setAppTrackingEnabled(String packageName, bool enabled) async {
    settings = AppSettingsDto(
      trackingEnabled: settings.trackingEnabled,
      themePreference: settings.themePreference,
      userName: settings.userName,
      onboardingCompleted: settings.onboardingCompleted,
      thresholds: settings.thresholds,
      apps: settings.apps
          .map((a) => a.packageName == packageName
              ? AppPreferenceDto(
                  packageName: a.packageName,
                  displayName: a.displayName,
                  trackingEnabled: enabled,
                )
              : a)
          .toList(),
    );
  }

  @override
  Future<void> setClassifierThresholds(
      ClassifierThresholdsDto thresholds) async {
    settings = AppSettingsDto(
      trackingEnabled: settings.trackingEnabled,
      themePreference: settings.themePreference,
      userName: settings.userName,
      onboardingCompleted: settings.onboardingCompleted,
      thresholds: thresholds,
      apps: settings.apps,
    );
  }

  @override
  Future<void> setThemePreference(String theme) async {
    settings = AppSettingsDto(
      trackingEnabled: settings.trackingEnabled,
      themePreference: theme,
      userName: settings.userName,
      onboardingCompleted: settings.onboardingCompleted,
      thresholds: settings.thresholds,
      apps: settings.apps,
    );
  }

  @override
  Future<String> setUserName(String name) async {
    final trimmed = name.trim();
    final saved = trimmed.isEmpty ? 'Scroller' : trimmed;
    settings = AppSettingsDto(
      trackingEnabled: settings.trackingEnabled,
      themePreference: settings.themePreference,
      userName: saved,
      onboardingCompleted: settings.onboardingCompleted,
      thresholds: settings.thresholds,
      apps: settings.apps,
    );
    return saved;
  }

  /// Defaults to today so the daily streak page stays out of unrelated tests.
  String? streakCelebratedDay = formatLocalDay(DateTime.now());

  @override
  Future<String?> getStreakCelebratedDay() async => streakCelebratedDay;

  @override
  Future<void> setStreakCelebratedDay(String day) async {
    streakCelebratedDay = day;
  }

  @override
  Future<void> setOnboardingCompleted(bool completed) async {
    settings = AppSettingsDto(
      trackingEnabled: settings.trackingEnabled,
      themePreference: settings.themePreference,
      userName: settings.userName,
      onboardingCompleted: completed,
      thresholds: settings.thresholds,
      apps: settings.apps,
    );
  }

  @override
  Future<int> exportBackupToFile(String path) async => populated ? 2 : 0;

  @override
  Future<BackupImportResultDto> importBackupFromFile(
    String path,
    int tzOffsetMinutes,
  ) async {
    if (importError != null) {
      throw Exception(importError);
    }
    return const BackupImportResultDto(
      schemaVersion: 1,
      sessionsImported: 2,
      scrollEventsImported: 10,
      achievementsImported: 0,
      settingsImported: 5,
    );
  }

  @override
  Future<ResetResultDto> resetAllTrackingData({required bool confirm}) async {
    resetCallCount++;
    populated = false;
    return ResetResultDto(
      sessionsDeleted: BigInt.from(2),
      scrollEventsDeleted: BigInt.from(10),
      dailyStatsDeleted: BigInt.from(2),
      achievementsDeleted: BigInt.zero,
    );
  }
}
