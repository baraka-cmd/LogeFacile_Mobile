import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:logefacile/features/admin/domain/entities/admin_user.dart';
import 'package:logefacile/features/admin/domain/repositories/admin_user_repository.dart';
import 'package:logefacile/features/admin/presentation/pages/admin_users_screen.dart';
import 'package:logefacile/features/admin/presentation/providers/admin_user_provider.dart';
import 'package:logefacile/features/shared/auth/domain/entities/user.dart';
import 'package:logefacile/features/shared/auth/domain/repositories/auth_repository.dart';
import 'package:logefacile/features/shared/auth/presentation/providers/auth_provider.dart';
import 'package:logefacile/routes/app_routes.dart';
import 'package:logefacile/routes/route_generator.dart';

void main() {
  testWidgets('user directory remains readable on a compact mobile viewport', (
    tester,
  ) async {
    final provider = AdminUserProvider(
      repository: _AdminUserRepositoryFake([
        AdminUser(
          id: 1,
          name: 'Amina Diallo',
          email: 'amina@example.com',
          phone: '+221 77 000 00 00',
          createdAt: DateTime(2026, 1, 10),
          updatedAt: DateTime(2026, 1, 10),
          roles: const [AdminUserRole.client],
          isVerified: true,
          listingsCount: 3,
          visitsRequestedCount: 2,
        ),
      ]),
    );
    addTearDown(provider.dispose);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<AdminUserProvider>.value(value: provider),
          ChangeNotifierProvider<AuthProvider>(
            create: (_) => AuthProvider(authRepository: _AuthRepositoryFake()),
          ),
        ],
        child: MaterialApp(
          home: MediaQuery(
            data: const MediaQueryData(size: Size(320, 780)),
            child: const AdminUsersScreen(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Effectifs par rôle'), findsOneWidget);
    expect(find.text('Amina Diallo'), findsOneWidget);
    expect(find.text('Inscrit le 10 janvier 2026'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the accounts route opens the dedicated user directory', (
    tester,
  ) async {
    final auth = AuthProvider(
      authRepository: _AuthRepositoryFake(
        const User(
          id: 1,
          name: 'Administrateur',
          email: 'admin@example.test',
          roles: ['admin'],
        ),
      ),
    );
    await auth.init();
    final provider = AdminUserProvider(
      repository: _AdminUserRepositoryFake(const []),
    );
    addTearDown(provider.dispose);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<AuthProvider>.value(value: auth),
          ChangeNotifierProvider<AdminUserProvider>.value(value: provider),
        ],
        child: MaterialApp(
          initialRoute: AppRoutes.adminUsers,
          onGenerateRoute: RouteGenerator.generate,
          onGenerateInitialRoutes: (initialRoute) => [
            RouteGenerator.generate(RouteSettings(name: initialRoute))!,
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Gérez vos utilisateurs'), findsOneWidget);
    expect(find.text('Vue globale'), findsNothing);
    expect(find.text('Ajouter'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}

class _AdminUserRepositoryFake implements AdminUserRepository {
  _AdminUserRepositoryFake(this.users);

  final List<AdminUser> users;

  @override
  Future<AdminUserPage> getUsersPage({
    int page = 1,
    int perPage = 20,
    String? searchQuery,
    AdminUserRole? role,
    String? profileType,
    AdminUserStatus? status,
    bool needsAttention = false,
    String? sortBy,
    String? sortDirection,
  }) async => AdminUserPage(
    users: users,
    total: users.length,
    currentPage: page,
    perPage: perPage,
    lastPage: page,
    hasMore: false,
  );

  @override
  Future<List<AdminUser>> getUsers({
    int page = 1,
    int perPage = 20,
    String? searchQuery,
    AdminUserRole? role,
    String? profileType,
    AdminUserStatus? status,
    bool needsAttention = false,
    String? sortBy,
    String? sortDirection,
  }) async => users;

  @override
  Future<int> getTotalUsersCount() async => users.length;

  @override
  Future<Map<String, int>> getUsersCountByRole() async => {
    'client': users.length,
  };

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _AuthRepositoryFake implements AuthRepository {
  _AuthRepositoryFake([this.user]);

  final User? user;

  @override
  Future<bool> isLoggedIn() async => user != null;

  @override
  Future<User?> getStoredUser() async => user;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
