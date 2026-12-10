import 'package:doomscroll_bindings/bindings.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/native_bridge.dart';
import 'tracking_status_provider.dart';

enum DashboardRange {
  day('day', 'Day'),
  week('week', 'Week'),
  month('month', 'Month');

  const DashboardRange(this.apiValue, this.label);
  final String apiValue;
  final String label;
}

class DashboardState {
  const DashboardState({
    this.range = DashboardRange.day,
    this.summary,
    this.recentSessions = const [],
    this.realityChecks = const [],
    this.installedApps = const [],
    this.isLoading = false,
    this.error,
  });

  final DashboardRange range;
  final AnalyticsSummaryDto? summary;
  final List<SessionSummaryDto> recentSessions;
  final List<RealityCheckDto> realityChecks;
  final List<InstalledAppInfo> installedApps;
  final bool isLoading;
  final String? error;

  DashboardState copyWith({
    DashboardRange? range,
    AnalyticsSummaryDto? summary,
    List<SessionSummaryDto>? recentSessions,
    List<RealityCheckDto>? realityChecks,
    List<InstalledAppInfo>? installedApps,
    bool? isLoading,
    String? error,
  }) {
    return DashboardState(
      range: range ?? this.range,
      summary: summary ?? this.summary,
      recentSessions: recentSessions ?? this.recentSessions,
      realityChecks: realityChecks ?? this.realityChecks,
      installedApps: installedApps ?? this.installedApps,
      isLoading: isLoading ?? this.isLoading,
      error: error,
    );
  }
}

class DashboardNotifier extends Notifier<DashboardState> {
  @override
  DashboardState build() {
    return const DashboardState();
  }

  Future<void> refresh() async {
    state = state.copyWith(isLoading: true, error: null);
    final native = ref.read(nativeBridgeProvider);
    final rust = ref.read(rustCoreServiceProvider);

    try {
      final appsFuture = native.getInstalledApps();
      final ready = await rust.ensureInitialized(native);
      final apps = await appsFuture;

      if (!ready) {
        state = state.copyWith(
          installedApps: apps,
          isLoading: false,
        );
        return;
      }

      final now = DateTime.now();
      final nowMs = now.millisecondsSinceEpoch;
      final tzOffset = now.timeZoneOffset.inMinutes;
      final rangeStr = state.range.apiValue;

      final results = await Future.wait<dynamic>([
        rust.getAnalyticsSummary(
          range: rangeStr,
          nowWallMs: nowMs,
          tzOffsetMinutes: tzOffset,
        ),
        rust.getRecentSessions(limit: 15),
        rust.getRealityCheck(
          range: rangeStr,
          nowWallMs: nowMs,
          tzOffsetMinutes: tzOffset,
        ),
      ]);

      state = state.copyWith(
        summary: results[0] as AnalyticsSummaryDto,
        recentSessions: results[1] as List<SessionSummaryDto>,
        realityChecks: results[2] as List<RealityCheckDto>,
        installedApps: apps,
        isLoading: false,
        error: null,
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: e.toString(),
      );
    }
  }

  Future<void> selectRange(DashboardRange range) async {
    if (state.range == range) return;
    state = state.copyWith(range: range);
    await refresh();
  }

  Future<LaunchResult> launchApp(String packageName) {
    return ref.read(nativeBridgeProvider).launchApp(packageName);
  }
}

final dashboardProvider =
    NotifierProvider<DashboardNotifier, DashboardState>(
  DashboardNotifier.new,
);
