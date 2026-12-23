import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logefacile/features/shared/auth/domain/entities/user.dart';
import 'package:logefacile/features/shared/auth/domain/repositories/auth_repository.dart';
import 'package:logefacile/features/shared/auth/presentation/providers/auth_provider.dart';
import 'package:logefacile/features/shared/visits/domain/entities/visit.dart';
import 'package:logefacile/features/shared/visits/domain/repositories/visit_repository.dart';
import 'package:logefacile/features/shared/visits/presentation/pages/visit_list_screen.dart';
import 'package:logefacile/features/shared/visits/presentation/providers/visit_provider.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets('tenant summary counts requests waiting for the owner', (
    tester,
  ) async {
    final repository = _FakeVisitRepository();
    final provider = VisitProvider(repository: repository);
    final authProvider = AuthProvider(authRepository: _FakeAuthRepository());
    await authProvider.login(email: 'tenant@example.com', password: 'password');

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<AuthProvider>.value(value: authProvider),
          ChangeNotifierProvider<VisitProvider>.value(value: provider),
        ],
        child: const MaterialApp(home: VisitListScreen(ownerMode: false)),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Mes visites'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('visit-summary-value-En attente')),
      findsOneWidget,
    );
    expect(
      tester
          .widget<Text>(
            find.byKey(const ValueKey('visit-summary-value-En attente')),
          )
          .data,
      '1',
    );

    await tester.tap(find.text('En attente').last);
    await tester.pumpAndSettle();
    expect(find.text('Maison Himbi'), findsOneWidget);
    expect(provider.pendingCount, 1);
    expect(repository.requestedCategory, 'pending');
  });

  testWidgets('owner visit list shows summary, filters, and tenant card', (
    tester,
  ) async {
    final provider = VisitProvider(repository: _FakeVisitRepository());
    final authProvider = AuthProvider(authRepository: _FakeAuthRepository());
    await authProvider.login(email: 'owner@example.com', password: 'password');

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<AuthProvider>.value(value: authProvider),
          ChangeNotifierProvider<VisitProvider>.value(value: provider),
        ],
        child: const MaterialApp(home: VisitListScreen(ownerMode: true)),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Visites reçues'), findsOneWidget);
    expect(find.text('À traiter'), findsWidgets);
    await tester.scrollUntilVisible(
      find.text('Patrick K.'),
      240,
      scrollable: find.descendant(
        of: find.byKey(const ValueKey('owner-visits-list')),
        matching: find.byType(Scrollable),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Patrick K.'), findsOneWidget);
    expect(find.text('Maison Himbi'), findsOneWidget);
    expect(find.text('Nouvelle demande'), findsOneWidget);

    await tester.tap(find.text('Confirmées').last);
    await tester.pumpAndSettle();
    expect(find.text('Aucune visite dans cette catégorie'), findsOneWidget);
  });

  testWidgets('owner listing view loads only that listing visits', (
    tester,
  ) async {
    final repository = _FakeVisitRepository();
    final provider = VisitProvider(repository: repository);
    final authProvider = AuthProvider(authRepository: _FakeAuthRepository());
    await authProvider.login(email: 'owner@example.com', password: 'password');

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<AuthProvider>.value(value: authProvider),
          ChangeNotifierProvider<VisitProvider>.value(value: provider),
        ],
        child: const MaterialApp(
          home: VisitListScreen(
            ownerMode: true,
            listingId: 7,
            listingTitle: 'Maison Himbi',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Visites · Maison Himbi'), findsOneWidget);
    expect(repository.requestedListingId, 7);
    expect(repository.requestedOwnerMode, isTrue);
  });
}

class _FakeAuthRepository implements AuthRepository {
  @override
  Future<User> login({
    required String email,
    required String password,
    bool rememberMe = false,
  }) async => User(
    id: 2,
    name: email.startsWith('tenant') ? 'Aline' : 'Jean M.',
    email: email,
    roles: email.startsWith('tenant') ? const ['tenant'] : const ['owner'],
  );

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeVisitRepository implements VisitRepository {
  int? requestedListingId;
  bool? requestedOwnerMode;
  String? requestedCategory;

  @override
  Future<VisitPage> getVisits({
    required bool ownerMode,
    int? listingId,
    int page = 1,
    int perPage = 20,
    String? search,
    String? category,
  }) async {
    requestedListingId = listingId;
    requestedOwnerMode = ownerMode;
    requestedCategory = category;
    final items = category == 'confirmed'
        ? <Visit>[]
        : [
            Visit(
              id: 1,
              reference: 'VST-20261216-ABC123',
              listingId: 7,
              tenantId: 5,
              ownerId: 2,
              status: 'pending',
              nextActionBy: 'owner',
              requestedAt: DateTime(2026, 12, 15, 9),
              requestedFor: DateTime(2026, 12, 20, 14),
              listingTitle: 'Maison Himbi',
              propertyType: 'house',
              neighborhood: 'Himbi',
              monthlyRent: 250,
              currency: 'USD',
              tenantName: 'Patrick K.',
              ownerName: 'Jean M.',
            ),
          ];
    return VisitPage(
      visits: items,
      total: items.length,
      currentPage: page,
      lastPage: page,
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
  Future<Visit> getVisit({required int id, required bool ownerMode}) =>
      throw UnimplementedError();

  @override
  Future<Visit> requestVisit({
    required int listingId,
    required DateTime requestedFor,
    String? message,
  }) => throw UnimplementedError();

  @override
  Future<Visit> acceptVisit(int id) => throw UnimplementedError();

  @override
  Future<Visit> rejectVisit(int id, {String? reason}) =>
      throw UnimplementedError();

  @override
  Future<Visit> confirmVisit({required int id, required bool ownerMode}) =>
      throw UnimplementedError();

  @override
  Future<Visit> declineProposal({
    required int id,
    required bool ownerMode,
    String? reason,
  }) => throw UnimplementedError();

  @override
  Future<Visit> proposeTime({
    required int id,
    required bool ownerMode,
    required DateTime proposedFor,
    String? reason,
  }) => throw UnimplementedError();

  @override
  Future<Visit> cancelVisit({
    required int id,
    required bool ownerMode,
    String? reason,
  }) => throw UnimplementedError();

  @override
  Future<Visit> completeVisit(
    int id, {
    required bool noShow,
    String? noShowBy,
    String? reason,
  }) => throw UnimplementedError();
}
