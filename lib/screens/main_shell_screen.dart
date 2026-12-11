import 'package:doomscroll_bindings/bindings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../design_system/design_system.dart';
import '../providers/dashboard_provider.dart';
import '../providers/tracking_status_provider.dart';
import '../widgets/formatters.dart';
import 'dashboard_screen.dart';
import 'play_screen.dart';
import 'settings_screen.dart';
import 'streak_screen.dart';

/// Root shell with 3 dedicated pages and protruding center Play button:
/// Dashboard (0) · Play (1) · Settings (2).
class MainShellScreen extends ConsumerStatefulWidget {
  const MainShellScreen({super.key});

  @override
  ConsumerState<MainShellScreen> createState() => _MainShellScreenState();
}

class _MainShellScreenState extends ConsumerState<MainShellScreen> {
  int _tabIndex = 0;
  bool _checkingStreak = false;

  @override
  void initState() {
    super.initState();
    ref.listenManual(
      dashboardProvider.select((s) => s.summary),
      (_, summary) => _maybeShowStreak(summary),
      fireImmediately: true,
    );
  }

  /// Shows the streak page the first time a streak is seen each local day.
  Future<void> _maybeShowStreak(AnalyticsSummaryDto? summary) async {
    if (_checkingStreak || computeStreakDays(summary) < 1) return;
    _checkingStreak = true;
    try {
      final rust = ref.read(rustCoreServiceProvider);
      final today = formatLocalDay(DateTime.now());
      if (await rust.getStreakCelebratedDay() == today) return;
      await rust.setStreakCelebratedDay(today);
      if (!mounted) return;
      await openStreakScreen(context, summary);
    } catch (_) {
      // Storage not ready yet: try again on the next dashboard refresh.
    } finally {
      _checkingStreak = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _tabIndex,
        children: const [
          DashboardScreen(),
          PlayScreen(),
          SettingsScreen(),
        ],
      ),
      bottomNavigationBar: DuoBottomNavBar(
        currentIndex: _tabIndex,
        onTap: (index) => setState(() => _tabIndex = index),
        items: const [
          DuoBottomNavItem(
            label: 'Dashboard',
            icon: LucideIcons.layoutDashboard,
          ),
          DuoBottomNavItem(
            label: 'Play',
            icon: LucideIcons.play,
            isHighlighted: true,
          ),
          DuoBottomNavItem(
            label: 'Settings',
            icon: LucideIcons.settings,
          ),
        ],
      ),
    );
  }
}
