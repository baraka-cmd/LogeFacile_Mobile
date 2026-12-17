import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logefacile/features/admin/domain/entities/dashboard_stats.dart';
import 'package:logefacile/features/admin/domain/repositories/admin_dashboard_repository.dart';
import 'package:logefacile/features/admin/presentation/providers/admin_dashboard_provider.dart';

void main() {
  group('AdminDashboardProvider', () {
    test(
      'loads and changes the shared dashboard period from API ranges',
      () async {
        final repository = _DashboardRepositoryFake();
        final provider = AdminDashboardProvider(repository: repository);

        await provider.loadDashboard();

        expect(provider.status, DashboardStatus.loaded);
        expect(provider.selectedPeriod, AdminDashboardPeriod.last30Days);
        expect(repository.ranges, hasLength(1));
        expect(
          repository.ranges.first.end
              .difference(repository.ranges.first.start)
              .inDays,
          29,
        );

        await provider.changePeriod(AdminDashboardPeriod.thisMonth);

        expect(provider.selectedPeriod, AdminDashboardPeriod.thisMonth);
        expect(repository.ranges, hasLength(2));
        expect(repository.ranges.last.start.day, 1);
        expect(
          repository.ranges.last.start.month,
          repository.ranges.last.end.month,
        );
      },
    );

    test('keeps the previous period when the period request fails', () async {
      final repository = _DashboardRepositoryFake();
      final provider = AdminDashboardProvider(repository: repository);
      await provider.loadDashboard();
      repository.shouldFail = true;

      await provider.changePeriod(AdminDashboardPeriod.today);

      expect(provider.selectedPeriod, AdminDashboardPeriod.last30Days);
      expect(provider.hasError, isTrue);
      expect(provider.stats, isNotNull);
    });

    test('uses the full current calendar year for the annual period', () {
      final now = DateTime(2026, 12, 10, 14, 30);

      final range = AdminDashboardPeriod.thisYear.toDateRange(now);

      expect(range.start, DateTime(2026, 1, 1));
      expect(range.end, now);
    });
  });
}

class _DashboardRepositoryFake implements AdminDashboardRepository {
  final List<DateTimeRange> ranges = [];
  bool shouldFail = false;

  @override
  Future<DashboardStats> getStatsByPeriod({
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    ranges.add(DateTimeRange(start: startDate, end: endDate));
    if (shouldFail) throw Exception('Erreur temporaire');
    return DashboardStats.empty();
  }

  @override
  Future<DashboardStats> getDashboardStats() async => DashboardStats.empty();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
