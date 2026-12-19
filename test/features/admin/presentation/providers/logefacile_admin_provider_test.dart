import 'package:flutter_test/flutter_test.dart';

import 'package:logefacile/features/admin/domain/entities/logefacile_admin.dart';
import 'package:logefacile/features/admin/domain/repositories/logefacile_admin_repository.dart';
import 'package:logefacile/features/admin/presentation/providers/logefacile_admin_provider.dart';

void main() {
  test('custom date filters survive activity pagination and clear on preset change', () async {
    final repository = _RecordingDashboardRepository();
    final provider = LogeFacileAdminProvider(repository: repository);

    await provider.loadDashboard(
      period: 'custom',
      from: '2026-12-01',
      to: '2026-12-19',
    );

    expect(repository.calls.single.period, 'custom');
    expect(repository.calls.single.from, '2026-12-01');
    expect(repository.calls.single.to, '2026-12-19');

    await provider.loadMoreActivity();

    expect(repository.calls[1].period, 'custom');
    expect(repository.calls[1].from, '2026-12-01');
    expect(repository.calls[1].to, '2026-12-19');
    expect(repository.calls[1].activityPage, 2);
    expect(provider.dashboard!.recentActivity, hasLength(2));
    expect(provider.dashboard!.hasMoreActivity, isFalse);

    await provider.loadDashboard(period: '7d');

    expect(repository.calls[2].period, '7d');
    expect(repository.calls[2].from, isNull);
    expect(repository.calls[2].to, isNull);
  });
}

class _DashboardCall {
  final String period;
  final String? from;
  final String? to;
  final int activityPage;

  const _DashboardCall(this.period, this.from, this.to, this.activityPage);
}

class _RecordingDashboardRepository implements LogeFacileAdminRepository {
  final List<_DashboardCall> calls = [];

  @override
  Future<LogeFacileAdminDashboard> getDashboard({
    String period = '30d',
    String? from,
    String? to,
    String? timezone,
    int activityPage = 1,
    int activityPerPage = 10,
  }) async {
    calls.add(_DashboardCall(period, from, to, activityPage));
    final activity = activityPage == 1
        ? const [
            AdminDashboardActivity(
              id: 'user:1',
              type: 'user',
              label: 'Nouveau compte',
              occurredAt: null,
              targetType: 'user',
              targetId: 1,
            ),
          ]
        : const [
            AdminDashboardActivity(
              id: 'listing:2',
              type: 'listing',
              label: 'Nouvelle annonce',
              occurredAt: null,
              targetType: 'listing',
              targetId: 2,
            ),
          ];
    return LogeFacileAdminDashboard(
      totalUsers: 1,
      totalOwners: 0,
      totalTenants: 1,
      totalListings: 1,
      publishedListings: 1,
      availableListings: 1,
      rentedListings: 0,
      removedListings: 0,
      recentActivity: activity,
      recentActivityPagination: {
        'current_page': activityPage,
        'has_more': activityPage == 1,
      },
    );
  }

  @override
  Future<List<AdminUserSummary>> getUsers({String? search, String? status}) async => [];

  @override
  Future<List<AdminListingSummary>> getListings({
    String? search,
    String? moderationStatus,
  }) async => [];

  @override
  Future<AdminListingSummary> getListingDetail(int listingId) =>
      throw UnimplementedError();

  @override
  Future<void> activateUser(int userId) async {}

  @override
  Future<void> deactivateUser(int userId) async {}

  @override
  Future<void> moderateListing(
    int listingId,
    String moderationStatus,
    String? reason,
  ) async {}
}
