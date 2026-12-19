import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logefacile/features/auth/domain/entities/user.dart';
import 'package:logefacile/features/auth/domain/repositories/auth_repository.dart';
import 'package:logefacile/features/auth/presentation/providers/auth_provider.dart';
import 'package:logefacile/routes/app_routes.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  group('AuthProvider profile refresh', () {
    test('refreshes role permissions when the app resumes', () async {
      final repository = _AuthRepositoryStub(
        User(id: 1, name: 'Test', email: 'test@example.com', roles: ['admin_staff']),
      );
      final provider = AuthProvider(authRepository: repository);
      addTearDown(provider.dispose);
      await provider.login(email: 'test@example.com', password: 'password');

      repository.profileUser = User(
        id: 1,
        name: 'Test',
        email: 'test@example.com',
        roles: ['admin_staff'],
        permissions: ['admin.dashboard.view'],
      );

      provider.didChangeAppLifecycleState(AppLifecycleState.resumed);
      await Future<void>.delayed(Duration.zero);

      expect(repository.profileRequests, 1);
      expect(provider.user?.permissions, ['admin.dashboard.view']);
    });

    test('reloads the authenticated account from the repository', () async {
      final provider = await _providerFor(['owner']);

      await provider.refreshProfile();

      expect(provider.user?.id, 1);
      expect(provider.user?.roles, ['owner']);
    });
  });

  group('AuthProvider post-login route', () {
    test('clears the local session after refresh credentials are rejected', () async {
      final provider = await _providerFor(['tenant']);

      expect(provider.isAuthenticated, isTrue);
      expect(provider.user, isNotNull);

      provider.handleSessionExpired();

      expect(provider.isAuthenticated, isFalse);
      expect(provider.user, isNull);
      expect(provider.status, AuthStatus.unauthenticated);
    });

    test(
      'sends LogeFacile customers to home and preserves owner/admin destinations',
      () async {
        final tenant = await _providerFor(['tenant']);
        final client = await _providerFor(['client']);
        final owner = await _providerFor(['owner']);
        final admin = await _providerFor(['admin']);

        expect(tenant.getRedirectRoute(), AppRoutes.home);
        expect(client.getRedirectRoute(), AppRoutes.home);
        expect(tenant.isTenant, isTrue);
        expect(client.isTenant, isTrue);
        expect(tenant.isRealEstateTenant, isTrue);
        expect(client.isRealEstateTenant, isFalse);
        expect(owner.getRedirectRoute(), AppRoutes.ownerDashboard);
        expect(admin.getRedirectRoute(), AppRoutes.adminDashboard);
      },
    );
  });
}

Future<AuthProvider> _providerFor(List<String> roles) async {
  final provider = AuthProvider(
    authRepository: _AuthRepositoryStub(
      User(id: 1, name: 'Test', email: 'test@example.com', roles: roles),
    ),
  );
  addTearDown(provider.dispose);
  await provider.login(email: 'test@example.com', password: 'password');
  return provider;
}

class _AuthRepositoryStub implements AuthRepository {
  _AuthRepositoryStub(this.profileUser);

  User profileUser;
  int profileRequests = 0;

  @override
  Future<User> getProfile() async {
    profileRequests++;
    return profileUser;
  }

  @override
  Future<User> login({
    required String email,
    required String password,
    bool rememberMe = false,
  }) async => profileUser;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
