import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logefacile/core/constants/app_colors.dart';
import 'package:logefacile/features/products/presentation/widgets/discount_badge.dart';

void main() {
  Widget buildSubject(DiscountBadgeStyle style) {
    return MaterialApp(
      home: Scaffold(
        body: Center(
          child: DiscountBadge(
            percentage: 20,
            style: style,
          ),
        ),
      ),
    );
  }

  group('DiscountBadge brand palette', () {
    testWidgets('solid discount uses the accent with black text', (tester) async {
      await tester.pumpWidget(buildSubject(DiscountBadgeStyle.solid));

      final badge = tester.widget<Container>(
        find.ancestor(of: find.text('-20%'), matching: find.byType(Container)).first,
      );
      final decoration = badge.decoration! as BoxDecoration;

      expect(decoration.color, AppColors.accent);
      expect(tester.widget<Text>(find.text('-20%')).style?.color, AppColors.black);
    });

    testWidgets('outlined discount uses a neutral surface and accent border', (tester) async {
      await tester.pumpWidget(buildSubject(DiscountBadgeStyle.outlined));

      final badge = tester.widget<Container>(
        find.ancestor(of: find.text('-20%'), matching: find.byType(Container)).first,
      );
      final decoration = badge.decoration! as BoxDecoration;

      expect(decoration.color, Colors.white);
      expect(decoration.border?.top.color, AppColors.accent);
      expect(tester.widget<Text>(find.text('-20%')).style?.color, AppColors.black);
    });

    testWidgets('gradient discount uses only accent tones and black text', (tester) async {
      await tester.pumpWidget(buildSubject(DiscountBadgeStyle.gradient));

      final badge = tester.widget<Container>(
        find.ancestor(of: find.text('-20%'), matching: find.byType(Container)).first,
      );
      final decoration = badge.decoration! as BoxDecoration;

      expect(decoration.gradient, isA<LinearGradient>());
      final gradient = decoration.gradient! as LinearGradient;
      expect(gradient.colors, [AppColors.accent, AppColors.accentPressed]);
      expect(tester.widget<Text>(find.text('-20%')).style?.color, AppColors.black);
    });
  });
}
