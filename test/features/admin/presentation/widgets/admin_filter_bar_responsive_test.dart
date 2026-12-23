import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logefacile/core/theme/app_theme.dart';
import 'package:logefacile/features/admin/presentation/widgets/admin_filter_bar.dart';

void main() {
  testWidgets('wraps administrative filters on narrow screens', (tester) async {
    tester.view.physicalSize = const Size(320, 760);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    var cleared = false;
    String? selectedStatus;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: SizedBox(
            width: 320,
            child: AdminFilterBar(
              hasActiveFilters: true,
              onClearAll: () => cleared = true,
              filters: [
                AdminFilterItem(
                  label: 'Statut',
                  icon: Icons.flag_outlined,
                  value: selectedStatus,
                  options: const [
                    AdminFilterOption(value: 'published', label: 'Publié'),
                    AdminFilterOption(value: 'pending', label: 'En attente'),
                  ],
                  onChanged: (value) => selectedStatus = value,
                ),
                AdminFilterItem(
                  label: 'Disponible',
                  icon: Icons.home_outlined,
                  onChanged: (_) {},
                ),
              ],
            ),
          ),
        ),
      ),
    );

    expect(find.text('Filtres'), findsOneWidget);
    expect(find.text('Effacer'), findsOneWidget);
    expect(find.byType(Wrap), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Effacer'));
    expect(cleared, isTrue);
  });
}
