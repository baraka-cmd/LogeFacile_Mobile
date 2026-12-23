import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:logefacile/features/admin/visits/data/sources/admin_visit_api.dart';
import 'package:logefacile/features/admin/visits/presentation/providers/admin_visit_provider.dart';
import 'package:logefacile/features/admin/visits/presentation/screens/admin_visits_screen.dart';
import 'package:logefacile/features/shared/auth/domain/entities/user.dart';
import 'package:logefacile/features/shared/auth/presentation/providers/auth_provider.dart';

class _FakeAuthProvider extends AuthProvider {
  @override
  User? get user => const User(
    id: 7,
    name: 'Agent administratif',
    email: 'agent@example.test',
    roles: ['admin_staff'],
    permissions: ['admin.visits.view', 'admin.visit_disputes.view'],
  );
}

class _FakeAdminVisitApi extends AdminVisitApi {
  Map<String, String> requestedFilters = const {};

  @override
  Future<Map<String, dynamic>> visits(Map<String, String> filters) async {
    requestedFilters = Map.of(filters);
    final page = int.tryParse(filters['page'] ?? '1') ?? 1;
    return {
      'success': true,
      'data': [
        {
          'id': 42,
          'reference': 'VIS-00042',
          'status': 'confirmed',
          'requested_for': '2026-12-22T10:00:00+02:00',
          'listing': {'title': 'Appartement lumineux', 'neighborhood': 'Himbi'},
          'tenant': {'name': 'Jean Doe'},
          'owner': {'name': 'Marie Doe'},
          'disputes': [],
        },
      ],
      'summary': {
        'total': 26,
        'pending': 2,
        'awaiting_tenant_confirmation': 1,
        'reschedule_pending': 0,
        'confirmed': 5,
        'completed': 1,
        'cancelled': 1,
        'open_disputes': 3,
        'awaiting_response': 1,
      },
      'pagination': {
        'current_page': page,
        'last_page': 2,
        'per_page': 25,
        'total': 26,
      },
    };
  }

  @override
  Future<Map<String, dynamic>> owners(Map<String, String> filters) async => {
    'success': true,
    'data': const [],
    'pagination': {
      'current_page': 1,
      'last_page': 1,
      'per_page': 25,
      'total': 0,
    },
  };
}

void main() {
  testWidgets('loads the admin visit page and supports filters and paging', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final api = _FakeAdminVisitApi();
    String? openedRoute;
    await tester.pumpWidget(
      ChangeNotifierProvider<AuthProvider>(
        create: (_) => _FakeAuthProvider(),
        child: ChangeNotifierProvider<AdminVisitProvider>(
          create: (_) => AdminVisitProvider(api: api),
          child: MaterialApp(
            home: const AdminVisitsScreen(),
            onGenerateRoute: (settings) {
              openedRoute = settings.name;
              return MaterialPageRoute<void>(
                builder: (_) => const Scaffold(body: Text('Fiche visite')),
              );
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(api.requestedFilters['page'], '1');
    expect(find.text('Visites immobilières'), findsOneWidget);
    final listScrollable = find
        .descendant(
          of: find.byKey(const ValueKey('admin-visits-scroll')),
          matching: find.byType(Scrollable),
        )
        .first;
    await tester.ensureVisible(find.text('Contestées'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.ancestor(
        of: find.text('Contestées'),
        matching: find.byType(FilterChip),
      ),
    );
    await tester.pumpAndSettle();
    expect(api.requestedFilters['has_dispute'], 'true');

    await tester.scrollUntilVisible(
      find.text('Appartement lumineux'),
      240,
      scrollable: listScrollable,
    );
    expect(find.text('Appartement lumineux'), findsOneWidget);
    expect(find.text('VIS-00042'), findsOneWidget);
    expect(find.text('Contestations ouvertes'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.scrollUntilVisible(
      find.byTooltip('Page suivante'),
      240,
      scrollable: listScrollable,
    );
    await tester.tap(find.byTooltip('Page suivante'));
    await tester.pumpAndSettle();
    expect(api.requestedFilters['page'], '2');

    await tester.scrollUntilVisible(
      find.text('Appartement lumineux'),
      240,
      scrollable: listScrollable,
    );
    await tester.tap(find.text('Appartement lumineux'));
    await tester.pumpAndSettle();
    expect(openedRoute, '/admin/visits/detail');
  });
}
