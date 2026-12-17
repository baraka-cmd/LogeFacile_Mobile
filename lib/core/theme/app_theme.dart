import 'package:flutter/material.dart';

import '../constants/app_colors.dart';

/// Thèmes communs aux espaces propriétaire, locataire et administration.
abstract final class AppTheme {
  /// Couleurs de surface adaptatives : les widgets ne doivent pas figer le blanc
  /// lorsqu'ils doivent suivre le mode clair/sombre.
  static Color backgroundOf(BuildContext context) =>
      Theme.of(context).scaffoldBackgroundColor;

  static Color surfaceOf(BuildContext context) =>
      Theme.of(context).colorScheme.surface;

  static Color mutedSurfaceOf(BuildContext context) =>
      Theme.of(context).colorScheme.surfaceContainerHighest;

  static Color accentSurfaceOf(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
          ? AppColors.darkAccentSoft
          : AppColors.accentSoft;

  static Color borderOf(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
          ? AppColors.darkBorder
          : AppColors.border;

  static Color textPrimaryOf(BuildContext context) =>
      Theme.of(context).colorScheme.onSurface;

  static Color textSecondaryOf(BuildContext context) =>
      Theme.of(context).colorScheme.onSurfaceVariant;

  static const String _fontFamily = 'Poppins';

  static ThemeData get lightTheme {
    final scheme = const ColorScheme.light(
      primary: AppColors.accent,
      onPrimary: AppColors.black,
      secondary: AppColors.accentPressed,
      onSecondary: AppColors.black,
      error: AppColors.danger,
      onError: AppColors.white,
      surface: AppColors.white,
      onSurface: AppColors.black,
    ).copyWith(
      primaryContainer: AppColors.accentSoft,
      onPrimaryContainer: AppColors.black,
      secondaryContainer: AppColors.accentSoft,
      onSecondaryContainer: AppColors.black,
      tertiary: AppColors.textSecondary,
      onTertiary: AppColors.white,
      tertiaryContainer: AppColors.surfaceMuted,
      onTertiaryContainer: AppColors.black,
      surfaceContainerHighest: AppColors.surfaceMuted,
      onSurfaceVariant: AppColors.textSecondary,
      outline: AppColors.border,
      outlineVariant: AppColors.surfaceMuted,
      surfaceTint: AppColors.accent,
      inverseSurface: AppColors.black,
      onInverseSurface: AppColors.white,
      inversePrimary: AppColors.accent,
      errorContainer: AppColors.dangerSoft,
      onErrorContainer: AppColors.danger,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: scheme,
      primaryColor: AppColors.accent,
      scaffoldBackgroundColor: AppColors.white,
      canvasColor: AppColors.white,
      fontFamily: _fontFamily,
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.white,
        foregroundColor: AppColors.black,
        surfaceTintColor: AppColors.white,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(fontFamily: _fontFamily, fontSize: 18, fontWeight: FontWeight.w600, color: AppColors.black),
        iconTheme: IconThemeData(color: AppColors.black, size: 22),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.accent,
          foregroundColor: AppColors.black,
          disabledBackgroundColor: AppColors.surfaceMuted,
          disabledForegroundColor: AppColors.textMuted,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: const TextStyle(fontFamily: _fontFamily, fontSize: 14, fontWeight: FontWeight.w600),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          backgroundColor: AppColors.white,
          foregroundColor: AppColors.black,
          side: const BorderSide(color: AppColors.border),
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: const TextStyle(fontFamily: _fontFamily, fontSize: 14, fontWeight: FontWeight.w600),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.black,
          textStyle: const TextStyle(fontFamily: _fontFamily, fontSize: 14, fontWeight: FontWeight.w600),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.white,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.border)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.border)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.accentPressed, width: 2)),
        errorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.danger)),
        focusedErrorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.danger, width: 2)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        labelStyle: const TextStyle(fontFamily: _fontFamily, fontSize: 14, color: AppColors.textSecondary),
        hintStyle: const TextStyle(fontFamily: _fontFamily, fontSize: 13, color: AppColors.textMuted),
        errorStyle: const TextStyle(fontFamily: _fontFamily, fontSize: 12, color: AppColors.danger),
        prefixIconColor: AppColors.textSecondary,
        suffixIconColor: AppColors.textSecondary,
      ),
      cardTheme: CardThemeData(
        color: AppColors.white,
        surfaceTintColor: AppColors.white,
        elevation: 0,
        shadowColor: AppColors.black.withValues(alpha: 0.05),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: const BorderSide(color: AppColors.border)),
        margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: AppColors.white,
        indicatorColor: AppColors.accentSoft,
        surfaceTintColor: AppColors.white,
        elevation: 0,
        labelTextStyle: WidgetStateProperty.resolveWith((states) => TextStyle(
          fontFamily: _fontFamily,
          fontSize: 11,
          fontWeight: states.contains(WidgetState.selected) ? FontWeight.w600 : FontWeight.w400,
          color: states.contains(WidgetState.selected) ? AppColors.black : AppColors.textMuted,
        )),
        iconTheme: WidgetStateProperty.resolveWith((states) => IconThemeData(
          color: states.contains(WidgetState.selected) ? AppColors.black : AppColors.textMuted,
        )),
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: AppColors.white,
        selectedItemColor: AppColors.black,
        unselectedItemColor: AppColors.textMuted,
        type: BottomNavigationBarType.fixed,
        elevation: 8,
      ),
      drawerTheme: const DrawerThemeData(backgroundColor: AppColors.white, surfaceTintColor: AppColors.white),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.white,
        surfaceTintColor: AppColors.white,
        elevation: 8,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        titleTextStyle: const TextStyle(fontFamily: _fontFamily, fontSize: 18, fontWeight: FontWeight.w600, color: AppColors.black),
        contentTextStyle: const TextStyle(fontFamily: _fontFamily, fontSize: 14, color: AppColors.textSecondary),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.white,
        surfaceTintColor: AppColors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.black,
        contentTextStyle: const TextStyle(fontFamily: _fontFamily, fontSize: 13, color: AppColors.white),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      dividerTheme: const DividerThemeData(color: AppColors.border, thickness: 1, space: 1),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith((states) => states.contains(WidgetState.selected) ? AppColors.accent : AppColors.white),
        checkColor: WidgetStateProperty.all(AppColors.black),
        side: const BorderSide(color: AppColors.borderStrong),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
      ),
      radioTheme: RadioThemeData(
        fillColor: WidgetStateProperty.resolveWith((states) => states.contains(WidgetState.selected) ? AppColors.accentPressed : AppColors.textMuted),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) => states.contains(WidgetState.selected) ? AppColors.black : AppColors.white),
        trackColor: WidgetStateProperty.resolveWith((states) => states.contains(WidgetState.selected) ? AppColors.accent : AppColors.border),
        trackOutlineColor: WidgetStateProperty.all(AppColors.border),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(color: AppColors.accentPressed, linearTrackColor: AppColors.surfaceMuted, circularTrackColor: AppColors.surfaceMuted),
      chipTheme: ChipThemeData(
        backgroundColor: AppColors.surfaceMuted,
        selectedColor: AppColors.accentSoft,
        labelStyle: const TextStyle(fontFamily: _fontFamily, fontSize: 13, color: AppColors.textSecondary),
        secondaryLabelStyle: const TextStyle(fontFamily: _fontFamily, fontSize: 13, color: AppColors.black),
        side: const BorderSide(color: AppColors.border),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      tabBarTheme: const TabBarThemeData(
        labelColor: AppColors.black,
        unselectedLabelColor: AppColors.textMuted,
        indicatorColor: AppColors.accent,
        labelStyle: TextStyle(fontFamily: _fontFamily, fontSize: 14, fontWeight: FontWeight.w600),
        unselectedLabelStyle: TextStyle(fontFamily: _fontFamily, fontSize: 14),
      ),
      listTileTheme: const ListTileThemeData(
        iconColor: AppColors.textSecondary,
        textColor: AppColors.black,
        subtitleTextStyle: TextStyle(fontFamily: _fontFamily, fontSize: 12, color: AppColors.textSecondary),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: AppColors.accent,
        foregroundColor: AppColors.black,
        elevation: 2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: AppColors.white,
        surfaceTintColor: AppColors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        textStyle: const TextStyle(fontFamily: _fontFamily, fontSize: 13, color: AppColors.black),
      ),
    );
  }

  static ThemeData get darkTheme {
    const darkSurface = AppColors.darkSurface;
    const darkBackground = AppColors.darkBackground;
    const darkBorder = AppColors.darkBorder;
    const darkText = AppColors.darkText;
    const darkMuted = AppColors.darkMuted;

    final scheme = const ColorScheme.dark(
      primary: AppColors.accent,
      onPrimary: AppColors.black,
      secondary: AppColors.accent,
      onSecondary: AppColors.black,
      error: AppColors.danger,
      onError: AppColors.white,
      surface: darkSurface,
      onSurface: darkText,
    ).copyWith(
      primaryContainer: AppColors.darkAccentSoft,
      onPrimaryContainer: darkText,
      secondaryContainer: AppColors.darkAccentSoft,
      onSecondaryContainer: darkText,
      tertiary: darkMuted,
      onTertiary: AppColors.black,
      tertiaryContainer: darkSurface,
      onTertiaryContainer: darkText,
      surfaceContainerHighest: darkSurface,
      onSurfaceVariant: darkMuted,
      outline: darkBorder,
      outlineVariant: darkBorder,
      surfaceTint: AppColors.accent,
      inverseSurface: darkText,
      onInverseSurface: AppColors.black,
      inversePrimary: AppColors.accentPressed,
      errorContainer: AppColors.darkDangerSoft,
      onErrorContainer: AppColors.darkDangerText,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: scheme,
      primaryColor: AppColors.accent,
      scaffoldBackgroundColor: darkBackground,
      canvasColor: darkBackground,
      fontFamily: _fontFamily,
      appBarTheme: const AppBarTheme(
        backgroundColor: darkBackground,
        foregroundColor: darkText,
        surfaceTintColor: darkBackground,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(fontFamily: _fontFamily, fontSize: 18, fontWeight: FontWeight.w600, color: darkText),
        iconTheme: IconThemeData(color: darkText, size: 22),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(backgroundColor: AppColors.accent, foregroundColor: AppColors.black, disabledBackgroundColor: darkBorder, disabledForegroundColor: darkMuted, elevation: 0, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(backgroundColor: darkSurface, foregroundColor: darkText, side: const BorderSide(color: darkBorder), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
      ),
      textButtonTheme: TextButtonThemeData(style: TextButton.styleFrom(foregroundColor: AppColors.accent)),
      cardTheme: CardThemeData(color: darkSurface, surfaceTintColor: darkSurface, elevation: 0, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: const BorderSide(color: darkBorder))),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: darkSurface,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: darkBorder)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: darkBorder)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.accent, width: 2)),
        errorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.danger)),
        labelStyle: const TextStyle(color: darkMuted),
        hintStyle: const TextStyle(color: darkMuted),
      ),
      navigationBarTheme: const NavigationBarThemeData(backgroundColor: darkSurface, indicatorColor: AppColors.darkAccentSoft, surfaceTintColor: darkSurface),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(backgroundColor: darkSurface, selectedItemColor: AppColors.accent, unselectedItemColor: darkMuted, type: BottomNavigationBarType.fixed),
      drawerTheme: const DrawerThemeData(backgroundColor: darkSurface, surfaceTintColor: darkSurface),
      dialogTheme: DialogThemeData(backgroundColor: darkSurface, surfaceTintColor: darkSurface, titleTextStyle: const TextStyle(fontFamily: _fontFamily, fontSize: 18, fontWeight: FontWeight.w600, color: darkText), contentTextStyle: const TextStyle(fontFamily: _fontFamily, fontSize: 14, color: darkMuted)),
      bottomSheetTheme: const BottomSheetThemeData(backgroundColor: darkSurface, surfaceTintColor: darkSurface),
      snackBarTheme: SnackBarThemeData(backgroundColor: darkSurface, contentTextStyle: const TextStyle(fontFamily: _fontFamily, color: darkText), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
      dividerTheme: const DividerThemeData(color: darkBorder, thickness: 1),
      checkboxTheme: CheckboxThemeData(fillColor: WidgetStateProperty.resolveWith((states) => states.contains(WidgetState.selected) ? AppColors.accent : darkSurface), checkColor: WidgetStateProperty.all(AppColors.black), side: const BorderSide(color: darkMuted)),
      radioTheme: RadioThemeData(fillColor: WidgetStateProperty.resolveWith((states) => states.contains(WidgetState.selected) ? AppColors.accent : darkMuted)),
      switchTheme: SwitchThemeData(thumbColor: WidgetStateProperty.resolveWith((states) => states.contains(WidgetState.selected) ? AppColors.accent : darkMuted), trackColor: WidgetStateProperty.resolveWith((states) => states.contains(WidgetState.selected) ? AppColors.darkAccentSoft : darkBorder)),
      progressIndicatorTheme: const ProgressIndicatorThemeData(color: AppColors.accent, linearTrackColor: darkBorder, circularTrackColor: darkBorder),
      tabBarTheme: const TabBarThemeData(labelColor: AppColors.accent, unselectedLabelColor: darkMuted, indicatorColor: AppColors.accent),
      listTileTheme: const ListTileThemeData(iconColor: darkMuted, textColor: darkText),
      floatingActionButtonTheme: FloatingActionButtonThemeData(backgroundColor: AppColors.accent, foregroundColor: AppColors.black, elevation: 2, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
      popupMenuTheme: PopupMenuThemeData(color: darkSurface, surfaceTintColor: darkSurface, textStyle: const TextStyle(fontFamily: _fontFamily, color: darkText)),
    );
  }
}
