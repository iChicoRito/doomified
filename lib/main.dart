import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'design_system/design_system.dart';
import 'providers/dashboard_provider.dart';
import 'providers/settings_provider.dart';
import 'providers/theme_provider.dart';
import 'providers/tracking_status_provider.dart';
import 'screens/main_shell_screen.dart';
import 'screens/onboarding_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ProviderScope(child: DoomscrollApp()));
}

class DoomscrollApp extends ConsumerStatefulWidget {
  const DoomscrollApp({super.key});

  @override
  ConsumerState<DoomscrollApp> createState() => _DoomscrollAppState();
}

class _DoomscrollAppState extends ConsumerState<DoomscrollApp>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    Future.microtask(_refreshAll);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _refreshAll();
    }
  }

  Future<void> _refreshAll() async {
    await Future.wait([
      ref.read(trackingStatusProvider.notifier).refresh(),
      ref.read(dashboardProvider.notifier).refresh(),
      ref.read(settingsProvider.notifier).load(),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final themeMode = ref.watch(themeModeProvider);
    final settingsState = ref.watch(settingsProvider);

    Widget home;
    if (!settingsState.hasLoaded) {
      home = const Scaffold(
        body: Center(child: DuoSpinner(size: 44, strokeWidth: 5)),
      );
    } else if (!settingsState.settings.onboardingCompleted) {
      home = const OnboardingScreen();
    } else {
      home = const MainShellScreen();
    }

    return MaterialApp(
      title: 'Doomified',
      debugShowCheckedModeBanner: false,
      theme: DuoTheme.light(),
      darkTheme: DuoTheme.dark(),
      themeMode: themeMode,
      builder: (context, child) {
        return DuoParticleOverlay(
          child: child ?? const SizedBox.shrink(),
        );
      },
      home: home,
    );
  }
}
