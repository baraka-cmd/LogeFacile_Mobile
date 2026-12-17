import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:logefacile/features/admin/domain/entities/sales_report.dart';
import 'package:logefacile/features/admin/domain/repositories/admin_stats_repository.dart';
import 'package:logefacile/features/admin/presentation/pages/admin_sales_report_screen.dart';
import 'package:logefacile/features/admin/presentation/providers/admin_stats_provider.dart';
import 'package:logefacile/features/auth/domain/repositories/auth_repository.dart';
import 'package:logefacile/features/auth/presentation/providers/auth_provider.dart';

void main() {
  testWidgets('renders revenue trend and ranked products from report data', (
    tester,
  ) async {
    final report = SalesReport.empty().copyWith(
      revenueByDay: [
        {'date': '2026-12-01', 'revenue': 12000},
        {'date': '2026-12-02', 'revenue': 18500},
        {'date': '2026-12-03', 'revenue': 15000},
      ],
      topProducts: [
        {'name': 'Sac de voyage', 'revenue': 85000, 'quantity': 7},
      ],
    );
    final statsProvider = AdminStatsProvider(
      repository: _StatsRepositoryFake(report: report),
    );
    await statsProvider.loadReport();

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<AdminStatsProvider>.value(
            value: statsProvider,
          ),
          ChangeNotifierProvider<AuthProvider>(
            create: (_) => AuthProvider(authRepository: _AuthRepositoryFake()),
          ),
        ],
        child: const MaterialApp(home: AdminSalesReportScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(LineChart), findsOneWidget);
    expect(find.text('Meilleures ventes'), findsOneWidget);
    expect(find.text('Sac de voyage'), findsOneWidget);
  });

  testWidgets('opens a date range picker from the report period control', (
    tester,
  ) async {
    final repository = _StatsRepositoryFake();
    final statsProvider = AdminStatsProvider(repository: repository);
    await statsProvider.loadReport();

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<AdminStatsProvider>.value(
            value: statsProvider,
          ),
          ChangeNotifierProvider<AuthProvider>(
            create: (_) => AuthProvider(authRepository: _AuthRepositoryFake()),
          ),
        ],
        child: const MaterialApp(home: AdminSalesReportScreen()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.calendar_month_outlined));
    await tester.pumpAndSettle();

    expect(find.byType(DateRangePickerDialog), findsOneWidget);

    await tester.tap(find.text('Appliquer'));
    await tester.pumpAndSettle();

    expect(statsProvider.selectedPeriod, SalesReportPeriod.custom);
    expect(repository.customRanges, hasLength(1));
    expect(repository.customRanges.single.$2.hour, 23);
  });
}

class _StatsRepositoryFake implements AdminStatsRepository {
  _StatsRepositoryFake({SalesReport? report})
    : _report = report ?? SalesReport.empty();

  final SalesReport _report;
  final List<(DateTime, DateTime)> customRanges = [];

  @override
  Future<SalesReport> generateReport({
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    customRanges.add((startDate, endDate));
    return _report.copyWith(
      period: SalesReportPeriod.custom,
      startDate: startDate,
      endDate: endDate,
    );
  }

  @override
  Future<SalesReport> getLast30DaysReport() async => _report;

  @override
  Future<Map<String, int>> getOrdersCountByStatus() async => {};

  @override
  Future<Map<String, int>> getPaymentsByMethod() async => {};

  @override
  Future<Map<String, int>> getPaymentsByStatus() async => {};

  @override
  Future<List<Map<String, dynamic>>> getTopProductsByRevenue({
    int limit = 10,
  }) async => [];

  @override
  Future<List<Map<String, dynamic>>> getTopCategories({int limit = 10}) async =>
      [];

  @override
  Future<List<Map<String, dynamic>>> getTopBrands({int limit = 10}) async => [];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _AuthRepositoryFake implements AuthRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
