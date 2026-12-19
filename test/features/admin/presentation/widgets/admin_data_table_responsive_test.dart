import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logefacile/core/theme/app_theme.dart';
import 'package:logefacile/features/admin/presentation/widgets/admin_data_table.dart';

void main() {
  testWidgets('renders administrative rows as readable cards on narrow screens', (tester) async {
    tester.view.physicalSize = const Size(320, 760);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    var selectedRow = -1;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: SizedBox(
            width: 320,
            child: AdminDataTable(
              columns: const [
                AdminTableColumn(label: 'Annonce'),
                AdminTableColumn(label: 'Statut'),
                AdminTableColumn(label: 'Quartier'),
              ],
              rows: const [
                [Text('Appartement lumineux'), Text('Publié'), Text('Himbi')],
              ],
              actions: [
                IconButton(
                  tooltip: 'Consulter',
                  onPressed: () {},
                  icon: const Icon(Icons.visibility_outlined),
                ),
              ],
              onRowTap: (index) => selectedRow = index,
            ),
          ),
        ),
      ),
    );

    expect(find.text('Appartement lumineux'), findsOneWidget);
    expect(find.text('Statut'), findsOneWidget);
    expect(find.text('Publié'), findsOneWidget);
    expect(find.byTooltip('Consulter'), findsOneWidget);
    expect(find.byType(SingleChildScrollView), findsNothing);
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Appartement lumineux'));
    expect(selectedRow, 0);
  });
}
