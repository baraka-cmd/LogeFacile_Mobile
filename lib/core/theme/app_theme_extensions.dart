import 'package:flutter/material.dart';

import '../constants/app_colors.dart';

@immutable
class AppSemanticColors extends ThemeExtension<AppSemanticColors> {
  const AppSemanticColors({
    required this.success, required this.onSuccess, required this.successContainer,
    required this.warning, required this.onWarning, required this.warningContainer,
    required this.info, required this.onInfo, required this.infoContainer,
    required this.danger, required this.onDanger, required this.dangerContainer,
    required this.muted,
  });

  final Color success, onSuccess, successContainer;
  final Color warning, onWarning, warningContainer;
  final Color info, onInfo, infoContainer;
  final Color danger, onDanger, dangerContainer;
  final Color muted;

  static const light = AppSemanticColors(
    success: AppColors.textSecondary, onSuccess: AppColors.white,
    successContainer: AppColors.surfaceMuted,
    warning: AppColors.accent, onWarning: AppColors.black,
    warningContainer: AppColors.accentSoft,
    info: AppColors.textSecondary, onInfo: AppColors.white,
    infoContainer: AppColors.surfaceMuted,
    danger: AppColors.danger, onDanger: AppColors.white,
    dangerContainer: AppColors.dangerSoft, muted: AppColors.textMuted,
  );

  static const dark = AppSemanticColors(
    success: AppColors.darkText, onSuccess: AppColors.darkBackground,
    successContainer: AppColors.darkSurface,
    warning: AppColors.accent, onWarning: AppColors.black,
    warningContainer: AppColors.darkAccentSoft,
    info: AppColors.darkText, onInfo: AppColors.darkBackground,
    infoContainer: AppColors.darkSurface,
    danger: AppColors.darkDangerText, onDanger: AppColors.darkBackground,
    dangerContainer: AppColors.darkDangerSoft, muted: AppColors.darkMuted,
  );

  @override
  AppSemanticColors copyWith({
    Color? success, Color? onSuccess, Color? successContainer,
    Color? warning, Color? onWarning, Color? warningContainer,
    Color? info, Color? onInfo, Color? infoContainer,
    Color? danger, Color? onDanger, Color? dangerContainer, Color? muted,
  }) => AppSemanticColors(
    success: success ?? this.success, onSuccess: onSuccess ?? this.onSuccess,
    successContainer: successContainer ?? this.successContainer,
    warning: warning ?? this.warning, onWarning: onWarning ?? this.onWarning,
    warningContainer: warningContainer ?? this.warningContainer,
    info: info ?? this.info, onInfo: onInfo ?? this.onInfo,
    infoContainer: infoContainer ?? this.infoContainer,
    danger: danger ?? this.danger, onDanger: onDanger ?? this.onDanger,
    dangerContainer: dangerContainer ?? this.dangerContainer,
    muted: muted ?? this.muted,
  );

  @override
  AppSemanticColors lerp(ThemeExtension<AppSemanticColors>? other, double t) {
    if (other is! AppSemanticColors) return this;
    return AppSemanticColors(
      success: Color.lerp(success, other.success, t)!,
      onSuccess: Color.lerp(onSuccess, other.onSuccess, t)!,
      successContainer: Color.lerp(successContainer, other.successContainer, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      onWarning: Color.lerp(onWarning, other.onWarning, t)!,
      warningContainer: Color.lerp(warningContainer, other.warningContainer, t)!,
      info: Color.lerp(info, other.info, t)!,
      onInfo: Color.lerp(onInfo, other.onInfo, t)!,
      infoContainer: Color.lerp(infoContainer, other.infoContainer, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
      onDanger: Color.lerp(onDanger, other.onDanger, t)!,
      dangerContainer: Color.lerp(dangerContainer, other.dangerContainer, t)!,
      muted: Color.lerp(muted, other.muted, t)!,
    );
  }
}

extension AppThemeContext on BuildContext {
  /// Les widgets partagés restent sûrs même dans les thèmes de test, les
  /// thèmes locaux ou les intégrations qui n'enregistrent pas l'extension.
  AppSemanticColors get semanticColors {
    final theme = Theme.of(this);
    return theme.extension<AppSemanticColors>() ??
        (theme.brightness == Brightness.dark
            ? AppSemanticColors.dark
            : AppSemanticColors.light);
  }
}
