import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:logefacile/features/admin/data/sources/admin_support_api.dart';
import 'package:logefacile/features/admin/presentation/pages/admin_support_screens.dart';
import 'package:logefacile/features/admin/presentation/providers/admin_support_provider.dart';
import 'package:logefacile/features/shared/auth/domain/entities/user.dart';
import 'package:logefacile/features/shared/auth/domain/repositories/auth_repository.dart';
import 'package:logefacile/features/shared/auth/presentation/providers/auth_provider.dart';
import 'package:logefacile/routes/app_routes.dart';

void main() {
  test(
    'applies the newest filter after an inbox request is already running',
    () async {
      final api = _QueuedAdminSupportApiFake();
      final provider = AdminSupportProvider(api: api);
      addTearDown(provider.dispose);

      final initialLoad = provider.loadInbox();
      provider.setFilter('priority', 'urgent');
      api.firstRequest.complete({
        'data': [],
        'pagination': {'current_page': 1, 'last_page': 1, 'total': 0},
      });
      await initialLoad;

      expect(api.priorities, [null, 'urgent']);
      expect(provider.filters['priority'], 'urgent');
    },
  );

  testWidgets('support filters and statistics fit a narrow phone layout', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final auth = AuthProvider(
      authRepository: _AuthRepositoryFake(
        const User(
          id: 1,
          name: 'Administrateur',
          email: 'admin@example.test',
          roles: ['admin'],
        ),
      ),
    );
    await auth.init();
    final support = AdminSupportProvider(api: _TicketAdminSupportApiFake());
    addTearDown(support.dispose);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<AuthProvider>.value(value: auth),
          ChangeNotifierProvider<AdminSupportProvider>.value(value: support),
        ],
        child: const MaterialApp(home: AdminSupportInboxScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Vue d’ensemble'), findsOneWidget);
    expect(find.text('Filtres rapides'), findsOneWidget);
    expect(find.text('Messages non lus'), findsOneWidget);
    expect(support.tickets, hasLength(1));
    await tester.drag(
      find.byKey(const ValueKey('admin-support-inbox-list')),
      const Offset(0, -1200),
    );
    await tester.pumpAndSettle();
    expect(find.text('SUP-20261221-ABC123'), findsOneWidget);
    expect(find.text('Charger plus de tickets'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('support inbox can navigate to another admin destination', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1440, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final auth = AuthProvider(
      authRepository: _AuthRepositoryFake(
        const User(
          id: 1,
          name: 'Administrateur',
          email: 'admin@example.test',
          roles: ['admin'],
        ),
      ),
    );
    await auth.init();

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<AuthProvider>.value(value: auth),
          ChangeNotifierProvider(
            create: (_) => AdminSupportProvider(api: _AdminSupportApiFake()),
          ),
        ],
        child: MaterialApp(
          home: const AdminSupportInboxScreen(),
          onGenerateRoute: (settings) => MaterialPageRoute<void>(
            settings: settings,
            builder: (_) =>
                Scaffold(body: Text('destination:${settings.name}')),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Annonces').first);
    await tester.pumpAndSettle();

    expect(find.text('destination:${AppRoutes.adminListings}'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'support ticket detail can navigate to another admin destination',
    (tester) async {
      tester.view.physicalSize = const Size(2200, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final auth = AuthProvider(
        authRepository: _AuthRepositoryFake(
          const User(
            id: 1,
            name: 'Administrateur',
            email: 'admin@example.test',
            roles: ['admin'],
          ),
        ),
      );
      await auth.init();

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<AuthProvider>.value(value: auth),
            ChangeNotifierProvider(
              create: (_) => AdminSupportProvider(api: _AdminSupportApiFake()),
            ),
          ],
          child: MaterialApp(
            home: const AdminSupportDetailScreen(ticketId: 7),
            onGenerateRoute: (settings) => MaterialPageRoute<void>(
              settings: settings,
              builder: (_) =>
                  Scaffold(body: Text('destination:${settings.name}')),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Annonces').first);
      await tester.pumpAndSettle();

      expect(
        find.text('destination:${AppRoutes.adminListings}'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );
}

class _AdminSupportApiFake extends AdminSupportApi {
  @override
  Future<Map<String, dynamic>> getTickets({
    required int page,
    required int perPage,
    String? search,
    String? status,
    String? priority,
    String? category,
    int? assignedTo,
    bool? unassignedOnly,
    bool? urgentOnly,
    bool? unreadOnly,
    DateTime? dateFrom,
    DateTime? dateTo,
  }) async => {
    'data': [],
    'pagination': {'current_page': 1, 'last_page': 1},
  };

  @override
  Future<Map<String, dynamic>> getStats() async => {
    'data': <String, dynamic>{
      'total': 24,
      'open': 8,
      'urgent': 3,
      'in_progress': 5,
      'waiting_user': 4,
      'unassigned': 2,
      'resolved': 6,
    },
  };

  @override
  Future<Map<String, dynamic>> getAgents() async => {'data': []};

  @override
  Future<Map<String, dynamic>> getTicket(int ticketId) async => {'data': null};
}

class _QueuedAdminSupportApiFake extends _AdminSupportApiFake {
  final firstRequest = Completer<Map<String, dynamic>>();
  final priorities = <String?>[];

  @override
  Future<Map<String, dynamic>> getTickets({
    required int page,
    required int perPage,
    String? search,
    String? status,
    String? priority,
    String? category,
    int? assignedTo,
    bool? unassignedOnly,
    bool? urgentOnly,
    bool? unreadOnly,
    DateTime? dateFrom,
    DateTime? dateTo,
  }) {
    priorities.add(priority);
    if (priorities.length == 1) return firstRequest.future;
    return Future.value({
      'data': [],
      'pagination': {'current_page': 1, 'last_page': 1, 'total': 0},
    });
  }
}

class _TicketAdminSupportApiFake extends _AdminSupportApiFake {
  @override
  Future<Map<String, dynamic>> getTickets({
    required int page,
    required int perPage,
    String? search,
    String? status,
    String? priority,
    String? category,
    int? assignedTo,
    bool? unassignedOnly,
    bool? urgentOnly,
    bool? unreadOnly,
    DateTime? dateFrom,
    DateTime? dateTo,
  }) async => {
    'data': [
      {
        'id': 42,
        'ticket_number': 'SUP-20261221-ABC123',
        'user_id': 9,
        'subject':
            'Le propriétaire ne répond plus au sujet de la visite planifiée',
        'description': 'Demande de support',
        'category': 'visit_problem',
        'status': 'waiting_user',
        'priority': 'urgent',
        'user': {'name': 'Locataire de test avec un nom long'},
        'assigned_agent': {'name': 'Agent support'},
        'created_at': '2026-12-21T10:00:00Z',
        'last_activity_at': '2026-12-21T11:00:00Z',
        'unread_user_messages_count': 2,
      },
    ],
    'pagination': {'current_page': 1, 'last_page': 3, 'total': 45},
  };
}

class _AuthRepositoryFake implements AuthRepository {
  const _AuthRepositoryFake(this.user);

  final User user;

  @override
  Future<bool> isLoggedIn() async => true;

  @override
  Future<User?> getStoredUser() async => user;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
