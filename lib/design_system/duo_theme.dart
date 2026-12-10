import 'package:flutter/material.dart';

import 'tokens/duo_colors.dart';
import 'tokens/duo_typography.dart';

/// Native Material 3 light and dark themes powered by `DuoColors` and bundled Nunito.
abstract final class DuoTheme {
  static ThemeData light() => _build(DuoColors.light, Brightness.light);

  static ThemeData dark() => _build(DuoColors.dark, Brightness.dark);

  static ThemeData _build(DuoColors colors, Brightness brightness) {
    final colorScheme = ColorScheme(
      brightness: brightness,
      primary: colors.brandPrimary,
      onPrimary: colors.textOnBrand,
      secondary: colors.info,
      onSecondary: colors.textOnBrand,
      error: colors.danger,
      onError: colors.textOnBrand,
      surface: colors.surfaceBase,
      onSurface: colors.textPrimary,
      outline: colors.surfaceBorder,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      fontFamily: DuoTypography.fontFamily,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: colors.surfaceSunken,
      textTheme: TextTheme(
        displayLarge: DuoTypography.display.copyWith(color: colors.textPrimary),
        headlineLarge: DuoTypography.h1.copyWith(color: colors.textPrimary),
        headlineMedium: DuoTypography.h2.copyWith(color: colors.textPrimary),
        bodyLarge: DuoTypography.bodyBold.copyWith(color: colors.textPrimary),
        bodyMedium: DuoTypography.body.copyWith(color: colors.textPrimary),
        labelLarge: DuoTypography.button.copyWith(color: colors.textOnBrand),
        labelSmall: DuoTypography.caption.copyWith(color: colors.textSecondary),
      ),
      extensions: [colors],
    );
  }
}
