import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logefacile/features/auth/domain/entities/user.dart';
import 'package:logefacile/features/auth/domain/entities/user_role.dart';
import 'package:logefacile/features/auth/presentation/providers/auth_provider.dart';
import 'package:logefacile/routes/app_routes.dart';
import 'package:logefacile/routes/role_route_guard.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets('administrative direct route allows only the granted capability', (tester) async {
    final staff = _FakeAuthProvider(
      const User(
        id: 3,
        name: 'Audit staff',
        email: 'audit@example.test',
        roles: ['admin_staff', 'custom_auditor'],
        permissions: ['admin.audit.view'],
      ),
    );

    await tester.pumpWidget(
      ChangeNotifierProvider<AuthProvider>.value(
        value: staff,
        child: MaterialApp(
          home: RoleRouteGuard.adminGate(
            routeName: AppRoutes.adminAudit,
            child: const Text('audit-authorized'),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('audit-authorized'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('administrative direct route denies a different permission', (tester) async {
    final staff = _FakeAuthProvider(
      const User(
        id: 4,
        name: 'Listing staff',
        email: 'listings@example.test',
        roles: ['admin_staff', 'custom_moderator'],
        permissions: ['admin.listings.view'],
      ),
    );

    await tester.pumpWidget(
      ChangeNotifierProvider<AuthProvider>.value(
        value: staff,
        child: MaterialApp(
          home: RoleRouteGuard.adminGate(
            routeName: AppRoutes.adminAudit,
            child: const Text('audit-forbidden'),
          ),
          routes: {
            AppRoutes.adminListings: (_) => const Scaffold(
              body: Text('listings-authorized-landing'),
            ),
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('audit-forbidden'), findsNothing);
    expect(find.text('listings-authorized-landing'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('tenant cannot use an administrative permission to enter admin', (tester) async {
    final tenant = _FakeAuthProvider(
      const User(
        id: 13,
        name: 'Tenant with stale permission',
        email: 'tenant-permission@example.test',
        roles: ['tenant'],
        permissions: ['admin.reports.view'],
      ),
    );

    await tester.pumpWidget(
      ChangeNotifierProvider<AuthProvider>.value(
        value: tenant,
        child: MaterialApp(
          home: RoleRouteGuard.adminGate(
            routeName: AppRoutes.adminMarketplaceReports,
            child: const Text('admin-report-secret'),
          ),
          routes: {
            AppRoutes.home: (_) => const Scaffold(body: Text('public-home')),
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('admin-report-secret'), findsNothing);
    expect(find.text('public-home'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('admin staff cannot open super-admin access management', (tester) async {
    final staff = _FakeAuthProvider(
      const User(
        id: 14,
        name: 'Access staff',
        email: 'access@example.test',
        roles: ['admin_staff'],
        permissions: ['admin.access.manage'],
      ),
    );

    await tester.pumpWidget(
      ChangeNotifierProvider<AuthProvider>.value(
        value: staff,
        child: MaterialApp(
          home: RoleRouteGuard.adminGate(
            routeName: AppRoutes.adminAccess,
            child: const Text('super-admin-access-secret'),
          ),
          routes: {
            AppRoutes.home: (_) => const Scaffold(body: Text('public-home')),
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('super-admin-access-secret'), findsNothing);
    expect(find.text('public-home'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('internal messaging is disabled for owners and tenants', (tester) async {
    final tenant = _FakeAuthProvider(
      const User(
        id: 11,
        name: 'Tenant',
        email: 'tenant@example.test',
        roles: ['tenant'],
      ),
    );
    final owner = _FakeAuthProvider(
      const User(
        id: 12,
        name: 'Owner',
        email: 'owner@example.test',
        roles: ['owner'],
      ),
    );

    Future<bool> canMessage(_FakeAuthProvider auth) async {
      late BuildContext context;
      await tester.pumpWidget(
        ChangeNotifierProvider<AuthProvider>.value(
          value: auth,
          child: Builder(
            builder: (value) {
              context = value;
              return const MaterialApp(home: SizedBox.shrink());
            },
          ),
        ),
      );
      return RoleRouteGuard.canAccessMessaging(context);
    }

    expect(await canMessage(tenant), isFalse);
    expect(await canMessage(owner), isFalse);
  });

  testWidgets('owner role cannot fall through to the legacy seller workspace', (tester) async {
    final ownerWithLegacySellerRole = _FakeAuthProvider(
      const User(
        id: 1,
        name: 'Owner',
        email: 'owner@example.test',
        roles: ['owner', 'seller'],
      ),
    );
    expect(ownerWithLegacySellerRole.user?.isOwner, isTrue);
    expect(ownerWithLegacySellerRole.user?.isSeller, isFalse);
    late BuildContext context;

    await tester.pumpWidget(
      ChangeNotifierProvider<AuthProvider>.value(
        value: ownerWithLegacySellerRole,
        child: Builder(
          builder: (value) {
            context = value;
            return const MaterialApp(home: SizedBox.shrink());
          },
        ),
      ),
    );

    expect(
      await RoleRouteGuard.checkAccess(
        context: context,
        requiredRole: UserRole.seller,
      ),
      isFalse,
    );
    expect(
      await RoleRouteGuard.checkAccess(
        context: context,
        requiredRole: UserRole.owner,
      ),
      isTrue,
    );
  });

  testWidgets('seller-only account cannot enter the owner workspace', (tester) async {
    final seller = _FakeAuthProvider(
      const User(
        id: 2,
        name: 'Seller',
        email: 'seller@example.test',
        roles: ['seller'],
      ),
    );
    expect(seller.user?.isOwner, isFalse);
    expect(seller.user?.isSeller, isTrue);
    late BuildContext context;

    await tester.pumpWidget(
      ChangeNotifierProvider<AuthProvider>.value(
        value: seller,
        child: Builder(
          builder: (value) {
            context = value;
            return const MaterialApp(home: SizedBox.shrink());
          },
        ),
      ),
    );

    expect(
      await RoleRouteGuard.checkAccess(
        context: context,
        requiredRole: UserRole.owner,
      ),
      isFalse,
    );
  });
}

class _FakeAuthProvider extends AuthProvider {
  final User _user;

  _FakeAuthProvider(this._user);

  @override
  bool get isAuthenticated => true;

  @override
  User get user => _user;
}
