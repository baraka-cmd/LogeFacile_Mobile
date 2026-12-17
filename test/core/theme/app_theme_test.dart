import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logefacile/core/constants/app_colors.dart';
import 'package:logefacile/core/theme/app_theme.dart';

void main() {
  group('LogeFacile brand palette', () {
    test('exposes the four approved brand colors', () {
      expect(AppColors.white, const Color(0xFFFFFFFF));
      expect(AppColors.accent, const Color(0xFFF4B740));
      expect(AppColors.black, const Color(0xFF171717));
      expect(AppColors.danger, const Color(0xFFD92D20));
    });

    test('legacy semantic tokens resolve to the approved palette', () {
      expect(AppColors.primary, AppColors.accent);
      expect(AppColors.warning, AppColors.accent);
      expect(AppColors.error, AppColors.danger);
      expect(AppColors.priceColor, AppColors.black);
      expect(AppColors.adminAccent, AppColors.accent);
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
    });

    test('dark theme keeps the accent and uses neutral dark surfaces', () {
      final theme = AppTheme.darkTheme;

      expect(theme.brightness, Brightness.dark);
      expect(theme.colorScheme.primary, AppColors.accent);
      expect(theme.scaffoldBackgroundColor, const Color(0xFF171717));
      expect(theme.cardTheme.color, const Color(0xFF242424));
    });

    test('destructive actions remain distinct from ordinary actions', () {
      expect(AppColors.danger, isNot(AppColors.accent));
      expect(AppColors.error, AppColors.danger);
    });
  });
}
