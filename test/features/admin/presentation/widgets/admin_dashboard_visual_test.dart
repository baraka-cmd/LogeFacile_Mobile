import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logefacile/features/admin/presentation/widgets/admin_sales_chart.dart';
import 'package:logefacile/features/admin/presentation/widgets/admin_stat_card.dart';

void main() {
  testWidgets('KPI card keeps long values readable on a narrow screen', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 720);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Padding(
            padding: EdgeInsets.all(16),
            child: SizedBox(
              width: 140,
              height: 170,
              child: AdminStatCard(
                label: 'Chiffre d’affaires',
                value: '123 456 789 FCFA',
                icon: Icons.payments_outlined,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('123 456 789 FCFA'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('sales chart adapts when its period data changes', (tester) async {
    Widget chart(List<Map<String, dynamic>> data) {
      return MaterialApp(
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(16),
            child: AdminSalesChart(
              key: const ValueKey('sales-chart'),
              title: 'Évolution des ventes',
              periodLabel: '30 jours',
              data: data,
              height: 180,
            ),
          ),
        ),
      );
    }

    await tester.pumpWidget(
      chart([
        {'label': '01/12', 'value': 100},
        {'label': '02/12', 'value': 200},
      ]),
    );
    await tester.pumpAndSettle();
    expect(find.text('Total : 300 FCFA'), findsOneWidget);
    await tester.tap(find.text('02/12'));
    await tester.pumpAndSettle();
    expect(find.text('200 FCFA'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(
      chart([
        {'label': '01/12', 'value': 50},
        {'label': '02/12', 'value': 150},
      ]),
    );
    await tester.pumpAndSettle();

    expect(find.text('Total : 200 FCFA'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
