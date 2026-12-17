import 'package:flutter_test/flutter_test.dart';
import 'package:logefacile/features/admin/domain/entities/sales_report.dart';
import 'package:logefacile/features/admin/domain/repositories/admin_stats_repository.dart';
import 'package:logefacile/features/admin/presentation/providers/admin_stats_provider.dart';

void main() {
  test('generates a report for the selected custom date range', () async {
    final repository = _StatsRepositoryFake();
    final provider = AdminStatsProvider(repository: repository);
    final startDate = DateTime(2026, 3, 5);
    final endDate = DateTime(2026, 3, 12, 23, 59, 59);

    await provider.generateCustomReport(startDate: startDate, endDate: endDate);

    expect(repository.customRanges, [(startDate, endDate)]);
    expect(provider.selectedPeriod, SalesReportPeriod.custom);
    expect(provider.status, AdminStatsStatus.loaded);
    expect(provider.currentReport?.period, SalesReportPeriod.custom);

    await provider.loadReport();

    expect(repository.customRanges, [
      (startDate, endDate),
      (startDate, endDate),
    ]);
  });
}

class _StatsRepositoryFake implements AdminStatsRepository {
  final List<(DateTime, DateTime)> customRanges = [];

  @override
  Future<SalesReport> generateReport({
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    customRanges.add((startDate, endDate));
    return SalesReport.empty().copyWith(
      period: SalesReportPeriod.custom,
      startDate: startDate,
      endDate: endDate,
    );
  }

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
