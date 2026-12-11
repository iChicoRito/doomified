import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../tokens/duo_colors.dart';
import '../tokens/duo_motion.dart';
import '../tokens/duo_spacing.dart';
import '../tokens/duo_typography.dart';

/// Text input with optional uppercase label, helper/error state with shake feedback,
/// 4px blue/red focus glow ring, and optional leading icon.
class DuoTextField extends StatefulWidget {
  const DuoTextField({
    super.key,
    this.label,
    this.controller,
    this.hintText,
    this.helperText,
    this.errorText,
    this.leadingIcon,
    this.enabled = true,
    this.obscureText = false,
    this.autofocus = false,
    this.maxLength,
    this.keyboardType,
    this.textInputAction,
    this.onChanged,
    this.onSubmitted,
  });

  final String? label;
  final TextEditingController? controller;
  final String? hintText;
  final String? helperText;
  final String? errorText;
  final IconData? leadingIcon;
  final bool enabled;
  final bool obscureText;
  final bool autofocus;
  final int? maxLength;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;

  @override
  State<DuoTextField> createState() => _DuoTextFieldState();
}

class _DuoTextFieldState extends State<DuoTextField>
    with SingleTickerProviderStateMixin {
  late final AnimationController _shakeController;
  final FocusNode _focusNode = FocusNode();
  bool _focused = false;

  @override
  void initState() {
    super.initState();
    _shakeController = AnimationController(
      vsync: this,
      duration: DuoMotion.expressive,
    );
    _focusNode.addListener(() {
      if (mounted) {
        setState(() => _focused = _focusNode.hasFocus);
      }
    });
  }

  @override
  void didUpdateWidget(covariant DuoTextField oldWidget) {
    super.didUpdateWidget(oldWidget);
    final hasNewError = widget.errorText != null &&
        widget.errorText!.isNotEmpty &&
        widget.errorText != oldWidget.errorText;
    if (hasNewError && !DuoMotion.isDisabled(context)) {
      _shakeController.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _shakeController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.duoColors;
    final hasError = widget.errorText != null && widget.errorText!.isNotEmpty;
    final borderColor = hasError
        ? colors.danger
        : (_focused ? colors.info : colors.surfaceBorder);
    final glowColor = hasError
        ? colors.danger.withValues(alpha: 0.15)
        : colors.info.withValues(alpha: 0.15);

    return AnimatedBuilder(
      animation: _shakeController,
      builder: (context, child) {
        final t = _shakeController.value;
        final dx = t == 0 ? 0.0 : math.sin(t * math.pi * 4) * (1 - t) * 8;
        return Transform.translate(offset: Offset(dx, 0), child: child);
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (widget.label != null) ...[
            Text(
              widget.label!.toUpperCase(),
              style: DuoTypography.caption.copyWith(color: colors.textSecondary),
            ),
            const SizedBox(height: DuoSpacing.s2),
          ],
          AnimatedContainer(
            duration: DuoMotion.resolve(context, DuoMotion.micro),
            constraints: const BoxConstraints(
              minHeight: DuoSpacing.minTouchTarget,
            ),
            decoration: BoxDecoration(
              color: widget.enabled ? colors.surfaceBase : colors.surfaceSunken,
              borderRadius: DuoRadius.borderSm,
              border: Border.all(color: borderColor, width: 2),
              boxShadow: _focused
                  ? [
                      BoxShadow(
                        color: glowColor,
                        spreadRadius: 4,
                        blurRadius: 0,
                      ),
                    ]
                  : null,
            ),
            child: Row(
              children: [
                if (widget.leadingIcon != null) ...[
                  const SizedBox(width: DuoSpacing.s3),
                  Icon(
                    widget.leadingIcon,
                    size: DuoIconSize.md,
                    color: hasError
                        ? colors.danger
                        : (_focused ? colors.info : colors.textSecondary),
                  ),
                ],
                Expanded(
                  child: TextField(
                    controller: widget.controller,
                    focusNode: _focusNode,
                    enabled: widget.enabled,
                    obscureText: widget.obscureText,
                    autofocus: widget.autofocus,
                    maxLength: widget.maxLength,
                    keyboardType: widget.keyboardType,
                    textInputAction: widget.textInputAction,
                    onChanged: widget.onChanged,
                    onSubmitted: widget.onSubmitted,
                    style: DuoTypography.body.copyWith(
                      color: widget.enabled
                          ? colors.textPrimary
                          : colors.textTertiary,
                    ),
                    decoration: InputDecoration(
                      counterText: '',
                      border: InputBorder.none,
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: DuoSpacing.s4,
                        vertical: 13,
                      ),
                      hintText: widget.hintText,
                      hintStyle: DuoTypography.body.copyWith(
                        color: colors.textTertiary,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (hasError) ...[
            const SizedBox(height: DuoSpacing.s1),
            Text(
              widget.errorText!,
              style: DuoTypography.body.copyWith(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: colors.dangerText,
              ),
            ),
          ] else if (widget.helperText != null) ...[
            const SizedBox(height: DuoSpacing.s1),
            Text(
              widget.helperText!,
              style: DuoTypography.body.copyWith(
                fontSize: 12.5,
                color: colors.textSecondary,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Multi-line text input with live bottom-right character counter and warning/limit states.
class DuoTextArea extends StatefulWidget {
  const DuoTextArea({
    super.key,
    this.label,
    this.controller,
    this.hintText,
    this.maxLength = 200,
    this.minLines = 3,
    this.maxLines = 5,
    this.enabled = true,
    this.onChanged,
  });

  final String? label;
  final TextEditingController? controller;
  final String? hintText;
  final int maxLength;
  final int minLines;
  final int maxLines;
  final bool enabled;
  final ValueChanged<String>? onChanged;

  @override
  State<DuoTextArea> createState() => _DuoTextAreaState();
}

class _DuoTextAreaState extends State<DuoTextArea> {
  late final TextEditingController _controller;
  final FocusNode _focusNode = FocusNode();
  bool _focused = false;
  int _length = 0;

  @override
  void initState() {
    super.initState();
    _controller = widget.controller ?? TextEditingController();
    _length = _controller.text.length;
    _controller.addListener(_onTextChanged);
    _focusNode.addListener(() {
      if (mounted) setState(() => _focused = _focusNode.hasFocus);
    });
  }

  void _onTextChanged() {
    if (mounted && _length != _controller.text.length) {
      setState(() => _length = _controller.text.length);
    }
  }

  @override
  void dispose() {
    _controller.removeListener(_onTextChanged);
    if (widget.controller == null) {
      _controller.dispose();
    }
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.duoColors;
    final atLimit = _length >= widget.maxLength;
    final nearLimit = !atLimit && _length >= (widget.maxLength * 0.8);
    final counterColor = atLimit
        ? colors.dangerText
        : (nearLimit ? colors.warningText : colors.textTertiary);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (widget.label != null) ...[
          Text(
            widget.label!.toUpperCase(),
            style: DuoTypography.caption.copyWith(color: colors.textSecondary),
          ),
          const SizedBox(height: DuoSpacing.s2),
        ],
        AnimatedContainer(
          duration: DuoMotion.resolve(context, DuoMotion.micro),
          decoration: BoxDecoration(
            color: widget.enabled ? colors.surfaceBase : colors.surfaceSunken,
            borderRadius: DuoRadius.borderSm,
            border: Border.all(
              color: _focused ? colors.info : colors.surfaceBorder,
              width: 2,
            ),
            boxShadow: _focused
                ? [
                    BoxShadow(
                      color: colors.info.withValues(alpha: 0.15),
                      spreadRadius: 4,
                      blurRadius: 0,
                    ),
                  ]
                : null,
          ),
          child: Stack(
            children: [
              TextField(
                controller: _controller,
                focusNode: _focusNode,
                enabled: widget.enabled,
                maxLength: widget.maxLength,
                minLines: widget.minLines,
                maxLines: widget.maxLines,
                onChanged: widget.onChanged,
                style: DuoTypography.body.copyWith(color: colors.textPrimary),
                decoration: InputDecoration(
                  counterText: '',
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.fromLTRB(
                    DuoSpacing.s4,
                    13,
                    DuoSpacing.s4,
                    DuoSpacing.s8,
                  ),
                  hintText: widget.hintText,
                  hintStyle: DuoTypography.body.copyWith(
                    color: colors.textTertiary,
                  ),
                ),
              ),
              Positioned(
                right: 14,
                bottom: 10,
                child: IgnorePointer(
                  child: Text(
                    '$_length / ${widget.maxLength}',
                    style: DuoTypography.caption.copyWith(
                      fontSize: 11,
                      letterSpacing: 0.2,
                      color: counterColor,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class DuoSelectOption<T> {
  const DuoSelectOption({required this.value, required this.label});

  final T value;
  final String label;
}

/// Custom dropdown select with squish trigger, rotating chevron, clipped slide menu
/// (`easeCelebration`), staggered options, and popping checkmark.
class DuoSelect<T> extends StatefulWidget {
  const DuoSelect({
    super.key,
    required this.options,
    required this.value,
    required this.onChanged,
    this.label,
    this.placeholder = 'Select an option',
  });

  final List<DuoSelectOption<T>> options;
  final T? value;
  final ValueChanged<T> onChanged;
  final String? label;
  final String placeholder;

  @override
  State<DuoSelect<T>> createState() => _DuoSelectState<T>();
}

class _DuoSelectState<T> extends State<DuoSelect<T>>
    with SingleTickerProviderStateMixin {
  final LayerLink _layerLink = LayerLink();
  OverlayEntry? _overlayEntry;
  late final AnimationController _menuController;
  bool _isOpen = false;
  bool _isPressed = false;

  @override
  void initState() {
    super.initState();
    _menuController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 550),
      reverseDuration: const Duration(milliseconds: 400),
    );
  }

  @override
  void dispose() {
    _removeOverlay();
    _menuController.dispose();
    super.dispose();
  }

  void _toggle() {
    if (_isOpen) {
      _close();
    } else {
      _open();
    }
  }

  void _open() {
    final overlay = Overlay.of(context);
    final renderBox = context.findRenderObject() as RenderBox?;
    final width = renderBox?.size.width ?? 280;

    _overlayEntry = OverlayEntry(
      builder: (overlayContext) {
        final colors = context.duoColors;
        return Stack(
          children: [
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onTap: _close,
              ),
            ),
            CompositedTransformFollower(
              link: _layerLink,
              showWhenUnlinked: false,
              offset: Offset(0, (renderBox?.size.height ?? 52) + 8),
              child: Material(
                color: Colors.transparent,
                child: SizedBox(
                  width: width,
                  child: ClipRect(
                    child: AnimatedBuilder(
                      animation: _menuController,
                      builder: (context, child) {
                        final curve = _menuController.status ==
                                AnimationStatus.reverse
                            ? DuoMotion.easeExpressive
                            : DuoMotion.easeCelebration;
                        final t = DuoMotion.isDisabled(context)
                            ? 1.0
                            : curve.transform(_menuController.value);
                        return FractionalTranslation(
                          translation: Offset(0, -(1.0 - t)),
                          child: child,
                        );
                      },
                      child: Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: colors.surfaceOverlay,
                          borderRadius: DuoRadius.borderSm,
                          border:
                              Border.all(color: colors.surfaceBorder, width: 2),
                          boxShadow: DuoElevation.overlay(colors),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children:
                              List.generate(widget.options.length, (index) {
                            final opt = widget.options[index];
                            final selected = opt.value == widget.value;
                            return _StaggeredSelectOption(
                              label: opt.label,
                              selected: selected,
                              index: index,
                              animation: _menuController,
                              onTap: () {
                                widget.onChanged(opt.value);
                                _close();
                              },
                            );
                          }),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );

    overlay.insert(_overlayEntry!);
    setState(() => _isOpen = true);
    if (DuoMotion.isDisabled(context)) {
      _menuController.value = 1.0;
    } else {
      _menuController.forward(from: 0);
    }
  }

  Future<void> _close() async {
    if (!_isOpen) return;
    setState(() => _isOpen = false);
    if (!DuoMotion.isDisabled(context)) {
      await _menuController.reverse();
    }
    _removeOverlay();
  }

  void _removeOverlay() {
    _overlayEntry?.remove();
    _overlayEntry = null;
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.duoColors;
    final selectedOption = widget.options
        .cast<DuoSelectOption<T>?>()
        .firstWhere((o) => o?.value == widget.value, orElse: () => null);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (widget.label != null) ...[
          Text(
            widget.label!.toUpperCase(),
            style: DuoTypography.caption.copyWith(color: colors.textSecondary),
          ),
          const SizedBox(height: DuoSpacing.s2),
        ],
        CompositedTransformTarget(
          link: _layerLink,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: (_) => setState(() => _isPressed = true),
            onTapUp: (_) => setState(() => _isPressed = false),
            onTapCancel: () => setState(() => _isPressed = false),
            onTap: _toggle,
            child: AnimatedScale(
              scale: _isPressed ? 0.96 : 1.0,
              duration: DuoMotion.resolve(context, DuoMotion.micro),
              curve: DuoMotion.easeExpressive,
              child: AnimatedContainer(
                duration: DuoMotion.resolve(context, DuoMotion.micro),
                constraints: const BoxConstraints(
                  minHeight: DuoSpacing.minTouchTarget,
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: DuoSpacing.s4,
                  vertical: 13,
                ),
                decoration: BoxDecoration(
                  color: colors.surfaceBase,
                  borderRadius: DuoRadius.borderSm,
                  border: Border.all(
                    color: _isOpen ? colors.info : colors.surfaceBorder,
                    width: 2,
                  ),
                  boxShadow: _isOpen
                      ? [
                          BoxShadow(
                            color: colors.info.withValues(alpha: 0.15),
                            spreadRadius: 4,
                            blurRadius: 0,
                          ),
                        ]
                      : null,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        selectedOption?.label ?? widget.placeholder,
                        overflow: TextOverflow.ellipsis,
                        style: DuoTypography.body.copyWith(
                          color: selectedOption != null
                              ? colors.textPrimary
                              : colors.textTertiary,
                        ),
                      ),
                    ),
                    const SizedBox(width: DuoSpacing.s3),
                    AnimatedRotation(
                      turns: _isOpen ? 0.5 : 0.0,
                      duration: DuoMotion.resolve(
                        context,
                        const Duration(milliseconds: 500),
                      ),
                      curve: DuoMotion.easeCelebration,
                      child: Icon(
                        LucideIcons.chevronDown,
                        size: DuoIconSize.sm,
                        color: _isOpen ? colors.info : colors.textTertiary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _StaggeredSelectOption extends StatelessWidget {
  const _StaggeredSelectOption({
    required this.label,
    required this.selected,
    required this.index,
    required this.animation,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final int index;
  final Animation<double> animation;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.duoColors;
    final start = (index * 0.08).clamp(0.0, 0.5);
    final end = (start + 0.5).clamp(0.1, 1.0);

    return AnimatedBuilder(
      animation: animation,
      builder: (context, child) {
        final raw = ((animation.value - start) / (end - start)).clamp(0.0, 1.0);
        final t = DuoMotion.isDisabled(context)
            ? 1.0
            : DuoMotion.easeCelebration.transform(raw);
        return Transform.translate(
          offset: Offset(0, -15 * (1 - t)),
          child: child,
        );
      },
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: selected ? colors.brandPrimaryPale : Colors.transparent,
            borderRadius: const BorderRadius.all(Radius.circular(8)),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: DuoTypography.body.copyWith(
                    fontSize: 14,
                    color: selected
                        ? (colors.isDark
                            ? colors.successText
                            : colors.brandPrimaryDeep)
                        : colors.textPrimary,
                  ),
                ),
              ),
              AnimatedScale(
                scale: selected ? 1.0 : 0.0,
                duration: DuoMotion.resolve(
                  context,
                  const Duration(milliseconds: 500),
                ),
                curve: DuoMotion.easeCelebration,
                child: Icon(
                  LucideIcons.check,
                  size: DuoIconSize.sm,
                  color: colors.isDark
                      ? colors.successText
                      : colors.brandPrimaryDeep,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Pill slider track (16px with inset lip) + custom 28px blob thumb that morphs
/// while dragging, bounces on track tap-to-jump, and displays a floating value bubble.
class DuoSlider extends StatefulWidget {
  const DuoSlider({
    super.key,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
    this.divisions,
    this.label,
    this.valueFormatter,
    this.enabled = true,
  });

  final double value;
  final double min;
  final double max;
  final ValueChanged<double>? onChanged;
  final int? divisions;
  final String? label;
  final String Function(double)? valueFormatter;
  final bool enabled;

  @override
  State<DuoSlider> createState() => _DuoSliderState();
}

class _DuoSliderState extends State<DuoSlider> with TickerProviderStateMixin {
  late final AnimationController _dragMorphController;
  late final AnimationController _settleController;
  late final AnimationController _slideController;
  double _slideFrom = 0;
  double _slideTo = 0;
  bool _isDragging = false;
  bool _isBouncing = false;

  @override
  void initState() {
    super.initState();
    _slideFrom = widget.value;
    _slideTo = widget.value;
    _dragMorphController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );
    _settleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 620),
    );
    _settleController.addStatusListener((status) {
      if (status == AnimationStatus.completed && mounted) {
        setState(() => _isBouncing = false);
      }
    });
    _slideController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
  }

  @override
  void dispose() {
    _dragMorphController.dispose();
    _settleController.dispose();
    _slideController.dispose();
    super.dispose();
  }

  double get _currentVisualValue {
    if (_slideController.isAnimating) {
      final eased = Curves.easeOutCubic.transform(_slideController.value);
      return (_slideFrom + (_slideTo - _slideFrom) * eased)
          .clamp(widget.min, widget.max);
    }
    return widget.value.clamp(widget.min, widget.max);
  }

  double _snapValue(double raw) {
    final clamped = raw.clamp(widget.min, widget.max);
    if (widget.divisions == null || widget.divisions! <= 0) return clamped;
    final step = (widget.max - widget.min) / widget.divisions!;
    final snapped =
        widget.min + ((clamped - widget.min) / step).round() * step;
    return snapped.clamp(widget.min, widget.max);
  }

  void _triggerSettleBounce() {
    if (DuoMotion.isDisabled(context)) return;
    setState(() => _isBouncing = true);
    _settleController.forward(from: 0);
  }

  void _updateFromLocalX(double localX, double width, {required bool isTap}) {
    if (!widget.enabled || widget.onChanged == null || width <= 28) return;
    final pct = ((localX - 14) / (width - 28)).clamp(0.0, 1.0);
    final next = _snapValue(widget.min + pct * (widget.max - widget.min));

    if (isTap && !DuoMotion.isDisabled(context)) {
      _slideFrom = _currentVisualValue;
      _slideTo = next;
      _slideController.forward(from: 0);
      _triggerSettleBounce();
    } else {
      _slideController.stop();
    }

    widget.onChanged!(next);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.duoColors;
    final active = widget.enabled && widget.onChanged != null;
    final clamped = widget.value.clamp(widget.min, widget.max);
    final formatted = widget.valueFormatter != null
        ? widget.valueFormatter!(clamped)
        : clamped.round().toString();

    return Semantics(
      slider: true,
      enabled: active,
      label: widget.label,
      value: formatted,
      child: AnimatedBuilder(
        animation: _slideController,
        builder: (context, _) {
          final visualValue = _currentVisualValue;
          final pct = widget.max > widget.min
              ? ((visualValue - widget.min) / (widget.max - widget.min))
                  .clamp(0.0, 1.0)
              : 0.0;
          final bubbleFormatted = widget.valueFormatter != null
              ? widget.valueFormatter!(visualValue)
              : visualValue.round().toString();

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (widget.label != null) ...[
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      widget.label!.toUpperCase(),
                      style: DuoTypography.caption.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                    Text(
                      formatted,
                      style: DuoTypography.bodyBold.copyWith(
                        color: active
                            ? colors.brandPrimaryDeep
                            : colors.textTertiary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: DuoSpacing.s1),
              ],
              LayoutBuilder(
                builder: (context, constraints) {
                  final width = constraints.maxWidth;
                  final thumbCenter =
                      14.0 + (width - 28.0).clamp(0.0, width) * pct;
                  final bubbleCenter = thumbCenter.clamp(
                    28.0,
                    math.max(28.0, width - 28.0),
                  );
                  final showBubble =
                      _isDragging || _isBouncing || _slideController.isAnimating;

                  return GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTapDown: active
                        ? (d) => _updateFromLocalX(
                              d.localPosition.dx,
                              width,
                              isTap: true,
                            )
                        : null,
                    onHorizontalDragStart: active
                        ? (d) {
                            _slideController.stop();
                            setState(() => _isDragging = true);
                            if (!DuoMotion.isDisabled(context)) {
                              _dragMorphController.repeat(reverse: true);
                            }
                            _updateFromLocalX(
                              d.localPosition.dx,
                              width,
                              isTap: false,
                            );
                          }
                        : null,
                    onHorizontalDragUpdate: active
                        ? (d) => _updateFromLocalX(
                              d.localPosition.dx,
                              width,
                              isTap: false,
                            )
                        : null,
                    onHorizontalDragEnd: active
                        ? (_) {
                            _dragMorphController.stop();
                            setState(() => _isDragging = false);
                            _triggerSettleBounce();
                          }
                        : null,
                    onHorizontalDragCancel: active
                        ? () {
                            _dragMorphController.stop();
                            setState(() => _isDragging = false);
                            _triggerSettleBounce();
                          }
                        : null,
                    child: SizedBox(
                      height: DuoSpacing.minTouchTarget,
                      child: Stack(
                        clipBehavior: Clip.none,
                        alignment: Alignment.centerLeft,
                        children: [
                          // 16px Pill Track with inset bottom lip
                          Positioned(
                            left: 14,
                            right: 14,
                            child: Container(
                              height: 16,
                              decoration: BoxDecoration(
                                color: colors.surfaceBorder,
                                borderRadius: DuoRadius.borderPill,
                              ),
                              child: Align(
                                alignment: Alignment.centerLeft,
                                child: FractionallySizedBox(
                                  widthFactor: pct,
                                  child: Container(
                                    height: 16,
                                    decoration: BoxDecoration(
                                      color: active
                                          ? colors.brandPrimary
                                          : colors.textTertiary,
                                      borderRadius: DuoRadius.borderPill,
                                      border: active
                                          ? Border(
                                              bottom: BorderSide(
                                                color: colors.brandPrimaryDeep,
                                                width: 2,
                                              ),
                                            )
                                          : null,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          // Floating value bubble above thumb while dragging/sliding/bouncing
                          Positioned(
                            left: bubbleCenter - 32,
                            top: -28,
                            child: IgnorePointer(
                              child: AnimatedOpacity(
                                opacity: showBubble ? 1.0 : 0.0,
                                duration:
                                    DuoMotion.resolve(context, DuoMotion.micro),
                                child: AnimatedScale(
                                  scale: showBubble ? 1.0 : 0.8,
                                  duration: DuoMotion.resolve(
                                    context,
                                    DuoMotion.standard,
                                  ),
                                  curve: DuoMotion.easeExpressive,
                                  child: SizedBox(
                                    width: 64,
                                    child: Center(
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 4,
                                        ),
                                        decoration: BoxDecoration(
                                          color: colors.brandPrimary,
                                          borderRadius: const BorderRadius.all(
                                            Radius.circular(8),
                                          ),
                                        ),
                                        child: Text(
                                          bubbleFormatted,
                                          style: DuoTypography.caption.copyWith(
                                            fontSize: 12,
                                            letterSpacing: 0.2,
                                            color: colors.textOnBrand,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          // Visual 28px blob thumb
                          Positioned(
                            left: thumbCenter - 14,
                        child: AnimatedBuilder(
                          animation: Listenable.merge([
                            _dragMorphController,
                            _settleController,
                          ]),
                          builder: (context, child) {
                            double sx = 1.0;
                            double sy = 1.0;
                            if (_isDragging &&
                                !DuoMotion.isDisabled(context)) {
                              final t = _dragMorphController.value;
                              sx = 1.22 + 0.06 * t;
                              sy = 0.82 - 0.04 * t;
                            } else if (_isBouncing &&
                                !DuoMotion.isDisabled(context)) {
                              final t = _settleController.value;
                              if (t < 0.25) {
                                final k = t / 0.25;
                                sx = 1 + 0.45 * k;
                                sy = 1 - 0.4 * k;
                              } else if (t < 0.5) {
                                final k = (t - 0.25) / 0.25;
                                sx = 1.45 - 0.67 * k;
                                sy = 0.6 + 0.72 * k;
                              } else if (t < 0.72) {
                                final k = (t - 0.5) / 0.22;
                                sx = 0.78 + 0.38 * k;
                                sy = 1.32 - 0.44 * k;
                              } else {
                                final k = (t - 0.72) / 0.28;
                                sx = 1.16 - 0.16 * k;
                                sy = 0.88 + 0.12 * k;
                              }
                            }
                            return Transform.scale(
                              scaleX: sx,
                              scaleY: sy,
                              child: child,
                            );
                          },
                          child: Container(
                            width: 28,
                            height: 28,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: active
                                  ? colors.brandPrimary
                                  : colors.textTertiary,
                              border: Border.all(
                                color: colors.isDark
                                    ? colors.surfaceSunken
                                    : colors.surfaceBase,
                                width: 3,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: active
                                      ? colors.brandPrimaryDeep
                                      : colors.surfaceBorderStrong,
                                  offset: const Offset(0, 3),
                                  blurRadius: 0,
                                ),
                                BoxShadow(
                                  color: colors.surfaceBorder,
                                  spreadRadius: 2,
                                  blurRadius: 0,
                                ),
                                if (_isDragging)
                                  BoxShadow(
                                    color: colors.brandPrimary
                                        .withValues(alpha: 0.15),
                                    spreadRadius: 12,
                                    blurRadius: 0,
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      );
        },
      ),
    );
  }
}
