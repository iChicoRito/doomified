import 'package:flutter/material.dart';

import 'duo_colors.dart';

/// Strict 4dp spacing scale (4..48) and 48dp minimum touch target.
abstract final class DuoSpacing {
  static const double s1 = 4;
  static const double s2 = 8;
  static const double s3 = 12;
  static const double s4 = 16;
  static const double s5 = 20;
  static const double s6 = 24;
  static const double s8 = 32;
  static const double s10 = 40;
  static const double s12 = 48;

  static const double minTouchTarget = 48;
}

/// 3-tier corner radius tokens (`10dp` sm / `16dp` md / pill).
abstract final class DuoRadius {
  static const double sm = 10;
  static const double md = 16;
  static const double pill = 9999;

  static const BorderRadius borderSm = BorderRadius.all(Radius.circular(sm));
  static const BorderRadius borderMd = BorderRadius.all(Radius.circular(md));
  static const BorderRadius borderPill = BorderRadius.all(Radius.circular(pill));
}

/// 3-tier icon size tokens (`16` / `20` / `24dp`).
abstract final class DuoIconSize {
  static const double sm = 16;
  static const double md = 20;
  static const double lg = 24;
}

/// 4-tier elevation shadows (`content`, `overlay`, `dialog`, `transient`).
abstract final class DuoElevation {
  static List<BoxShadow> content(DuoColors colors) => [
        BoxShadow(
          color: colors.elevationLip,
          offset: const Offset(0, 2),
          blurRadius: 0,
        ),
      ];

  static List<BoxShadow> overlay(DuoColors colors) => [
        BoxShadow(
          color: colors.elevationLip,
          offset: const Offset(0, 4),
          blurRadius: 0,
        ),
        BoxShadow(
          color: Colors.black.withValues(alpha: colors.isDark ? 0.4 : 0.06),
          offset: const Offset(0, 8),
          blurRadius: 24,
        ),
      ];

  static List<BoxShadow> dialog(DuoColors colors) => [
        BoxShadow(
          color: colors.elevationLip,
          offset: const Offset(0, 8),
          blurRadius: 0,
        ),
        BoxShadow(
          color: Colors.black.withValues(alpha: colors.isDark ? 0.6 : 0.14),
          offset: const Offset(0, 24),
          blurRadius: 48,
        ),
      ];

  static List<BoxShadow> transient(DuoColors colors) => [
        BoxShadow(
          color: colors.elevationLip,
          offset: const Offset(0, 6),
          blurRadius: 0,
        ),
        BoxShadow(
          color: Colors.black.withValues(alpha: colors.isDark ? 0.5 : 0.10),
          offset: const Offset(0, 12),
          blurRadius: 32,
        ),
      ];
}
