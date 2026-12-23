import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logefacile/features/shared/auth/domain/entities/user.dart';
import 'package:logefacile/features/shared/auth/presentation/providers/auth_provider.dart';
import 'package:logefacile/routes/app_routes.dart';
import 'package:logefacile/shared/widgets/navigation/logefacile_drawer.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets('tenant drawer uses the branded property navigation', (
    tester,
  ) async {
    String? openedRoute;
    await tester.pumpWidget(
      ChangeNotifierProvider<AuthProvider>.value(
        value: _AuthenticatedAuthProvider(
          User(
            id: 8,
            name: 'Aline K.',
            email: 'aline@example.test',
            roles: const ['tenant'],
          ),
        ),
        child: MaterialApp(
          home: Scaffold(
            drawer: const LogeFacileDrawer(),
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => Scaffold.of(context).openDrawer(),
                child: const Text('Ouvrir'),
              ),
            ),
          ),
          onGenerateRoute: (settings) {
            openedRoute = settings.name;
            return MaterialPageRoute<void>(
              settings: settings,
              builder: (_) => const Scaffold(body: Text('Destination')),
            );
          },
        ),
      ),
    );

    await tester.tap(find.text('Ouvrir'));
    await tester.pumpAndSettle();

    expect(find.text('Espace locataire'), findsOneWidget);
    expect(find.text('RECHERCHE IMMOBILIÈRE'), findsOneWidget);
    expect(find.text('Mes visites'), findsOneWidget);
    expect(tester.takeException(), isNull);

    final visitsDestination = find.text('Mes visites');
    await tester.ensureVisible(visitsDestination);
    await tester.pumpAndSettle();
    await tester.tap(visitsDestination);
    await tester.pumpAndSettle();
    expect(openedRoute, AppRoutes.visits);
  });
}

class _AuthenticatedAuthProvider extends AuthProvider {
  _AuthenticatedAuthProvider(this._user);

  final User _user;

  @override
  bool get isAuthenticated => true;

  @override
  User? get user => _user;
}
