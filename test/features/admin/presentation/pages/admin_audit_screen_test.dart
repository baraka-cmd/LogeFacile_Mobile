import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:logefacile/features/admin/data/sources/admin_governance_api.dart';
import 'package:logefacile/features/admin/presentation/pages/admin_audit_screen.dart';
import 'package:logefacile/features/auth/domain/repositories/auth_repository.dart';
import 'package:logefacile/features/auth/presentation/providers/auth_provider.dart';

void main() {
  testWidgets('shows audit activity and opens its event details', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final api = _AuditApiFake({
      'logs': [
        {
          'description': 'Modification du profil vendeur',
          'action': 'update',
          'actor': 'Admin ShopPro',
          'module': 'sellers',
          'target_type': 'seller',
          'target_id': 42,
          'created_at': '2026-12-10T12:30:00Z',
        },
      ],
    });

    await tester.pumpWidget(_app(api));
    await tester.pumpAndSettle();

    expect(api.requests, contains('logs'));
    expect(find.text('Traçabilité des opérations'), findsOneWidget);
    expect(find.text('Modification du profil vendeur'), findsOneWidget);
    expect(find.text('Admin ShopPro'), findsOneWidget);

    await tester.tap(find.text('Modification du profil vendeur'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Identifiant cible'), findsOneWidget);
    expect(find.textContaining('42'), findsWidgets);
  });

  testWidgets('shows severity summary and badges in the security view', (
    tester,
  ) async {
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
  _AuditApiFake(this.itemsBySection) : super(dio: Dio());

  final Map<String, List<Map<String, dynamic>>> itemsBySection;
  final List<String> requests = [];

  @override
  Future<List<Map<String, dynamic>>> getAuditLogs(
    String section, {
    Map<String, dynamic>? filters,
  }) async {
    requests.add(section);
    return itemsBySection[section] ?? [];
  }
}

class _AuthRepositoryFake implements AuthRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
