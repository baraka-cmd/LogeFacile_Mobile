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
    success: Color(0xFF16845B), onSuccess: Colors.white,
    successContainer: Color(0xFFDDF5E9),
    warning: Color(0xFF79520A), onWarning: Colors.white,
    warningContainer: Color(0xFFFFF4D8),
    info: Color(0xFF194B7A), onInfo: Colors.white,
    infoContainer: Color(0xFFEAF2FB),
    danger: AppColors.error, onDanger: Colors.white,
    dangerContainer: Color(0xFFFEE4E2), muted: Color(0xFF737373),
  );

  static const dark = AppSemanticColors(
    success: Color(0xFF75D5A7), onSuccess: Color(0xFF073D28),
    successContainer: Color(0xFF153D2C),
    warning: Color(0xFFFFD477), onWarning: Color(0xFF332300),
    warningContainer: Color(0xFF332A18),
    info: Color(0xFF9CCBFA), onInfo: Color(0xFF102D49),
    infoContainer: Color(0xFF1D344B),
    danger: Color(0xFFFF8A80), onDanger: Color(0xFF5C1D19),
    dangerContainer: Color(0xFF5C1D19), muted: Color(0xFFA3A3A3),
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
