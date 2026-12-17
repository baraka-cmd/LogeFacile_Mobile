import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logefacile/features/auth/domain/entities/user.dart';
import 'package:logefacile/features/auth/presentation/providers/auth_provider.dart';
import 'package:logefacile/features/navigation/presentation/widgets/role_based_drawer.dart';
import 'package:logefacile/routes/app_routes.dart';
import 'package:provider/provider.dart';

void main() {
  for (final role in ['tenant', 'client']) {
    testWidgets('drawer opens LogeFacile favorites for the $role role', (
      tester,
    ) async {
      String? openedRoute;
      final authProvider = _AuthenticatedAuthProvider(
        User(
          id: 1,
          name: 'Locataire',
          email: 'tenant@example.test',
          roles: [role],
        ),
      );

      await tester.pumpWidget(
        ChangeNotifierProvider<AuthProvider>.value(
          value: authProvider,
          child: MaterialApp(
            home: Scaffold(
              drawer: const RoleBasedDrawer(),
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
      await tester.tap(find.text('Mes favoris'));
      await tester.pumpAndSettle();

      expect(openedRoute, AppRoutes.listingFavorites);
    });
  }
}

class _AuthenticatedAuthProvider extends AuthProvider {
  _AuthenticatedAuthProvider(this._user);

  final User _user;

  @override
  bool get isAuthenticated => true;

  @override
  User? get user => _user;
}
