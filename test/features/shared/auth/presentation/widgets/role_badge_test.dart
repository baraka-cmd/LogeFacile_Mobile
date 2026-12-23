import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logefacile/core/constants/app_colors.dart';
import 'package:logefacile/features/shared/auth/domain/entities/user_role.dart';
import 'package:logefacile/features/shared/auth/presentation/widgets/role_badge.dart';

void main() {
  group('Role badges use the shared LogeFacile identity', () {
    testWidgets('large role badge keeps black icon contrast on the accent', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: RoleBadgeLarge(role: UserRole.admin),
          ),
        ),
      );

      final iconContainer = tester.widget<Container>(
        find.byWidgetPredicate((widget) {
          if (widget is! Container || widget.constraints == null) return false;
          return widget.constraints!.maxWidth == 35 &&
              widget.constraints!.maxHeight == 35;
        }),
      );
      final decoration = iconContainer.decoration! as BoxDecoration;

      expect(decoration.color, AppColors.accent);
      expect(find.byIcon(UserRole.admin.icon), findsOneWidget);
      expect(tester.widget<Icon>(find.byIcon(UserRole.admin.icon)).color, AppColors.black);
    });

    testWidgets('denied permission is neutral and does not use danger red', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: PermissionBadge(permission: 'manage-users', isGranted: false),
          ),
        ),
      );

      final badge = tester.widget<Container>(
        find.ancestor(of: find.text('manage-users'), matching: find.byType(Container)).first,
      );
      final decoration = badge.decoration! as BoxDecoration;

      expect(decoration.color, AppColors.surfaceMuted);
      expect(AppColors.danger, isNot(AppColors.textSecondary));
      expect(
        tester.widget<Text>(find.text('manage-users')).style?.color,
        AppColors.textSecondary,
      );
    });
  });
}
