import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:logefacile/features/admin/presentation/widgets/admin_scaffold.dart';
import 'package:logefacile/routes/app_routes.dart';
import 'package:logefacile/features/auth/domain/repositories/auth_repository.dart';
import 'package:logefacile/features/auth/presentation/providers/auth_provider.dart';

void main() {
  testWidgets('admin navigation and drawer fit a compact mobile viewport', (
    tester,
  ) async {
    final authRepository = _AuthRepositoryFake();
    await tester.pumpWidget(
      ChangeNotifierProvider<AuthProvider>(
        create: (_) => AuthProvider(authRepository: authRepository),
        child: MaterialApp(
          routes: {
            AppRoutes.login: (_) => const Scaffold(
              body: Center(child: Text('Écran de connexion')),
            ),
          },
          home: MediaQuery(
            data: const MediaQueryData(size: Size(320, 720)),
            child: AdminScaffold(
              title: 'Tableau de bord',
              subtitle: 'Espace administration',
              currentRoute: '/admin/dashboard',
              onNavigate: (_) {},
              child: const Center(child: Text('Contenu')),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Accueil'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.byIcon(Icons.menu_rounded));
    await tester.pumpAndSettle();

    expect(find.text('Dashboard'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.enterText(find.byType(TextField), 'stock');
    await tester.pumpAndSettle();

    expect(find.text('Stocks'), findsOneWidget);
    expect(find.text('Dashboard'), findsNothing);
    expect(tester.takeException(), isNull);

    await tester.tap(find.byTooltip('Effacer la recherche'));
    await tester.pumpAndSettle();

    expect(find.text('Dashboard'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Déconnexion'));
    await tester.pumpAndSettle();

    expect(authRepository.logoutCalled, isTrue);
    expect(find.text('Écran de connexion'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

class _AuthRepositoryFake implements AuthRepository {
  bool logoutCalled = false;

  @override
  Future<void> logout() async {
    logoutCalled = true;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
