import 'package:flutter_test/flutter_test.dart';
import 'package:logefacile/features/admin/domain/entities/logefacile_admin.dart';
import 'package:logefacile/features/admin/domain/repositories/logefacile_admin_repository.dart';
import 'package:logefacile/features/admin/presentation/providers/logefacile_admin_provider.dart';

void main() {
  group('LogeFacileAdminProvider capability-aware loading', () {
    test('clears cached resources when the next session has fewer permissions', () async {
      final repository = _FakeLogeFacileAdminRepository();
      final provider = LogeFacileAdminProvider(repository: repository);

      await provider.loadAvailable(
        canViewDashboard: true,
        canViewUsers: true,
        canViewListings: true,
      );

      expect(provider.dashboard, isNotNull);
      expect(provider.users, hasLength(1));
      expect(provider.listings, hasLength(1));

      await provider.loadAvailable(
        canViewDashboard: true,
        canViewUsers: false,
        canViewListings: false,
      );

      expect(provider.dashboard, isNotNull);
      expect(provider.users, isEmpty);
      expect(provider.listings, isEmpty);

      await provider.loadAvailable(
        canViewDashboard: false,
        canViewUsers: false,
        canViewListings: false,
      );

      expect(provider.dashboard, isNull);
      expect(provider.users, isEmpty);
      expect(provider.listings, isEmpty);
    });

    test('one denied resource does not block other authorized resources', () async {
      final repository = _FakeLogeFacileAdminRepository()
        ..failDashboard = true;
      final provider = LogeFacileAdminProvider(repository: repository);

      await provider.loadAvailable(
        canViewDashboard: true,
        canViewUsers: true,
        canViewListings: true,
      );

      expect(provider.dashboard, isNull);
      expect(provider.users, hasLength(1));
      expect(provider.listings, hasLength(1));
      expect(provider.error, contains('dashboard unavailable'));
    });
  });
}

class _FakeLogeFacileAdminRepository implements LogeFacileAdminRepository {
  bool failDashboard = false;

  @override
  Future<LogeFacileAdminDashboard> getDashboard() async {
    if (failDashboard) throw Exception('dashboard unavailable');
    return const LogeFacileAdminDashboard(
      totalUsers: 4,
      totalOwners: 2,
      totalTenants: 2,
      totalListings: 3,
      publishedListings: 2,
      availableListings: 1,
      rentedListings: 1,
      removedListings: 1,
    );
  }

  @override
  Future<List<AdminUserSummary>> getUsers({String? search, String? status}) async {
    return const [
      AdminUserSummary(
        id: 1,
        name: 'Locataire',
        email: 'tenant@example.test',
        accountStatus: 'active',
        roles: ['tenant'],
      ),
    ];
  }

  @override
  Future<List<AdminListingSummary>> getListings({
    String? search,
    String? moderationStatus,
  }) async {
    return const [
      AdminListingSummary(
        id: 1,
        title: 'Maison Himbi',
        neighborhood: 'Himbi',
        monthlyRent: 250,
        currency: 'USD',
        bedrooms: 3,
        status: 'published',
        moderationStatus: 'normal',
      ),
    ];
  }

  @override
  Future<AdminListingSummary> getListingDetail(int listingId) async =>
      (await getListings()).first;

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
