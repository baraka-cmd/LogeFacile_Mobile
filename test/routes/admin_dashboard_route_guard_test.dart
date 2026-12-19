import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:logefacile/features/auth/domain/entities/user.dart';
import 'package:logefacile/features/auth/domain/repositories/auth_repository.dart';
import 'package:logefacile/features/auth/presentation/providers/auth_provider.dart';
import 'package:logefacile/routes/app_routes.dart';
import 'package:logefacile/routes/role_route_guard.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('canonical dashboard permission grants the dashboard route', (tester) async {
    final auth = await _authenticatedProvider(
      const ['admin.dashboard.view'],
    );

    expect(auth.getRedirectRoute(), AppRoutes.adminDashboard);

    await _pumpGuardedRoute(tester, auth);
    expect(find.text('dashboard'), findsOneWidget);
    expect(find.text('home'), findsNothing);
  });

  testWidgets('visits permission routes staff to visit supervision, not the dashboard', (tester) async {
    final auth = await _authenticatedProvider(
      const ['admin.visits.view'],
    );

    expect(auth.getRedirectRoute(), AppRoutes.adminVisits);

    await _pumpGuardedRoute(tester, auth);
    expect(find.text('visits'), findsOneWidget);
    expect(find.text('dashboard'), findsNothing);
  });

  testWidgets('legacy reports permission remains a dashboard fallback', (tester) async {
    final auth = await _authenticatedProvider(
      const ['admin.reports.view'],
    );

    expect(auth.getRedirectRoute(), AppRoutes.adminDashboard);

    await _pumpGuardedRoute(tester, auth);
    expect(find.text('dashboard'), findsOneWidget);
  });

  test('legacy financial report permission does not grant real-estate analytics', () async {
    final auth = await _authenticatedProvider(
      const ['admin.reports.financial'],
    );

    expect(auth.getRedirectRoute(), AppRoutes.home);
  });
}

Future<AuthProvider> _authenticatedProvider(List<String> permissions) async {
  final auth = AuthProvider(
    authRepository: _FakeAuthRepository(
      User(
        id: 10,
        name: 'Agent administratif',
        email: 'agent@example.test',
        roles: const ['admin_staff'],
        permissions: permissions,
      ),
    ),
  );
  await auth.init();
  return auth;
}

Future<void> _pumpGuardedRoute(
  WidgetTester tester,
  AuthProvider auth,
) async {
  await tester.pumpWidget(
    ChangeNotifierProvider<AuthProvider>.value(
      value: auth,
      child: MaterialApp(
        initialRoute: AppRoutes.adminDashboard,
        routes: {
          AppRoutes.adminDashboard: (_) => RoleRouteGuard.adminGate(
                routeName: AppRoutes.adminDashboard,
                child: const Scaffold(body: Text('dashboard')),
              ),
          AppRoutes.home: (_) => const Scaffold(body: Text('home')),
          AppRoutes.adminMarketplaceReports: (_) => RoleRouteGuard.adminGate(
                routeName: AppRoutes.adminMarketplaceReports,
                child: const Scaffold(body: Text('reports')),
              ),
          AppRoutes.adminVisits: (_) => RoleRouteGuard.adminGate(
                routeName: AppRoutes.adminVisits,
                child: const Scaffold(body: Text('visits')),
              ),
        },
      ),
    ),
  );
  await tester.pumpAndSettle();
}

class _FakeAuthRepository implements AuthRepository {
  final User user;

  _FakeAuthRepository(this.user);

  @override
  Future<bool> isLoggedIn() async => true;

  @override
  Future<User?> getStoredUser() async => user;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
