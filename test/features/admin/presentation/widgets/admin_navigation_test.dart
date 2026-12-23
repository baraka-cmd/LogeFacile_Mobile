import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:logefacile/routes/app_routes.dart';

import 'package:logefacile/features/admin/presentation/widgets/admin_bottom_nav_bar.dart';
import 'package:logefacile/features/admin/presentation/widgets/admin_scaffold.dart';
import 'package:logefacile/features/admin/presentation/widgets/admin_sidebar.dart';
import 'package:logefacile/features/shared/auth/domain/entities/user.dart';
import 'package:logefacile/features/shared/auth/domain/repositories/auth_repository.dart';
import 'package:logefacile/features/shared/auth/presentation/providers/auth_provider.dart';

void main() {
  Future<void> pumpAdmin(
    WidgetTester tester, {
    required Size size,
    User? user,
    String currentRoute = '/admin/dashboard',
    ValueChanged<String>? onNavigate,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
    final authProvider = AuthProvider(
      authRepository: _AuthRepositoryFake(
        user ??
            const User(
              id: 1,
              name: 'Administrateur LogeFacile',
              email: 'admin@logefacile.test',
              roles: ['admin'],
            ),
      ),
    );
    await authProvider.login(email: 'admin@logefacile.test', password: 'test');
    await tester.pumpWidget(
      ChangeNotifierProvider<AuthProvider>.value(
        value: authProvider,
        child: MaterialApp(
          home: AdminScaffold(
            title: 'Tableau de bord',
            subtitle: 'Pilotage de LogeFacile',
            currentRoute: currentRoute,
            onNavigate: onNavigate ?? (_) {},
            child: const Center(child: Text('Contenu administratif')),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('mobile uses drawer and a five-destination bottom navigation', (
    tester,
  ) async {
    await pumpAdmin(tester, size: const Size(390, 844));

    expect(find.byType(AdminBottomNavBar), findsOneWidget);
    expect(find.byIcon(Icons.menu_rounded), findsOneWidget);
    expect(find.text('Accueil'), findsOneWidget);
    expect(find.text('Comptes'), findsOneWidget);
    expect(find.text('Alertes'), findsOneWidget);
    expect(find.text('Analyses'), findsOneWidget);
    expect(find.text('Plus'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.byTooltip('Ouvrir la navigation'));
    await tester.pumpAndSettle();

    expect(find.byType(AdminSidebar), findsOneWidget);
    expect(find.text('LogeFacile'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(AdminSidebar),
        matching: find.text('Tableau de bord'),
      ),
      findsOneWidget,
    );
    expect(find.textContaining('ShopPro'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'staff navigation exposes only destinations granted by permissions',
    (tester) async {
      await pumpAdmin(
        tester,
        size: const Size(390, 844),
        currentRoute: AppRoutes.adminRealEstateReports,
        user: const User(
          id: 2,
          name: 'Agent des visites',
          email: 'visits@logefacile.test',
          roles: ['admin_staff'],
          permissions: ['admin.reports.view'],
        ),
      );

      expect(find.text('Analyses'), findsOneWidget);
      expect(find.text('Comptes'), findsNothing);
      expect(find.text('Alertes'), findsNothing);
      expect(find.text('Plus'), findsOneWidget);

      await tester.tap(find.byTooltip('Ouvrir la navigation'));
      await tester.pumpAndSettle();
      expect(find.text('Analyses immobilières'), findsOneWidget);
      expect(find.text('Comptes et profils'), findsNothing);
      expect(find.text('Droits du personnel'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('tablet uses a compact persistent navigation rail', (
    tester,
  ) async {
    await pumpAdmin(tester, size: const Size(800, 900));

    expect(find.byType(AdminBottomNavBar), findsNothing);
    expect(find.byType(AdminSidebar), findsOneWidget);
    expect(find.byTooltip('Tableau de bord'), findsOneWidget);
    expect(find.byIcon(Icons.menu_rounded), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'tablet keeps the only permitted non-primary destination usable',
    (tester) async {
      final destinations = <String>[];
      await pumpAdmin(
        tester,
        size: const Size(800, 900),
        currentRoute: AppRoutes.adminSupportInbox,
        user: const User(
          id: 5,
          name: 'Agent support',
          email: 'support@logefacile.test',
          roles: ['admin_staff'],
          permissions: ['admin.support.view'],
        ),
        onNavigate: destinations.add,
      );

      expect(find.byTooltip('Support et assistance'), findsOneWidget);
      expect(find.byTooltip('Notifications'), findsNothing);
      await tester.tap(find.byTooltip('Support et assistance'));
      expect(destinations, [AppRoutes.adminSupportInbox]);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('desktop uses the full persistent LogeFacile sidebar', (
    tester,
  ) async {
    await pumpAdmin(tester, size: const Size(1440, 1000));

    expect(find.byType(AdminBottomNavBar), findsNothing);
    expect(find.byType(AdminSidebar), findsOneWidget);
    expect(find.text('LogeFacile'), findsOneWidget);
    expect(find.text('Administration'), findsOneWidget);
    expect(find.textContaining('ShopPro'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}

class _AuthRepositoryFake implements AuthRepository {
  _AuthRepositoryFake(this.user);

  final User user;

  @override
  Future<User> login({
    required String email,
    required String password,
    bool rememberMe = false,
  }) async => user;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
