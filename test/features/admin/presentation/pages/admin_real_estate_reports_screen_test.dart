import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:logefacile/features/admin/data/sources/admin_real_estate_report_api.dart';
import 'package:logefacile/features/admin/presentation/pages/admin_real_estate_reports_screen.dart';
import 'package:logefacile/features/shared/auth/domain/entities/user.dart';
import 'package:logefacile/features/shared/auth/presentation/providers/auth_provider.dart';

class _FakeAuthProvider extends AuthProvider {
  _FakeAuthProvider({this.permissions = const ['admin.visits.view']});

  final List<String> permissions;

  @override
  User? get user => const User(
    id: 7,
    name: 'Agent administratif',
    email: 'agent@example.test',
    roles: ['admin_staff'],
    permissions: [],
  ).copyWith(permissions: permissions);
}

class _FakeRealEstateReportApi extends AdminRealEstateReportApi {
  int requestedPage = 1;
  String requestedPeriod = '';
  String requestedReport = '';
  Map<String, String> requestedFilters = const {};

  @override
  Future<Map<String, dynamic>> getReport({
    required String report,
    String period = '30d',
    String? from,
    String? to,
    String? timezone,
    String? groupBy,
    Map<String, String> filters = const {},
    int page = 1,
    int perPage = 25,
  }) async {
    expect(timezone, 'Africa/Kinshasa');
    requestedReport = report;
    requestedPage = page;
    requestedPeriod = period;
    requestedFilters = Map.of(filters);
    return {
      'domain': 'visits',
      'period': {
        'from': '2026-11-19T00:00:00+02:00',
        'to_exclusive': '2026-12-19T00:00:00+02:00',
        'timezone': 'Africa/Kinshasa',
        'group_by': 'day',
      },
      'generated_at': '2026-12-19T10:00:00+02:00',
      'summary': {
        'requests_received': 2,
        'average_first_owner_action_minutes': 20,
        'requests_without_owner_action': 1,
      },
      'comparison': {
        'metrics': {
          'requests_received': {
            'current': 2,
            'previous': 1,
            'change_percent': 100,
          },
        },
      },
      'rows': {
        'data': [
          {
            'id': 42,
            'name': 'Jean Doe',
            'email': 'jean@example.test',
            'status': 'confirmed',
            'created_at': '2026-12-19T10:00:00+02:00',
            'metadata': {
              'roles': ['tenant'],
            },
          },
        ],
        'current_page': page,
        'last_page': 2,
        'total': 26,
      },
      'series': [
        {'period': '2026-12-01', 'value': 1},
        {'period': '2026-12-02', 'value': 2},
      ],
      'breakdown': {
        'by_status': [
          {'label': 'confirmed', 'value': 2},
          {'label': 'pending', 'value': 1},
        ],
      },
      'unavailable_metrics': {},
      'definitions': {'requests_received': 'Nombre de demandes créées.'},
    };
  }
}

void main() {
  testWidgets('renders real-estate visit metrics from the API', (tester) async {
    tester.view.physicalSize = const Size(360, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final api = _FakeRealEstateReportApi();
    await tester.pumpWidget(
      ChangeNotifierProvider<AuthProvider>(
        create: (_) => _FakeAuthProvider(),
        child: MaterialApp(home: AdminRealEstateReportsScreen(api: api)),
      ),
    );
    await tester.pumpAndSettle();
    expect(api.requestedReport, 'visits');

    expect(find.text('Analyses immobilières'), findsOneWidget);
    expect(find.text('Demandes reçues'), findsWidgets);
    expect(find.text('2'), findsWidgets);
    expect(find.text('Délai moyen de première action (min)'), findsOneWidget);
    expect(find.text('20'), findsOneWidget);
    expect(find.text('Sans action du propriétaire'), findsOneWidget);
    expect(find.text('1'), findsWidgets);
    expect(find.text('Jean Doe'), findsOneWidget);
    expect(find.text('Confirmé'), findsWidgets);
    expect(find.text('En attente'), findsOneWidget);
    expect(find.textContaining('roles'), findsNothing);
    expect(find.text('Affichage 1–1 sur 26'), findsOneWidget);
    expect(find.byTooltip('Page précédente'), findsOneWidget);
    expect(find.byTooltip('Page suivante'), findsOneWidget);
    expect(find.text('7 jours'), findsOneWidget);
    expect(find.text('30 jours'), findsOneWidget);
    expect(find.text('Aujourd’hui'), findsOneWidget);
    final periodList = find.byKey(const ValueKey('real-estate-report-periods'));
    await tester.drag(periodList, const Offset(-800, 0));
    await tester.pumpAndSettle();
    expect(find.text('Ce mois'), findsOneWidget);
    expect(find.text('Mois précédent'), findsOneWidget);
    expect(find.text('Cette année'), findsOneWidget);
    expect(find.text('Granularité'), findsOneWidget);
    expect(api.requestedPeriod, '30d');
    expect(api.requestedPage, 1);
    expect(tester.takeException(), isNull);

    await tester.ensureVisible(find.text('Affichage 1–1 sur 26'));
    await tester.tap(find.byTooltip('Page suivante'));
    await tester.pumpAndSettle();
    expect(api.requestedPage, 2);

    await tester.ensureVisible(find.text('7 jours'));
    await tester.tap(find.text('7 jours'));
    await tester.pumpAndSettle();
    expect(api.requestedPeriod, '7d');
    expect(api.requestedPage, 1);

    await tester.ensureVisible(find.text('Aujourd’hui'));
    await tester.tap(find.text('Aujourd’hui'));
    await tester.pumpAndSettle();
    expect(api.requestedPeriod, 'today');
    expect(tester.takeException(), isNull);
  });

  testWidgets('exposes filters supported by the users report', (tester) async {
    tester.view.physicalSize = const Size(360, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final api = _FakeRealEstateReportApi();
    await tester.pumpWidget(
      ChangeNotifierProvider<AuthProvider>(
        create: (_) => _FakeAuthProvider(permissions: ['admin.users.view']),
        child: MaterialApp(home: AdminRealEstateReportsScreen(api: api)),
      ),
    );
    await tester.pumpAndSettle();

    expect(api.requestedReport, 'users');
    final roleFilter = find.byKey(const ValueKey('report-filter-role'));
    await tester.ensureVisible(roleFilter);
    await tester.tap(roleFilter);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Client').last);
    await tester.pumpAndSettle();

    expect(api.requestedFilters['role'], 'client');
    expect(tester.takeException(), isNull);
  });

  testWidgets('keeps report controls usable at phone width', (tester) async {
    tester.view.physicalSize = const Size(360, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ChangeNotifierProvider<AuthProvider>(
        create: (_) => _FakeAuthProvider(),
        child: MaterialApp(
          home: AdminRealEstateReportsScreen(api: _FakeRealEstateReportApi()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Analyses immobilières'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
