import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logefacile/features/proprietaire/dashboard/domain/entities/owner_dashboard.dart';
import 'package:logefacile/features/proprietaire/dashboard/presentation/widgets/owner_dashboard_activity_widgets.dart';

void main() {
  testWidgets('shows seven-day visit requests when trend data exists', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: OwnerDashboardVisitTrendChart(
            points: const [
              OwnerVisitTrendPoint(date: '2026-12-11', label: '11/12', count: 0),
              OwnerVisitTrendPoint(date: '2026-12-12', label: '12/12', count: 2),
              OwnerVisitTrendPoint(date: '2026-12-13', label: '13/12', count: 3),
              OwnerVisitTrendPoint(date: '2026-12-14', label: '14/12', count: 0),
              OwnerVisitTrendPoint(date: '2026-12-15', label: '15/12', count: 0),
              OwnerVisitTrendPoint(date: '2026-12-16', label: '16/12', count: 0),
              OwnerVisitTrendPoint(date: '2026-12-17', label: '17/12', count: 0),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Demandes reçues'), findsOneWidget);
    expect(find.text('Évolution sur les 7 derniers jours'), findsOneWidget);
    expect(find.byType(BarChart), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('shows an honest empty state when no requests were received', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: OwnerDashboardVisitTrendChart(
            points: const [
              OwnerVisitTrendPoint(date: '2026-12-11', label: '11/12', count: 0),
              OwnerVisitTrendPoint(date: '2026-12-12', label: '12/12', count: 0),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Aucune demande reçue sur cette période.'), findsOneWidget);
    expect(find.byType(BarChart), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
