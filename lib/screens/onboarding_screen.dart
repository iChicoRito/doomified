import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../design_system/design_system.dart';
import '../providers/settings_provider.dart';
import '../providers/tracking_status_provider.dart';
import '../widgets/doomified_mascot.dart';

/// Three-screen first-launch onboarding flow:
/// 1. Value Proposition & Privacy
/// 2. Name Input (or Skip -> "Scroller")
/// 3. Permissions Setup (Usage Access + Accessibility Service)
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final PageController _pageController = PageController();
  final TextEditingController _nameController = TextEditingController();
  int _step = 0;
  String _chosenName = 'Scroller';
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _nameController.addListener(() {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _pageController.dispose();
    _nameController.dispose();
    super.dispose();
  }

  void _goToStep(int next) {
    setState(() => _step = next);
    if (DuoMotion.isDisabled(context)) {
      _pageController.jumpToPage(next);
    } else {
      _pageController.animateToPage(
        next,
        duration: DuoMotion.expressive,
        curve: DuoMotion.easeStandard,
      );
    }
  }

  void _submitName() {
    final trimmed = _nameController.text.trim();
    if (trimmed.isEmpty) return;
    _chosenName = trimmed;
    _goToStep(2);
  }

  void _skipName() {
    _chosenName = 'Scroller';
    _goToStep(2);
  }

  Future<void> _completeOnboarding() async {
    if (_isSaving) return;
    setState(() => _isSaving = true);
    final notifier = ref.read(settingsProvider.notifier);
    await notifier.setUserName(_chosenName);
    await notifier.setOnboardingCompleted(true);
    if (mounted) {
      setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.duoColors;
    final trackingState = ref.watch(trackingStatusProvider);
    final perms = trackingState.permissions;
    final native = ref.read(nativeBridgeProvider);

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                DuoSpacing.s4,
                DuoSpacing.s3,
                DuoSpacing.s4,
                DuoSpacing.s2,
              ),
              child: Row(
                children: [
                  if (_step > 0)
                    DuoIconButton(
                      icon: LucideIcons.arrowLeft,
                      semanticLabel: 'Back',
                      size: DuoButtonSize.sm,
                      onPressed: () => _goToStep(_step - 1),
                    )
                  else
                    const SizedBox(width: DuoSpacing.minTouchTarget),
                  const SizedBox(width: DuoSpacing.s2),
                  Expanded(
                    child: DuoProgressBar(
                      value: (_step + 1) / 3,
                      height: 12,
                      showShimmer: false,
                      semanticLabel: 'Onboarding step ${_step + 1} of 3',
                    ),
                  ),
                  const SizedBox(width: DuoSpacing.s3),
                  Text(
                    '${_step + 1}/3',
                    style: DuoTypography.caption.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: PageView(
                controller: _pageController,
                physics: const NeverScrollableScrollPhysics(),
                children: [
                  _StepOneWelcome(onNext: () => _goToStep(1)),
                  _StepTwoName(
                    controller: _nameController,
                    onContinue: _submitName,
                    onSkip: _skipName,
                  ),
                  _StepThreePermissions(
                    userName: _chosenName,
                    usageGranted: perms.usageAccessGranted,
                    accessibilityGranted:
                        perms.accessibilityEnabled && perms.accessibilityConnected,
                    restrictedSettingsHint: perms.restrictedSettingsHint,
                    isReady: perms.isReady,
                    isSaving: _isSaving,
                    onTurnOnUsage: native.openUsageAccessSettings,
                    onTurnOnAccessibility: native.openAccessibilitySettings,
                    onOpenAppInfo: native.openAppInfoSettings,
                    onStartTracking: _completeOnboarding,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StepOneWelcome extends StatelessWidget {
  const _StepOneWelcome({required this.onNext});

  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    final colors = context.duoColors;
    return Padding(
      padding: const EdgeInsets.all(DuoSpacing.s6),
      child: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                children: [
                  const SizedBox(height: DuoSpacing.s4),
                  const DoomifiedMascot(pose: DoomifiedPose.welcome),
                  const SizedBox(height: DuoSpacing.s6),
                  Text(
                    'Track the scroll. No judgment.',
                    textAlign: TextAlign.center,
                    style: DuoTypography.display.copyWith(
                      fontSize: 34,
                      height: 1.12,
                      letterSpacing: -1.0,
                      color: colors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: DuoSpacing.s3),
                  Text(
                    'See your real time on TikTok, Instagram Reels, and Facebook Reels. No app blocks—just honest numbers.',
                    textAlign: TextAlign.center,
                    style: DuoTypography.body.copyWith(
                      fontSize: 16,
                      height: 1.45,
                      color: colors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: DuoSpacing.s5),
                  const DuoChip(
                    label: '100% Private • Works Offline • No Account Needed',
                    variant: DuoChipVariant.info,
                    icon: LucideIcons.shieldCheck,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: DuoSpacing.s4),
          DuoButton(
            label: 'Let’s Go',
            variant: DuoButtonVariant.primary,
            size: DuoButtonSize.lg,
            expand: true,
            isCelebration: true,
            trailingIcon: LucideIcons.arrowRight,
            onPressed: onNext,
          ),
        ],
      ),
    );
  }
}

class _StepTwoName extends StatelessWidget {
  const _StepTwoName({
    required this.controller,
    required this.onContinue,
    required this.onSkip,
  });

  final TextEditingController controller;
  final VoidCallback onContinue;
  final VoidCallback onSkip;

  @override
  Widget build(BuildContext context) {
    final colors = context.duoColors;
    final trimmed = controller.text.trim();
    final hasName = trimmed.isNotEmpty;

    return Padding(
      padding: const EdgeInsets.all(DuoSpacing.s6),
      child: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                children: [
                  const SizedBox(height: DuoSpacing.s4),
                  const DoomifiedMascot(pose: DoomifiedPose.proud),
                  const SizedBox(height: DuoSpacing.s5),
                  Text(
                    'First things first—what should we call you?',
                    textAlign: TextAlign.center,
                    style: DuoTypography.display.copyWith(
                      fontSize: 34,
                      height: 1.12,
                      letterSpacing: -1.0,
                      color: colors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: DuoSpacing.s3),
                  Text(
                    'Used for your dashboard greeting and stats. Stays only on your phone.',
                    textAlign: TextAlign.center,
                    style: DuoTypography.body.copyWith(
                      fontSize: 16,
                      height: 1.45,
                      color: colors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: DuoSpacing.s6),
                  DuoTextField(
                    controller: controller,
                    hintText: 'Type your name or nickname',
                    leadingIcon: LucideIcons.user,
                    maxLength: 32,
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) {
                      if (hasName) onContinue();
                    },
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: DuoSpacing.s4),
          DuoButton(
            label: 'Continue',
            variant:
                hasName ? DuoButtonVariant.primary : DuoButtonVariant.disabled,
            size: DuoButtonSize.lg,
            expand: true,
            onPressed: hasName ? onContinue : null,
          ),
          const SizedBox(height: DuoSpacing.s2),
          TextButton(
            onPressed: onSkip,
            style: TextButton.styleFrom(
              minimumSize: const Size(
                DuoSpacing.minTouchTarget,
                DuoSpacing.minTouchTarget,
              ),
            ),
            child: Text(
              'Skip for now',
              style: DuoTypography.bodyBold.copyWith(
                color: colors.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StepThreePermissions extends StatelessWidget {
  const _StepThreePermissions({
    required this.userName,
    required this.usageGranted,
    required this.accessibilityGranted,
    required this.restrictedSettingsHint,
    required this.isReady,
    required this.isSaving,
    required this.onTurnOnUsage,
    required this.onTurnOnAccessibility,
    required this.onOpenAppInfo,
    required this.onStartTracking,
  });

  final String userName;
  final bool usageGranted;
  final bool accessibilityGranted;
  final bool restrictedSettingsHint;
  final bool isReady;
  final bool isSaving;
  final VoidCallback onTurnOnUsage;
  final VoidCallback onTurnOnAccessibility;
  final VoidCallback onOpenAppInfo;
  final VoidCallback onStartTracking;

  @override
  Widget build(BuildContext context) {
    final colors = context.duoColors;
    return Padding(
      padding: const EdgeInsets.all(DuoSpacing.s6),
      child: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Center(
                    child: DoomifiedMascot(
                      pose: DoomifiedPose.detective,
                      size: 130,
                    ),
                  ),
                  const SizedBox(height: DuoSpacing.s4),
                  Text(
                    'Let’s get $userName’s tracker ready.',
                    textAlign: TextAlign.center,
                    style: DuoTypography.display.copyWith(
                      fontSize: 34,
                      height: 1.12,
                      letterSpacing: -1.0,
                      color: colors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: DuoSpacing.s3),
                  Text(
                    'Turn on two phone settings to count swipes automatically. We never read messages or videos.',
                    textAlign: TextAlign.center,
                    style: DuoTypography.body.copyWith(
                      fontSize: 16,
                      height: 1.45,
                      color: colors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: DuoSpacing.s5),
                  _PermissionCard(
                    title: 'App Activity Access',
                    description:
                        'Detects when you open TikTok, Instagram, or Facebook.',
                    icon: LucideIcons.barChart2,
                    granted: usageGranted,
                    onTurnOn: onTurnOnUsage,
                  ),
                  const SizedBox(height: DuoSpacing.s3),
                  _PermissionCard(
                    title: 'Screen Scroll Detection',
                    description:
                        'Tells short-video scrolling apart from regular browsing.',
                    icon: LucideIcons.eye,
                    granted: accessibilityGranted,
                    onTurnOn: onTurnOnAccessibility,
                  ),
                  if (restrictedSettingsHint && !accessibilityGranted) ...[
                    const SizedBox(height: DuoSpacing.s4),
                    DuoAlert(
                      variant: DuoAlertVariant.warning,
                      title: 'Android 13+ Restricted Settings',
                      message:
                          'If Accessibility is greyed out, open App Info -> 3-dot menu -> "Allow restricted settings" first.',
                    ),
                    const SizedBox(height: DuoSpacing.s2),
                    DuoButton(
                      label: 'Open App Info',
                      variant: DuoButtonVariant.ghost,
                      size: DuoButtonSize.sm,
                      onPressed: onOpenAppInfo,
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: DuoSpacing.s4),
          DuoButton(
            label: 'Start Tracking',
            variant:
                isReady ? DuoButtonVariant.primary : DuoButtonVariant.disabled,
            size: DuoButtonSize.lg,
            expand: true,
            isLoading: isSaving,
            isCelebration: isReady,
            particleVariant: DuoParticleVariant.confetti,
            onPressed: isReady ? onStartTracking : null,
          ),
        ],
      ),
    );
  }
}

class _PermissionCard extends StatelessWidget {
  const _PermissionCard({
    required this.title,
    required this.description,
    required this.icon,
    required this.granted,
    required this.onTurnOn,
  });

  final String title;
  final String description;
  final IconData icon;
  final bool granted;
  final VoidCallback onTurnOn;

  @override
  Widget build(BuildContext context) {
    final colors = context.duoColors;
    return DuoCard(
      variant: granted ? DuoCardVariant.green : DuoCardVariant.standard,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: granted
                  ? colors.brandPrimary.withValues(alpha: 0.18)
                  : colors.infoPale,
              borderRadius: DuoRadius.borderSm,
            ),
            child: Icon(
              granted ? LucideIcons.checkCircle2 : icon,
              size: DuoIconSize.md,
              color: granted ? colors.successText : colors.infoText,
            ),
          ),
          const SizedBox(width: DuoSpacing.s3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: DuoTypography.bodyBold.copyWith(
                    color: colors.textPrimary,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  description,
                  style: DuoTypography.body.copyWith(
                    fontSize: 13,
                    color: colors.textSecondary,
                  ),
                ),
                const SizedBox(height: DuoSpacing.s3),
                if (granted)
                  const DuoChip(
                    label: 'Enabled',
                    variant: DuoChipVariant.success,
                    size: DuoChipSize.sm,
                    icon: LucideIcons.check,
                  )
                else
                  DuoButton(
                    label: 'Turn On',
                    variant: DuoButtonVariant.info,
                    size: DuoButtonSize.sm,
                    onPressed: onTurnOn,
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
