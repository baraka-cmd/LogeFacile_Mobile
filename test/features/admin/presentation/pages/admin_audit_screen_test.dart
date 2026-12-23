import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:logefacile/features/admin/data/sources/admin_governance_api.dart';
import 'package:logefacile/features/admin/presentation/pages/admin_audit_screen.dart';
import 'package:logefacile/features/shared/auth/domain/repositories/auth_repository.dart';
import 'package:logefacile/features/shared/auth/presentation/providers/auth_provider.dart';

void main() {
  testWidgets('shows audit activity and opens its event details', (tester) async {
    tester.view.physicalSize = const Size(390, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final api = _AuditApiFake({
      'logs': [
        {
          'id': 21,
          'description': 'Modération d’une annonce immobilière',
          'action': 'moderate_listing',
          'actor': 'Administrateur LogeFacile',
          'actor_role': 'admin',
          'module': 'listings',
          'target_type': 'listing',
          'target_id': 428,
          'reason': 'Annonce non conforme.',
          'result': 'success',
          'correlation_id': 'req-21',
          'created_at': '2026-12-10T12:30:00Z',
        },
      ],
    });

    await tester.pumpWidget(_app(api));
    await tester.pumpAndSettle();

    expect(api.requests, contains('logs'));
    expect(find.text('Traçabilité des opérations'), findsOneWidget);
    expect(find.text('Modération d’une annonce immobilière'), findsOneWidget);
    expect(find.text('Administrateur LogeFacile'), findsOneWidget);

    await tester.tap(find.text('Modération d’une annonce immobilière'));
    await tester.pumpAndSettle();

    expect(api.detailRequests, contains(21));
    expect(find.textContaining('Identifiant cible'), findsOneWidget);
    expect(find.textContaining('428'), findsWidgets);
    expect(find.textContaining('Annonce non conforme.'), findsOneWidget);
  });

  testWidgets('loads the next server page on demand', (tester) async {
    tester.view.physicalSize = const Size(390, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final api = _AuditApiFake(
      {'logs': [{'id': 1, 'description': 'Première opération', 'action': 'update'}]},
      pages: {
        1: [{'id': 1, 'description': 'Première opération', 'action': 'update'}],
        2: [{'id': 2, 'description': 'Deuxième opération', 'action': 'update'}],
      },
    );

    await tester.pumpWidget(_app(api));
    await tester.pumpAndSettle();
    expect(find.text('Première opération'), findsOneWidget);

    await tester.ensureVisible(find.text('Charger la suite'));
    await tester.tap(find.text('Charger la suite'));
    await tester.pumpAndSettle();

    expect(api.requestedPages, contains(2));
    expect(find.text('Deuxième opération'), findsOneWidget);
  });

  testWidgets('shows severity summary and badges in the security view', (tester) async {
    tester.view.physicalSize = const Size(390, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final api = _AuditApiFake({
      'security': [
        {
          'description': 'Tentative de connexion refusée',
          'event_type': 'login_failed',
          'severity': 'critical',
          'actor': 'Utilisateur inconnu',
          'created_at': '2026-12-10T12:30:00Z',
        },
        {
          'description': 'Connexion inhabituelle détectée',
          'event_type': 'unusual_login',
          'severity': 'warning',
          'created_at': '2026-12-10T11:30:00Z',
        },
      ],
    });

    await tester.pumpWidget(_app(api));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sécurité'));
    await tester.pumpAndSettle();

    expect(api.requests, contains('security'));
    expect(find.text('Dans cette vue'), findsOneWidget);
    expect(find.text('Critique'), findsWidgets);
    expect(find.text('Alerte'), findsWidgets);
    expect(find.text('Tentative de connexion refusée'), findsOneWidget);
    expect(find.text('Connexion inhabituelle détectée'), findsOneWidget);
  });
}

Widget _app(_AuditApiFake api) => MultiProvider(
  providers: [
    ChangeNotifierProvider<AuthProvider>(
      create: (_) => AuthProvider(authRepository: _AuthRepositoryFake()),
    ),
  ],
  child: MaterialApp(home: AdminAuditScreen(api: api)),
);

class _AuditApiFake extends AdminGovernanceApi {
  _AuditApiFake(this.itemsBySection, {this.pages = const {}}) : super();

  final Map<String, List<Map<String, dynamic>>> itemsBySection;
  final Map<int, List<Map<String, dynamic>>> pages;
  final List<String> requests = [];
  final List<int> detailRequests = [];
  final List<int> requestedPages = [];

  @override
  Future<Map<String, dynamic>> getAuditLogPage(
    String section, {
    Map<String, dynamic>? filters,
  }) async {
    requests.add(section);
    final page = (filters?['page'] as num?)?.toInt() ?? 1;
    requestedPages.add(page);
    final items = pages[page] ?? itemsBySection[section] ?? [];
    return {
      'items': items,
      'current_page': page,
      'last_page': pages.isEmpty ? 1 : pages.keys.reduce((a, b) => a > b ? a : b),
      'total': pages.isEmpty ? items.length : pages.values.fold<int>(0, (sum, value) => sum + value.length),
    };
  }

  @override
  Future<Map<String, dynamic>> getAuditLogDetail(int id) async {
    detailRequests.add(id);
    return itemsBySection['logs']!.firstWhere((entry) => entry['id'] == id);
  }

  @override
  Future<List<Map<String, dynamic>>> getAuditLogs(String section, {Map<String, dynamic>? filters}) async {
    requests.add(section);
    return itemsBySection[section] ?? [];
  }
}

class _AuthRepositoryFake implements AuthRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
