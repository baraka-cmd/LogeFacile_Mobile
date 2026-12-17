import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logefacile/core/constants/app_colors.dart';
import 'package:logefacile/core/theme/app_theme.dart';
import 'package:logefacile/features/auth/domain/entities/user_role.dart';

double _contrastRatio(Color foreground, Color background) {
  final first = foreground.computeLuminance();
  final second = background.computeLuminance();
  final lighter = first > second ? first : second;
  final darker = first > second ? second : first;
  return (lighter + 0.05) / (darker + 0.05);
}

void main() {
  group('LogeFacile brand palette', () {
    test('exposes the four approved brand colors', () {
      expect(AppColors.white, const Color(0xFFFFFFFF));
      expect(AppColors.accent, const Color(0xFFF4B740));
      expect(AppColors.black, const Color(0xFF171717));
      expect(AppColors.danger, const Color(0xFFD92D20));
      expect(AppColors.adminSidebarBackground, AppColors.white);
      expect(AppColors.adminSidebarActive, AppColors.accentSoft);
      expect(AppColors.navigationActive, AppColors.black);
      expect(AppColors.sidebarGradient.colors, [AppColors.white, AppColors.surfaceMuted]);
      expect(AppColors.promoGradient.colors, [AppColors.accent, AppColors.accentPressed]);
      expect(AppColors.heroGradient.colors, [AppColors.black, AppColors.darkSurface]);
    });

    test('role identity does not introduce extra brand colors or misuse danger red', () {
      for (final role in UserRole.values.where((role) => role != UserRole.guest)) {
        expect(role.color, AppColors.black);
        expect(role.backgroundColor, AppColors.accentSoft);
        expect(role.color, isNot(AppColors.danger));
      }
      expect(UserRole.guest.color, AppColors.textSecondary);
      expect(UserRole.guest.backgroundColor, AppColors.surfaceMuted);
    });

    test('legacy semantic tokens resolve to the approved palette', () {
      expect(AppColors.primary, AppColors.accent);
      expect(AppColors.warning, AppColors.accent);
      expect(AppColors.error, AppColors.danger);
      expect(AppColors.adminAccent, AppColors.accent);
    });
  });

  group('Accessibility contrast', () {
    test('brand action combinations meet WCAG AA for normal text', () {
      expect(_contrastRatio(AppColors.textOnAccent, AppColors.accent), greaterThanOrEqualTo(4.5));
      expect(_contrastRatio(AppColors.textOnDanger, AppColors.danger), greaterThanOrEqualTo(4.5));
      expect(_contrastRatio(AppColors.textPrimary, AppColors.white), greaterThanOrEqualTo(4.5));
      expect(_contrastRatio(AppColors.textSecondary, AppColors.white), greaterThanOrEqualTo(4.5));
    });

    test('dark theme text remains readable on dark surfaces', () {
      expect(_contrastRatio(AppColors.darkText, AppColors.darkSurface), greaterThanOrEqualTo(4.5));
      expect(_contrastRatio(AppColors.darkMuted, AppColors.darkSurface), greaterThanOrEqualTo(4.5));
      expect(_contrastRatio(AppColors.black, AppColors.accent), greaterThanOrEqualTo(4.5));
      expect(_contrastRatio(AppColors.black, AppColors.accentPressed), greaterThanOrEqualTo(4.5));
      expect(_contrastRatio(AppColors.white, AppColors.darkSurface), greaterThanOrEqualTo(4.5));
    });
  });

  group('AppTheme', () {
    test('light theme uses white surfaces and the shared accent', () {
      final theme = AppTheme.lightTheme;

      expect(theme.brightness, Brightness.light);
      expect(theme.scaffoldBackgroundColor, AppColors.white);
      expect(theme.colorScheme.primary, AppColors.accent);
      expect(theme.appBarTheme.backgroundColor, AppColors.white);
      expect(theme.elevatedButtonTheme.style?.backgroundColor?.resolve({}), AppColors.accent);
      expect(theme.elevatedButtonTheme.style?.foregroundColor?.resolve({}), AppColors.black);
      expect(theme.cardTheme.color, AppColors.white);
      expect(theme.navigationBarTheme.backgroundColor, AppColors.white);
      expect(theme.navigationBarTheme.indicatorColor, AppColors.accentSoft);
      expect(theme.snackBarTheme.backgroundColor, AppColors.black);
      expect(theme.snackBarTheme.contentTextStyle?.color, AppColors.white);
    });

    test('dark theme keeps the accent and uses neutral dark surfaces', () {
      final theme = AppTheme.darkTheme;

      expect(theme.brightness, Brightness.dark);
      expect(theme.colorScheme.primary, AppColors.accent);
      expect(theme.scaffoldBackgroundColor, const Color(0xFF171717));
      expect(theme.cardTheme.color, AppColors.darkSurface);
      expect(theme.navigationBarTheme.backgroundColor, AppColors.darkSurface);
      expect(theme.navigationBarTheme.indicatorColor, AppColors.darkAccentSoft);
      expect(theme.snackBarTheme.backgroundColor, AppColors.darkSurface);
      expect(theme.snackBarTheme.contentTextStyle?.color, AppColors.darkText);
    });

    test('destructive actions remain distinct from ordinary actions', () {
      expect(AppColors.danger, isNot(AppColors.accent));
      expect(AppColors.error, AppColors.danger);
    });
  });
}
