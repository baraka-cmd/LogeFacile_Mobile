import 'package:flutter_test/flutter_test.dart';
import 'package:logefacile/features/owner_dashboard/domain/entities/owner_dashboard.dart';
import 'package:logefacile/features/owner_dashboard/domain/repositories/owner_dashboard_repository.dart';
import 'package:logefacile/features/owner_dashboard/presentation/providers/owner_dashboard_provider.dart';

void main() {
  test('classifies unauthorized and forbidden API responses', () async {
    final unauthorized = OwnerDashboardProvider(
      repository: _FailingRepository(401),
    );
    await unauthorized.load();
    expect(unauthorized.status, OwnerDashboardStatus.unauthorized);

    final forbidden = OwnerDashboardProvider(
      repository: _FailingRepository(403),
    );
    await forbidden.load();
    expect(forbidden.status, OwnerDashboardStatus.forbidden);
  });

  test('keeps the last dashboard when a refresh fails', () async {
    final repository = _SwitchingRepository();
    final provider = OwnerDashboardProvider(repository: repository);

    await provider.load();
    expect(provider.status, OwnerDashboardStatus.loaded);
    expect(provider.dashboard?.ownerName, 'Propriétaire test');

    repository.fail = true;
    await provider.load(refresh: true);

    expect(provider.status, OwnerDashboardStatus.error);
    expect(provider.dashboard?.ownerName, 'Propriétaire test');
  });
}

class _FailingRepository implements OwnerDashboardRepository {
  final int statusCode;
  _FailingRepository(this.statusCode);

  @override
  Future<OwnerDashboard> getDashboard() async =>
      throw OwnerDashboardFailure('Erreur HTTP', statusCode: statusCode);

  @override
  Future<void> dismissOnboarding() async {}

  @override
  Future<void> reopenOnboarding() async {}
}

class _SwitchingRepository implements OwnerDashboardRepository {
  bool fail = false;

  @override
  Future<OwnerDashboard> getDashboard() async {
    if (fail) throw const OwnerDashboardFailure('Erreur réseau');
    return const OwnerDashboard(
      statistics: OwnerDashboardStatistics(
        totalListings: 0,
        availableListings: 0,
        rentedListings: 0,
      ),
      recentListings: [],
      ownerName: 'Propriétaire test',
      onboarding: OwnerOnboarding(
        steps: [],
        completedCount: 0,
        totalCount: 0,
        progress: 0,
        dismissed: false,
      ),
    );
  }

  @override
  Future<void> dismissOnboarding() async {}

  @override
  Future<void> reopenOnboarding() async {}
}
