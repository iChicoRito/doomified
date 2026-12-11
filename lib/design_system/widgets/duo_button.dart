import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../tokens/duo_colors.dart';
import '../tokens/duo_motion.dart';
import '../tokens/duo_spacing.dart';
import '../tokens/duo_typography.dart';
import 'duo_particles.dart';

enum DuoButtonVariant {
  primary,
  success,
  danger,
  warning,
  info,
  premium,
  ghost,
  disabled,
}

enum DuoButtonSize { sm, md, lg }

/// Tactile 3D Duolingo-inspired button with a 4px solid bottom lip that translates
/// down on press, ripple feedback, optional celebration glow + particle burst,
/// loading spinner, and success morph.
class DuoButton extends StatefulWidget {
  const DuoButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = DuoButtonVariant.primary,
    this.size = DuoButtonSize.md,
    this.icon,
    this.trailingIcon,
    this.isLoading = false,
    this.isSuccess = false,
    this.isCelebration = false,
    this.particleVariant = DuoParticleVariant.burst,
    this.expand = false,
    this.semanticLabel,
  });

  final String label;
  final VoidCallback? onPressed;
  final DuoButtonVariant variant;
  final DuoButtonSize size;
  final IconData? icon;
  final IconData? trailingIcon;
  final bool isLoading;
  final bool isSuccess;
  final bool isCelebration;
  final DuoParticleVariant particleVariant;
  final bool expand;
  final String? semanticLabel;

  @override
  State<DuoButton> createState() => _DuoButtonState();
}

class _DuoButtonState extends State<DuoButton> with TickerProviderStateMixin {
  static const double _lipHeight = 4;
  bool _pressed = false;
  Offset? _rippleOrigin;

  late final AnimationController _rippleController;
  late final AnimationController _pulseController;

  bool get _isDisabled =>
      widget.variant == DuoButtonVariant.disabled ||
      widget.onPressed == null ||
      widget.isLoading;

  @override
  void initState() {
    super.initState();
    _rippleController = AnimationController(
      vsync: this,
      duration: DuoMotion.expressive,
    );
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3000),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncPulse();
  }

  @override
  void didUpdateWidget(covariant DuoButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncPulse();
  }

  void _syncPulse() {
    final shouldPulse =
        widget.isCelebration && !_isDisabled && !DuoMotion.isDisabled(context);
    if (shouldPulse && !_pulseController.isAnimating) {
      _pulseController.repeat(reverse: true);
    } else if (!shouldPulse && _pulseController.isAnimating) {
      _pulseController.stop();
      _pulseController.value = 0;
    }
  }

  @override
  void dispose() {
    _rippleController.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  void _handleTapDown(TapDownDetails details) {
    if (_isDisabled) return;
    setState(() {
      _pressed = true;
      _rippleOrigin = details.localPosition;
    });
    if (!DuoMotion.isDisabled(context)) {
      _rippleController.forward(from: 0);
    }
  }

  void _handleTap() {
    if (_isDisabled) return;
    if (widget.isCelebration) {
      DuoParticles.spawnFromContext(
        context,
        variant: widget.particleVariant,
        palette: _resolveParticlePalette(widget.variant),
      );
    }
    widget.onPressed?.call();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.duoColors;
    final effectiveVariant = widget.isSuccess
        ? DuoButtonVariant.success
        : (_isDisabled ? DuoButtonVariant.disabled : widget.variant);
    final palette = _resolveButtonColors(colors, effectiveVariant);
    final duration = DuoMotion.resolve(
      context,
      widget.isSuccess
          ? DuoMotion.expressive
          : (widget.isCelebration ? DuoMotion.celebration : DuoMotion.micro),
    );
    final curve = widget.isSuccess || widget.isCelebration
        ? DuoMotion.easeExpressive
        : DuoMotion.easeStandard;

    final (visualHeight, horizontalPadding, textStyle, iconSize) =
        switch (widget.size) {
      DuoButtonSize.sm => (
          38.0,
          DuoSpacing.s4,
          DuoTypography.buttonSm,
          DuoIconSize.sm,
        ),
      DuoButtonSize.md => (
          48.0,
          DuoSpacing.s5,
          DuoTypography.button,
          DuoIconSize.md,
        ),
      DuoButtonSize.lg => (
          56.0,
          DuoSpacing.s6,
          DuoTypography.buttonLg,
          DuoIconSize.lg,
        ),
    };

    final canPressDown = !_isDisabled;
    final pressOffset = (_pressed && canPressDown) ? _lipHeight : 0.0;

    final rowContent = Row(
      mainAxisSize: widget.expand ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (widget.isSuccess) ...[
          Icon(LucideIcons.check, size: iconSize, color: palette.foreground),
          const SizedBox(width: DuoSpacing.s2),
        ] else if (widget.icon != null) ...[
          Icon(widget.icon, size: iconSize, color: palette.foreground),
          const SizedBox(width: DuoSpacing.s2),
        ],
        Flexible(
          child: Text(
            widget.label.toUpperCase(),
            overflow: TextOverflow.ellipsis,
            style: textStyle.copyWith(color: palette.foreground),
          ),
        ),
        if (widget.trailingIcon != null && !widget.isSuccess) ...[
          const SizedBox(width: DuoSpacing.s2),
          Icon(widget.trailingIcon, size: iconSize, color: palette.foreground),
        ],
      ],
    );

    return Semantics(
      button: true,
      enabled: !_isDisabled,
      label: widget.semanticLabel ?? widget.label,
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          minHeight: DuoSpacing.minTouchTarget,
          minWidth: DuoSpacing.minTouchTarget,
        ),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: _isDisabled ? null : _handleTapDown,
          onTapUp: _isDisabled ? null : (_) => setState(() => _pressed = false),
          onTapCancel:
              _isDisabled ? null : () => setState(() => _pressed = false),
          onTap: _isDisabled ? null : _handleTap,
          child: Center(
            widthFactor: widget.expand ? null : 1.0,
            child: Padding(
              padding: const EdgeInsets.only(bottom: _lipHeight),
              child: AnimatedBuilder(
                animation: _pulseController,
                builder: (context, child) {
                  final glowAlpha =
                      widget.isCelebration && !_isDisabled && !_pressed
                          ? 0.4 * _pulseController.value
                          : 0.0;
                  return AnimatedContainer(
                    duration: duration,
                    curve: curve,
                    height: visualHeight,
                    transform: Matrix4.translationValues(0, pressOffset, 0),
                    decoration: BoxDecoration(
                      color: palette.background,
                      borderRadius: DuoRadius.borderSm,
                      border: palette.border != null
                          ? Border.all(color: palette.border!, width: 2)
                          : null,
                      boxShadow: (!_pressed || !canPressDown)
                          ? [
                              BoxShadow(
                                color: palette.lip,
                                offset: const Offset(0, _lipHeight),
                                blurRadius: 0,
                              ),
                              if (glowAlpha > 0)
                                BoxShadow(
                                  color: palette.background
                                      .withValues(alpha: glowAlpha),
                                  blurRadius: 20,
                                  spreadRadius: 1,
                                ),
                            ]
                          : null,
                    ),
                    child: ClipRRect(
                      borderRadius: DuoRadius.borderSm,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          if (_rippleOrigin != null)
                            Positioned.fill(
                              child: AnimatedBuilder(
                                animation: _rippleController,
                                builder: (context, _) {
                                  if (!_rippleController.isAnimating) {
                                    return const SizedBox.shrink();
                                  }
                                  return CustomPaint(
                                    painter: _RipplePainter(
                                      origin: _rippleOrigin!,
                                      progress: _rippleController.value,
                                      color: palette.foreground
                                          .withValues(alpha: 0.35),
                                    ),
                                  );
                                },
                              ),
                            ),
                          Padding(
                            padding: EdgeInsets.symmetric(
                              horizontal: horizontalPadding,
                            ),
                            child: Opacity(
                              opacity: widget.isLoading ? 0.0 : 1.0,
                              child: rowContent,
                            ),
                          ),
                          if (widget.isLoading)
                            SizedBox(
                              width: iconSize,
                              height: iconSize,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.8,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  palette.foreground,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RipplePainter extends CustomPainter {
  const _RipplePainter({
    required this.origin,
    required this.progress,
    required this.color,
  });

  final Offset origin;
  final double progress;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final maxR = size.longestSide * 1.4;
    final radius = maxR * progress;
    final alpha = (1.0 - progress).clamp(0.0, 1.0);
    canvas.drawCircle(
      origin,
      radius,
      Paint()..color = color.withValues(alpha: color.a * alpha),
    );
  }

  @override
  bool shouldRepaint(covariant _RipplePainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.origin != origin;
}

/// Square tactile 3D icon button enforcing >= 48dp touch target.
class DuoIconButton extends StatefulWidget {
  const DuoIconButton({
    super.key,
    required this.icon,
    required this.onPressed,
    required this.semanticLabel,
    this.variant = DuoButtonVariant.ghost,
    this.size = DuoButtonSize.md,
    this.isLoading = false,
  });

  final IconData icon;
  final VoidCallback? onPressed;
  final String semanticLabel;
  final DuoButtonVariant variant;
  final DuoButtonSize size;
  final bool isLoading;

  @override
  State<DuoIconButton> createState() => _DuoIconButtonState();
}

class _DuoIconButtonState extends State<DuoIconButton> {
  static const double _lipHeight = 4;
  bool _pressed = false;

  bool get _isDisabled =>
      widget.variant == DuoButtonVariant.disabled ||
      widget.onPressed == null ||
      widget.isLoading;

  @override
  Widget build(BuildContext context) {
    final colors = context.duoColors;
    final effectiveVariant =
        _isDisabled ? DuoButtonVariant.disabled : widget.variant;
    final palette = _resolveButtonColors(colors, effectiveVariant);
    final duration = DuoMotion.resolve(context, DuoMotion.micro);

    final boxSize = switch (widget.size) {
      DuoButtonSize.sm => 40.0,
      DuoButtonSize.md => 48.0,
      DuoButtonSize.lg => 56.0,
    };
    final iconSize = switch (widget.size) {
      DuoButtonSize.sm => DuoIconSize.sm,
      DuoButtonSize.md => DuoIconSize.md,
      DuoButtonSize.lg => DuoIconSize.lg,
    };

    final canPressDown = !_isDisabled;
    final pressOffset = (_pressed && canPressDown) ? _lipHeight : 0.0;

    return Semantics(
      button: true,
      enabled: !_isDisabled,
      label: widget.semanticLabel,
      child: Tooltip(
        message: widget.semanticLabel,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: DuoSpacing.minTouchTarget,
            minWidth: DuoSpacing.minTouchTarget,
          ),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown:
                _isDisabled ? null : (_) => setState(() => _pressed = true),
            onTapUp:
                _isDisabled ? null : (_) => setState(() => _pressed = false),
            onTapCancel:
                _isDisabled ? null : () => setState(() => _pressed = false),
            onTap: _isDisabled ? null : widget.onPressed,
            child: Center(
              widthFactor: 1.0,
              heightFactor: 1.0,
              child: Padding(
                padding: const EdgeInsets.only(bottom: _lipHeight),
                child: AnimatedContainer(
                  duration: duration,
                  curve: DuoMotion.easeStandard,
                  width: boxSize,
                  height: boxSize,
                  transform: Matrix4.translationValues(0, pressOffset, 0),
                  decoration: BoxDecoration(
                    color: palette.background,
                    borderRadius: DuoRadius.borderSm,
                    border: palette.border != null
                        ? Border.all(color: palette.border!, width: 2)
                        : null,
                    boxShadow: (!_pressed || !canPressDown)
                        ? [
                            BoxShadow(
                              color: palette.lip,
                              offset: const Offset(0, _lipHeight),
                              blurRadius: 0,
                            ),
                          ]
                        : null,
                  ),
                  child: Center(
                    child: widget.isLoading
                        ? SizedBox(
                            width: iconSize,
                            height: iconSize,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                palette.foreground,
                              ),
                            ),
                          )
                        : Icon(
                            widget.icon,
                            size: iconSize,
                            color: palette.foreground,
                          ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ButtonColors {
  const _ButtonColors({
    required this.background,
    required this.foreground,
    required this.lip,
    this.border,
  });

  final Color background;
  final Color foreground;
  final Color lip;
  final Color? border;
}

DuoParticlePalette _resolveParticlePalette(DuoButtonVariant variant) {
  return switch (variant) {
    DuoButtonVariant.info => DuoParticlePalette.blue,
    DuoButtonVariant.warning => DuoParticlePalette.orange,
    DuoButtonVariant.danger => DuoParticlePalette.red,
    DuoButtonVariant.premium => DuoParticlePalette.purple,
    _ => DuoParticlePalette.green,
  };
}

_ButtonColors _resolveButtonColors(DuoColors colors, DuoButtonVariant variant) {
  switch (variant) {
    case DuoButtonVariant.primary:
      return _ButtonColors(
        background: colors.brandPrimary,
        foreground: colors.textOnBrand,
        lip: colors.brandPrimaryDeep,
      );
    case DuoButtonVariant.success:
      return _ButtonColors(
        background: colors.success,
        foreground: colors.textOnBrand,
        lip: colors.successDeep,
      );
    case DuoButtonVariant.danger:
      return _ButtonColors(
        background: colors.danger,
        foreground: colors.textOnBrand,
        lip: colors.dangerDeep,
      );
    case DuoButtonVariant.warning:
      return _ButtonColors(
        background: colors.warning,
        foreground: DuoPalette.yellow800,
        lip: colors.warningDeep,
      );
    case DuoButtonVariant.info:
      return _ButtonColors(
        background: colors.info,
        foreground: colors.textOnBrand,
        lip: colors.infoDeep,
      );
    case DuoButtonVariant.premium:
      return _ButtonColors(
        background: colors.premium,
        foreground: colors.textOnBrand,
        lip: colors.premiumDeep,
      );
    case DuoButtonVariant.ghost:
      return _ButtonColors(
        background: colors.surfaceBase,
        foreground: colors.textPrimary,
        lip: colors.surfaceBorder,
        border: colors.surfaceBorder,
      );
    case DuoButtonVariant.disabled:
      return _ButtonColors(
        background: colors.surfaceBorder,
        foreground: colors.textTertiary,
        lip: colors.surfaceBorder,
      );
  }
}
