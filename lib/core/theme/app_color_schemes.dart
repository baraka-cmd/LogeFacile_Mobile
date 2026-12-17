import 'package:flutter/material.dart';

import '../constants/app_colors.dart';

/// Deux palettes Material 3 explicites. Les rôles sont préférés aux couleurs
/// littérales dans les widgets afin que le contraste suive le thème actif.
abstract final class AppColorSchemes {
  static const Color lightBackground = Color(0xFFFFFFFF);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightSurfaceLow = Color(0xFFFAFAFA);
  static const Color lightSurfaceContainer = Color(0xFFF7F7F7);
  static const Color lightSurfaceHigh = Color(0xFFF2F2F2);
  static const Color lightSurfaceHighest = Color(0xFFEDEDED);
  static const Color lightText = Color(0xFF171717);
  static const Color lightTextSecondary = Color(0xFF666666);
  static const Color lightOutline = Color(0xFFE7E7E7);

  static const Color darkBackground = Color(0xFF121212);
  static const Color darkSurface = Color(0xFF1E1E1E);
  static const Color darkSurfaceLow = Color(0xFF191919);
  static const Color darkSurfaceContainer = Color(0xFF1E1E1E);
  static const Color darkSurfaceHigh = Color(0xFF252525);
  static const Color darkSurfaceHighest = Color(0xFF292929);
  static const Color darkText = Color(0xFFFFFFFF);
  static const Color darkTextSecondary = Color(0xFFE0E0E0);
  static const Color darkTextMuted = Color(0xFFA3A3A3);
  static const Color darkOutline = Color(0xFF383838);

  static final ColorScheme light = ColorScheme.fromSeed(
    seedColor: AppColors.primary,
    brightness: Brightness.light,
  ).copyWith(
    primary: AppColors.primary,
    onPrimary: const Color(0xFF171717),
    primaryContainer: const Color(0xFFFFF4D8),
    onPrimaryContainer: const Color(0xFF493300),
    secondary: const Color(0xFF333333),
    onSecondary: Colors.white,
    secondaryContainer: const Color(0xFFEDEDED),
    onSecondaryContainer: const Color(0xFF262626),
    error: AppColors.error,
    onError: Colors.white,
    errorContainer: const Color(0xFFFEE4E2),
    onErrorContainer: const Color(0xFF912018),
    surface: lightSurface,
    onSurface: lightText,
    onSurfaceVariant: lightTextSecondary,
    surfaceContainerLowest: lightBackground,
    surfaceContainerLow: lightSurfaceLow,
    surfaceContainer: lightSurfaceContainer,
    surfaceContainerHigh: lightSurfaceHigh,
    surfaceContainerHighest: lightSurfaceHighest,
    outline: const Color(0xFF8A8A8A),
    outlineVariant: lightOutline,
    shadow: const Color(0xFF171717),
    scrim: const Color(0x99000000),
  );

  static final ColorScheme dark = ColorScheme.fromSeed(
    seedColor: AppColors.primary,
    brightness: Brightness.dark,
  ).copyWith(
    primary: AppColors.primary,
    onPrimary: const Color(0xFF171717),
    primaryContainer: const Color(0xFF332A18),
    onPrimaryContainer: const Color(0xFFFFE0A3),
    secondary: const Color(0xFFE0E0E0),
    onSecondary: const Color(0xFF171717),
    secondaryContainer: const Color(0xFF292929),
    onSecondaryContainer: const Color(0xFFE0E0E0),
    error: const Color(0xFFFF8A80),
    onError: const Color(0xFF5C1D19),
    errorContainer: const Color(0xFF5C1D19),
    onErrorContainer: const Color(0xFFFFDAD6),
    surface: darkSurface,
    onSurface: darkText,
    onSurfaceVariant: darkTextSecondary,
    surfaceContainerLowest: darkBackground,
    surfaceContainerLow: darkSurfaceLow,
    surfaceContainer: darkSurfaceContainer,
    surfaceContainerHigh: darkSurfaceHigh,
    surfaceContainerHighest: darkSurfaceHighest,
    outline: const Color(0xFF858585),
    outlineVariant: darkOutline,
    shadow: Colors.black,
    scrim: Colors.black,
  );
}
