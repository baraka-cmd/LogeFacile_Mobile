import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:logefacile/features/admin/domain/entities/admin_user.dart';
import 'package:logefacile/features/admin/domain/repositories/admin_user_repository.dart';
import 'package:logefacile/features/admin/presentation/pages/admin_users_screen.dart';
import 'package:logefacile/routes/app_routes.dart';
import 'package:logefacile/features/admin/presentation/providers/admin_user_provider.dart';
import 'package:logefacile/features/auth/domain/repositories/auth_repository.dart';
import 'package:logefacile/features/auth/presentation/providers/auth_provider.dart';

void main() {
  testWidgets('admin user directory performs a real logout action', (
    tester,
  ) async {
    final authRepository = _AuthRepositoryFake();
    final provider = AdminUserProvider(
      repository: _AdminUserRepositoryFake(const []),
    );
    addTearDown(provider.dispose);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<AdminUserProvider>.value(value: provider),
          ChangeNotifierProvider<AuthProvider>(
            create: (_) => AuthProvider(authRepository: authRepository),
          ),
        ],
        child: MaterialApp(
          routes: {
            AppRoutes.login: (_) => const Scaffold(
              body: Center(child: Text('Écran de connexion')),
            ),
          },
          home: const AdminUsersScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.menu_rounded));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Déconnexion'));
    await tester.pumpAndSettle();

    expect(authRepository.logoutCalled, isTrue);
    expect(find.text('Écran de connexion'), findsOneWidget);
  });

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
          totalOrders: 3,
          totalSpent: 25000,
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
}

class _AdminUserRepositoryFake implements AdminUserRepository {
  _AdminUserRepositoryFake(this.users);

  final List<AdminUser> users;

  @override
  Future<List<AdminUser>> getUsers({
    int page = 1,
    int perPage = 20,
    String? searchQuery,
    AdminUserRole? role,
    AdminUserStatus? status,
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
  bool logoutCalled = false;

  @override
  Future<void> logout() async {
    logoutCalled = true;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
