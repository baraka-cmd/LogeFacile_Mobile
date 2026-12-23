import 'package:flutter_test/flutter_test.dart';
import 'package:logefacile/features/shared/visits/domain/entities/visit.dart';
import 'package:logefacile/features/shared/visits/domain/repositories/visit_repository.dart';
import 'package:logefacile/features/shared/visits/presentation/providers/visit_provider.dart';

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

  test(
    'tenant pending count includes requests waiting for the owner',
    () async {
      final provider = VisitProvider(repository: _FakeVisitRepository());

      await provider.loadVisits(ownerMode: false);

      expect(provider.pendingCount, 1);
      expect(provider.confirmedCount, 0);
      expect(provider.todayCount, 0);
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
  Future<VisitPage> getVisits({
    required bool ownerMode,
    int? listingId,
    int page = 1,
    int perPage = 20,
    String? search,
    String? category,
  }) async {
    lastOwnerMode = ownerMode;
    return VisitPage(
      visits: [visit()],
      total: 1,
      currentPage: page,
      lastPage: 1,
      perPage: perPage,
      hasMore: false,
      summary: const {
        'in_progress': 1,
        'pending_action': 1,
        'tenant_confirmation': 0,
        'reschedule_action': 0,
        'confirmed': 0,
        'today': 0,
        'upcoming': 0,
        'completed': 0,
        'cancelled': 0,
        'rejected': 0,
        'expired': 0,
        'no_show': 0,
      },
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
  Future<Visit> declineProposal({
    required int id,
    required bool ownerMode,
    String? reason,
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
