import 'package:flutter_test/flutter_test.dart';
import 'package:logefacile/features/visits/domain/entities/visit.dart';
import 'package:logefacile/features/visits/domain/entities/visit_page.dart';
import 'package:logefacile/features/visits/domain/entities/visit_listing_option.dart';
import 'package:logefacile/features/visits/domain/repositories/visit_repository.dart';
import 'package:logefacile/features/visits/presentation/providers/visit_provider.dart';

void main() {
  test(
    'provider loads visits and replaces status after an authorized action',
    () async {
      final repository = _FakeVisitRepository();
      final provider = VisitProvider(repository: repository);

      await provider.loadVisits(ownerMode: true);
      expect(provider.visits, hasLength(1));
      expect(provider.pendingCount, 1);
      expect(repository.lastOwnerMode, isTrue);

      final accepted = await provider.acceptVisit(1);
      expect(accepted, isTrue);
      expect(provider.currentVisit?.status, 'awaiting_tenant_confirmation');
      expect(provider.pendingCount, 1);
    },
  );

  test('provider surfaces failed actions without reporting success', () async {
    final repository = _FakeVisitRepository()..failActions = true;
    final provider = VisitProvider(repository: repository);

    expect(await provider.rejectVisit(1, reason: 'Indisponible'), isFalse);
    expect(provider.errorMessage, 'Créneau non disponible');
    expect(provider.updatingVisitId, isNull);
  });
}

class _FakeVisitRepository implements VisitRepository {
  bool failActions = false;
  bool? lastOwnerMode;

  Visit visit({String status = 'pending'}) => Visit(
    id: 1,
    reference: 'VST-1',
    listingId: 7,
    tenantId: 4,
    ownerId: 2,
    status: status,
    requestedAt: DateTime(2026, 12, 15, 9),
    requestedFor: DateTime(2026, 12, 18, 14),
    listingTitle: 'Maison Himbi',
    neighborhood: 'Himbi',
    tenantName: 'Aline',
    ownerName: 'Jean',
  );

  @override
  Future<List<VisitListingOption>> getOwnerListings() async => const [];

  @override
  Future<VisitPage> getVisits({
    required bool ownerMode,
    int page = 1,
    int perPage = 20,
    int? listingId,
    String? status,
    String? search,
    String? period,
    String? sort,
  }) async {
    lastOwnerMode = ownerMode;
    final items = status != null && status != 'pending' ? <Visit>[] : [visit()];
    return VisitPage(
      visits: items,
      currentPage: 1,
      lastPage: 1,
      hasMore: false,
      total: items.length,
      counts: const {
        'action_required': 1,
        'confirmed': 0,
        'today': 0,
        'upcoming': 0,
        'completed': 0,
      },
      statusCounts: const {'pending': 1},
    );
  }

  @override
  Future<Visit> getVisit({required int id, required bool ownerMode}) async {
    lastOwnerMode = ownerMode;
    return visit();
  }

  @override
  Future<Visit> acceptVisit(int id) async =>
      _action(visit(status: 'awaiting_tenant_confirmation'));

  @override
  Future<Visit> rejectVisit(int id, {String? reason}) async =>
      _action(visit(status: 'rejected'));

  @override
  Future<Visit> confirmVisit({
    required int id,
    required bool ownerMode,
  }) async => _action(visit(status: 'confirmed'));

  @override
  Future<Visit> proposeTime({
    required int id,
    required bool ownerMode,
    required DateTime proposedFor,
    String? reason,
  }) async => _action(visit(status: 'reschedule_pending'));

  @override
  Future<Visit> cancelVisit({
    required int id,
    required bool ownerMode,
    String? reason,
  }) async => _action(visit(status: 'cancelled'));

  @override
  Future<Visit> completeVisit(
    int id, {
    required bool noShow,
    String? noShowBy,
    String? reason,
  }) async => _action(visit(status: noShow ? 'no_show' : 'completed'));

  @override
  Future<Visit> requestVisit({
    required int listingId,
    required DateTime requestedFor,
    String? message,
  }) async => visit();

  Future<Visit> _action(Visit value) async {
    if (failActions) throw Exception('Créneau non disponible');
    return value;
  }
}
