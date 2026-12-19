import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logefacile/core/theme/app_theme.dart';
import 'package:logefacile/features/admin/presentation/widgets/admin_header.dart';

void main() {
  for (final width in <double>[320, 390, 768, 1024, 1440]) {
    testWidgets('AdminHeader renders without overflow at ${width.toInt()}dp', (tester) async {
      tester.view.physicalSize = Size(width, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: SizedBox(
              width: width,
              child: const AdminHeader(
                title: 'Administration LogeFacile',
                subtitle: 'Gestion et supervision de la plateforme',
                notificationCount: 3,
                adminName: 'Administrateur LogeFacile',
                onSearch: _ignoreSearch,
              ),
            ),
          ),
        ),
      );

      expect(find.text('Administration LogeFacile'), findsOneWidget);
      expect(find.byTooltip('Notifications'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}

void _ignoreSearch(String value) {}
