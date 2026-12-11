import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../design_system/design_system.dart';
import 'dashboard_screen.dart';
import 'play_screen.dart';
import 'settings_screen.dart';

/// Root shell with 3 dedicated pages and protruding center Play button:
/// Dashboard (0) · Play (1) · Settings (2).
class MainShellScreen extends StatefulWidget {
  const MainShellScreen({super.key});

  @override
  State<MainShellScreen> createState() => _MainShellScreenState();
}

class _MainShellScreenState extends State<MainShellScreen> {
  int _tabIndex = 0;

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
