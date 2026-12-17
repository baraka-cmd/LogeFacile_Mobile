import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logefacile/features/admin/presentation/widgets/admin_revenue_chart.dart';

void main() {
  testWidgets('renders an interactive revenue chart when data is available', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: AdminRevenueChart(
            data: [
              {'date': '2026-12-01', 'revenue': 12500},
              {'date': '2026-12-02', 'revenue': 18000},
            ],
            labelKey: 'date',
            currency: 'FCFA',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(LineChart), findsOneWidget);
    expect(find.text('1/12'), findsOneWidget);
  });

  testWidgets('shows an empty state without revenue data', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: AdminRevenueChart(data: [], labelKey: 'date', currency: 'FCFA'),
        ),
      ),
    );

    expect(
      find.text('Pas encore de données pour cette période'),
      findsOneWidget,
    );
    expect(find.byType(LineChart), findsNothing);
  });
}
