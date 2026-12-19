import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logefacile/core/constants/app_colors.dart';
import 'package:logefacile/features/auth/domain/entities/user.dart';
import 'package:logefacile/features/auth/domain/entities/user_role.dart';
import 'package:logefacile/features/auth/presentation/providers/auth_provider.dart';
import 'package:logefacile/features/navigation/presentation/widgets/role_based_drawer.dart';
import 'package:logefacile/features/navigation/presentation/widgets/role_based_navigation.dart';
import 'package:logefacile/routes/app_routes.dart';
import 'package:logefacile/shared/widgets/navigation/logefacile_bottom_navigation.dart';
import 'package:provider/provider.dart';

void main() {
  for (final (role, route, label, icon) in [
    ('tenant', AppRoutes.explore, 'Explorer', Icons.explore),
    ('owner', AppRoutes.myListings, 'Annonces', Icons.home_work),
  ]) {
    testWidgets('$role keeps the active destination highlighted', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        ChangeNotifierProvider<AuthProvider>.value(
          value: _AuthenticatedAuthProvider(
            User(
              id: 2,
              name: 'Aline K.',
              email: 'aline@example.test',
              roles: [role],
            ),
          ),
          child: MaterialApp(
            routes: {
              route: (_) => const Scaffold(
                bottomNavigationBar: LogeFacileBottomNavigation(),
              ),
            },
            home: Scaffold(
              body: Builder(
                builder: (context) => TextButton(
                  onPressed: () => Navigator.pushNamed(context, route),
                  child: const Text('Open destination'),
                ),
              ),
              bottomNavigationBar: const LogeFacileBottomNavigation(),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open destination'));
      await tester.pumpAndSettle();

      final activeIcon = tester.widget<Icon>(find.byIcon(icon));
      expect(activeIcon.color, AppColors.accentPressed);
      final activeLabel = tester.widget<Text>(find.text(label));
      expect(activeLabel.style?.color, AppColors.black);
      expect(activeLabel.style?.fontWeight, FontWeight.w700);
      expect(tester.takeException(), isNull);
    });
  }

  for (final role in ['owner', 'tenant', 'client']) {
    testWidgets('$role navigation uses legible labels and LogeFacile orange', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        ChangeNotifierProvider<AuthProvider>.value(
          value: _AuthenticatedAuthProvider(
            User(
              id: 2,
              name: 'Aline K.',
              email: 'aline@example.test',
              roles: [role],
            ),
          ),
          child: MaterialApp(
            home: Scaffold(
              bottomNavigationBar: RoleBasedNavigation(
                roleItems: {
                  if (role == 'owner')
                    UserRole.owner: RoleNavigationItems.ownerItems,
                  if (role == 'tenant')
                    UserRole.tenant: RoleNavigationItems.tenantItems,
                  if (role == 'client')
                    UserRole.client: RoleNavigationItems.clientItems,
                },
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final label = tester.widget<Text>(find.text('Accueil'));
      expect(label.style?.fontSize, greaterThanOrEqualTo(11));
      expect(label.style?.fontWeight, FontWeight.w700);
      final activeIconFinder = find.byIcon(
        role == 'owner' ? Icons.dashboard : Icons.home,
      );
      expect(activeIconFinder, findsOneWidget);
      final activeIcon = tester.widget<Icon>(activeIconFinder);
      expect(activeIcon.color, AppColors.accentPressed);
      expect(tester.takeException(), isNull);
    });

    testWidgets('$role drawer has LogeFacile branding and profile identity', (
      tester,
    ) async {
      await tester.pumpWidget(
        ChangeNotifierProvider<AuthProvider>.value(
          value: _AuthenticatedAuthProvider(
            User(
              id: 2,
              name: 'Aline K.',
              email: 'aline@example.test',
              roles: [role],
            ),
          ),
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
          ),
        ),
      );

      await tester.tap(find.text('Ouvrir'));
      await tester.pumpAndSettle();

      expect(find.text('LogeFacile'), findsOneWidget);
      expect(find.text('Aline K.'), findsOneWidget);
      expect(find.text('aline@example.test'), findsOneWidget);
      expect(
        find.text('Espace propriétaire'),
        role == 'owner' ? findsOneWidget : findsNothing,
      );
      expect(
        find.text('Espace locataire'),
        role == 'tenant' ? findsOneWidget : findsNothing,
      );
      expect(
        find.text('Espace client'),
        role == 'client' ? findsOneWidget : findsNothing,
      );
      expect(find.textContaining('ShopPro'), findsNothing);
      expect(tester.takeException(), isNull);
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
