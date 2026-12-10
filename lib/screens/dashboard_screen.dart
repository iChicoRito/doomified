import 'package:doomscroll_bindings/bindings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../design_system/design_system.dart';
import '../modals/setup_modal.dart';
import '../providers/dashboard_provider.dart';
import '../providers/settings_provider.dart';
import '../providers/tracking_status_provider.dart';
import '../sheets/settings_sheet.dart';
import '../widgets/activity_section.dart';
import '../widgets/app_launcher_section.dart';
import '../widgets/dashboard_header.dart';
import '../widgets/hero_stat_card.dart';
import '../widgets/quick_stats_grid.dart';
import '../widgets/reality_check_card.dart';
import '../widgets/recent_sessions_section.dart';

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  bool _setupPromptChecked = false;

  Future<void> _refreshAll() async {
    await Future.wait([
      ref.read(trackingStatusProvider.notifier).refresh(),
      ref.read(dashboardProvider.notifier).refresh(),
      ref.read(settingsProvider.notifier).load(),
    ]);
  }

  void _openSettings() {
    DuoBottomSheet.show<void>(
      context,
      title: 'Settings',
      child: const SettingsSheet(),
    );
  }

  void _openSetup() {
    SetupModal.show(context);
  }

  @override
  Widget build(BuildContext context) {
    final trackingState = ref.watch(trackingStatusProvider);
    final dashboardState = ref.watch(dashboardProvider);
    final settingsState = ref.watch(settingsProvider);

    if (!_setupPromptChecked && !trackingState.isLoading) {
      _setupPromptChecked = true;
      if (!trackingState.permissions.isReady &&
          ModalRoute.of(context)?.isCurrent == true) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            // Only auto-open if permissions are still missing after initial frame.
          }
        });
      }
    }

    final summary = dashboardState.summary ?? _emptySummary(dashboardState.range);

    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _refreshAll,
          child: ListView(
            padding: const EdgeInsets.all(DuoSpacing.s4),
            children: [
              DashboardHeader(
                trackingState: trackingState,
                trackingEnabled: settingsState.settings.trackingEnabled,
                onRefresh: _refreshAll,
                onOpenSettings: _openSettings,
                onOpenSetup: _openSetup,
              ),
              const SizedBox(height: DuoSpacing.s4),
              if (!trackingState.permissions.isReady) ...[
                DuoAlert(
                  variant: DuoAlertVariant.warning,
                  title: 'Permissions required',
                  message:
                      'Enable Usage Access and Accessibility Service to track short-video scrolling.',
                ),
                const SizedBox(height: DuoSpacing.s3),
                DuoButton(
                  label: 'Complete Setup',
                  variant: DuoButtonVariant.info,
                  expand: true,
                  onPressed: _openSetup,
                ),
                const SizedBox(height: DuoSpacing.s4),
              ],
              if (dashboardState.error != null) ...[
                DuoStateBlock(
                  variant: DuoStateBlockVariant.error,
                  title: 'Could not load stats',
                  message: dashboardState.error!,
                  actionLabel: 'Retry',
                  onAction: _refreshAll,
                ),
                const SizedBox(height: DuoSpacing.s4),
              ] else if (dashboardState.isLoading &&
                  dashboardState.summary == null) ...[
                DuoSkeleton.card(height: 140),
                const SizedBox(height: DuoSpacing.s4),
                DuoSkeleton.card(height: 110),
                const SizedBox(height: DuoSpacing.s4),
              ] else ...[
                HeroStatCard(summary: summary),
                const SizedBox(height: DuoSpacing.s4),
                QuickStatsGrid(summary: summary),
                const SizedBox(height: DuoSpacing.s5),
              ],
              AppLauncherSection(
                apps: dashboardState.installedApps,
                perAppStats: summary.perApp,
                onLaunch: (app) async {
                  final res = await ref
                      .read(dashboardProvider.notifier)
                      .launchApp(app.packageName);
                  if (!res.launched && mounted) {
                    DuoToast.show(
                      this.context,
                      message: res.error ?? 'Failed to open ${app.displayName}.',
                      variant: DuoAlertVariant.error,
                    );
                  }
                },
              ),
              const SizedBox(height: DuoSpacing.s4),
              ActivitySection(
                range: dashboardState.range,
                summary: summary,
                onRangeChanged: (r) =>
                    ref.read(dashboardProvider.notifier).selectRange(r),
              ),
              const SizedBox(height: DuoSpacing.s5),
              RealityCheckCard(items: dashboardState.realityChecks),
              const SizedBox(height: DuoSpacing.s5),
              RecentSessionsSection(sessions: dashboardState.recentSessions),
              const SizedBox(height: DuoSpacing.s6),
            ],
          ),
        ),
      ),
    );
  }

  AnalyticsSummaryDto _emptySummary(DashboardRange range) {
    return AnalyticsSummaryDto(
      range: range.apiValue,
      startDate: '',
      endDate: '',
      totalFeedMs: BigInt.zero,
      totalDoomscrollMs: BigInt.zero,
      sessionCount: 0,
      longestSessionMs: BigInt.zero,
      averageSessionMs: BigInt.zero,
      totalEstimatedTransitions: 0,
      transitionsPerMinute: 0,
      hasUncertainSessions: false,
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
}
