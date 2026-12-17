import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logefacile/core/theme/app_color_schemes.dart';
import 'package:logefacile/core/theme/app_theme.dart';
import 'package:logefacile/core/theme/app_theme_extensions.dart';

double _contrast(Color foreground, Color background) {
  final a = foreground.computeLuminance();
  final b = background.computeLuminance();
  final lighter = a > b ? a : b;
  final darker = a > b ? b : a;
  return (lighter + 0.05) / (darker + 0.05);
}

void main() {
  group('LogeFacile appearance system', () {
    test('defines distinct light and dark surfaces with the brand accent', () {
      expect(AppTheme.lightTheme.brightness, Brightness.light);
      expect(AppTheme.darkTheme.brightness, Brightness.dark);
      expect(AppTheme.lightTheme.scaffoldBackgroundColor, const Color(0xFFFFFFFF));
      expect(AppTheme.darkTheme.scaffoldBackgroundColor, const Color(0xFF121212));
      expect(AppTheme.lightTheme.cardTheme.color, const Color(0xFFFFFFFF));
      expect(AppTheme.darkTheme.cardTheme.color, const Color(0xFF1E1E1E));
      expect(AppTheme.darkTheme.colorScheme.surfaceContainerHighest, const Color(0xFF292929));
      expect(AppTheme.lightTheme.colorScheme.primary, const Color(0xFFF4B740));
      expect(AppTheme.darkTheme.colorScheme.primary, const Color(0xFFF4B740));
    });

    test('keeps essential text and primary action combinations accessible', () {
      expect(
        _contrast(AppColorSchemes.dark.onSurface, AppColorSchemes.darkBackground),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        _contrast(AppColorSchemes.dark.onSurfaceVariant, AppColorSchemes.darkBackground),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        _contrast(const Color(0xFFA3A3A3), AppColorSchemes.darkBackground),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        _contrast(AppColorSchemes.dark.onPrimary, AppColorSchemes.dark.primary),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        _contrast(AppColorSchemes.light.onPrimary, AppColorSchemes.light.primary),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        _contrast(AppColorSchemes.dark.onError, AppColorSchemes.dark.error),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        _contrast(const Color(0xFFA16207), AppColorSchemes.lightBackground),
        greaterThanOrEqualTo(3),
      );
      expect(
        _contrast(const Color(0xFFA16207), AppColorSchemes.darkSurface),
        greaterThanOrEqualTo(3),
      );
    });

    test('exposes semantic statuses for both brightness modes', () {
      final light = AppTheme.lightTheme.extension<AppSemanticColors>()!;
      final dark = AppTheme.darkTheme.extension<AppSemanticColors>()!;
      expect(light.successContainer, isNot(dark.successContainer));
      expect(light.warningContainer, isNot(dark.warningContainer));
      expect(light.dangerContainer, isNot(dark.dangerContainer));
    });

    testWidgets('system mode follows the operating system brightness', (tester) async {
      tester.binding.platformDispatcher.platformBrightnessTestValue =
          Brightness.dark;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: ThemeMode.system,
          home: const Scaffold(body: Text('System theme')),
        ),
      );

      final context = tester.element(find.text('System theme'));
      expect(Theme.of(context).brightness, Brightness.dark);
      expect(
        Theme.of(context).scaffoldBackgroundColor,
        const Color(0xFF121212),
      );

      tester.binding.platformDispatcher.clearPlatformBrightnessTestValue();
    });

    testWidgets('dark theme styles common form and dialog surfaces', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: ThemeMode.dark,
          home: Scaffold(
            appBar: AppBar(title: const Text('Apparence')),
            body: const Column(
              children: [
                Card(child: Text('Carte')),
                Padding(
                  padding: EdgeInsets.all(12),
                  child: TextField(decoration: InputDecoration(labelText: 'Quartier')),
                ),
              ],
            ),
          ),
        ),
      );

      final context = tester.element(find.byType(Scaffold));
      final theme = Theme.of(context);
      expect(theme.brightness, Brightness.dark);
      expect(theme.scaffoldBackgroundColor, const Color(0xFF121212));
      expect(theme.cardTheme.color, const Color(0xFF1E1E1E));
      expect(theme.inputDecorationTheme.fillColor, const Color(0xFF292929));
      expect(theme.appBarTheme.foregroundColor, const Color(0xFFFFFFFF));
    });
  });
}
