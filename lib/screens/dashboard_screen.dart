import 'package:doomscroll_bindings/bindings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../design_system/design_system.dart';
import '../modals/setup_modal.dart';
import '../providers/dashboard_provider.dart';
import '../providers/settings_provider.dart';
import '../providers/tracking_status_provider.dart';
import '../widgets/activity_section.dart';
import '../widgets/dashboard_header.dart';
import '../widgets/hero_stat_card.dart';
import '../widgets/quick_stats_grid.dart';
import '../widgets/reality_check_card.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  Future<void> _refreshAll(WidgetRef ref) async {
    await Future.wait([
      ref.read(trackingStatusProvider.notifier).refresh(),
      ref.read(dashboardProvider.notifier).refresh(),
      ref.read(settingsProvider.notifier).load(),
    ]);
  }

  int _computeStreakDays(AnalyticsSummaryDto summary) {
    if (summary.dailySeries.isEmpty) return 0;
    int streak = 0;
    for (int i = summary.dailySeries.length - 1; i >= 0; i--) {
      if (summary.dailySeries[i].feedMs > BigInt.zero) {
        streak++;
      } else {
        break;
      }
    }
    return streak;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final trackingState = ref.watch(trackingStatusProvider);
    final dashboardState = ref.watch(dashboardProvider);
    final settingsState = ref.watch(settingsProvider);

    final summary = dashboardState.summary ?? _emptySummary(dashboardState.range);
    final userName = settingsState.settings.userName;
    final streakDays = _computeStreakDays(summary);

    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () => _refreshAll(ref),
          child: ListView(
            padding: const EdgeInsets.symmetric(
              horizontal: DuoSpacing.s4,
              vertical: DuoSpacing.s3,
            ),
            children: [
              DuoReveal(
                child: DashboardHeader(
                  userName: userName,
                  streakDays: streakDays,
                  trackingState: trackingState,
                  trackingEnabled: settingsState.settings.trackingEnabled,
                ),
              ),
              const SizedBox(height: DuoSpacing.s3),
              if (!trackingState.permissions.isReady) ...[
                DuoReveal(
                  delay: const Duration(milliseconds: 40),
                  child: Column(
                    children: [
                      const DuoAlert(
                        variant: DuoAlertVariant.warning,
                        title: 'Permissions required',
                        message:
                            'Enable Usage Access and Accessibility Service to track short-video scrolling.',
                      ),
                      const SizedBox(height: DuoSpacing.s2),
                      DuoButton(
                        label: 'Complete Setup',
                        variant: DuoButtonVariant.info,
                        size: DuoButtonSize.sm,
                        expand: true,
                        onPressed: () => SetupModal.show(context),
                      ),
                      const SizedBox(height: DuoSpacing.s3),
                    ],
                  ),
                ),
              ],
              if (dashboardState.error != null) ...[
                DuoReveal(
                  delay: const Duration(milliseconds: 60),
                  child: DuoStateBlock(
                    variant: DuoStateBlockVariant.error,
                    title: 'Could not load stats',
                    message: dashboardState.error!,
                    actionLabel: 'Retry',
                    onAction: () => _refreshAll(ref),
                  ),
                ),
                const SizedBox(height: DuoSpacing.s3),
              ] else if (dashboardState.isLoading &&
                  dashboardState.summary == null) ...[
                DuoSkeleton.card(height: 128),
                const SizedBox(height: DuoSpacing.s3),
                DuoSkeleton.card(height: 100),
                const SizedBox(height: DuoSpacing.s3),
              ] else ...[
                DuoReveal(
                  delay: const Duration(milliseconds: 60),
                  child: HeroStatCard(summary: summary),
                ),
                const SizedBox(height: DuoSpacing.s3),
                DuoReveal(
                  delay: const Duration(milliseconds: 110),
                  child: QuickStatsGrid(summary: summary),
                ),
                const SizedBox(height: DuoSpacing.s4),
              ],
              DuoReveal(
                delay: const Duration(milliseconds: 160),
                child: ActivitySection(
                  range: dashboardState.range,
                  summary: summary,
                  onRangeChanged: (r) =>
                      ref.read(dashboardProvider.notifier).selectRange(r),
                ),
              ),
              const SizedBox(height: DuoSpacing.s4),
              DuoReveal(
                delay: const Duration(milliseconds: 210),
                child: RealityCheckCard(
                  userName: userName,
                  items: dashboardState.realityChecks,
                ),
              ),
              const SizedBox(height: DuoSpacing.s4),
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
