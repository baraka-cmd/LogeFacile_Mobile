import 'package:flutter_test/flutter_test.dart';
import 'package:logefacile/core/network/biometric_credential_store.dart';
import 'package:logefacile/features/shared/auth/domain/entities/user.dart';
import 'package:logefacile/features/shared/auth/domain/repositories/auth_repository.dart';
import 'package:logefacile/features/shared/auth/presentation/providers/auth_provider.dart';
import 'package:logefacile/routes/app_routes.dart';

void main() {
  group('AuthProvider unified alternate sign-in', () {
    test(
      'Google registration uses the selected ordinary LogeFacile role',
      () async {
        final googleRepository = _GoogleAuthRepositoryStub(
          user: User(
            id: 2,
            name: 'Google owner',
            email: 'owner@example.com',
            roles: const ['owner'],
          ),
        );
        final provider = AuthProvider(
          authRepository: _AuthRepositoryStub(
            User(
              id: 1,
              name: 'Classic',
              email: 'classic@example.com',
              roles: const ['tenant'],
            ),
          ),
          googleAuthRepository: googleRepository,
        );
        addTearDown(provider.dispose);

        expect(await provider.loginWithGoogle(accountType: 'owner'), isTrue);
        expect(googleRepository.register, isTrue);
        expect(googleRepository.accountType, 'owner');
        expect(provider.isAuthenticated, isTrue);
        expect(provider.user?.id, 2);
        expect(provider.getRedirectRoute(), AppRoutes.ownerDashboard);
      },
    );

    test(
      'cancelling Google does not create an authenticated session or error',
      () async {
        final provider = AuthProvider(
          authRepository: _AuthRepositoryStub(
            User(
              id: 1,
              name: 'Classic',
              email: 'classic@example.com',
              roles: const ['tenant'],
            ),
          ),
          googleAuthRepository: _GoogleAuthRepositoryStub(cancelled: true),
        );
        addTearDown(provider.dispose);

        expect(await provider.loginWithGoogle(), isFalse);
        expect(provider.isAuthenticated, isFalse);
        expect(provider.errorMessage, isNull);
      },
    );

    test(
      'a stored biometric session is not restored before native unlock',
      () async {
        final repository = _AuthRepositoryStub(
          User(
            id: 1,
            name: 'Tenant',
            email: 'tenant@example.com',
            roles: const ['tenant'],
          ),
        );
        final provider = AuthProvider(
          authRepository: repository,
          biometricCredentialStore: _EnabledBiometricCredentialStore(),
        );
        addTearDown(provider.dispose);

        await provider.init();

        expect(repository.isLoggedInCalled, isFalse);
        expect(provider.isAuthenticated, isFalse);
        expect(provider.status, AuthStatus.unauthenticated);
      },
    );
  });

  group('AuthProvider profile refresh', () {
    test('reloads the authenticated account from the repository', () async {
      final provider = await _providerFor(['owner']);

      await provider.refreshProfile();

      expect(provider.user?.id, 1);
      expect(provider.user?.roles, ['owner']);
    });
  });

  group('AuthProvider post-login route', () {
    test(
      'clears the local session after refresh credentials are rejected',
      () async {
        final provider = await _providerFor(['tenant']);

        expect(provider.isAuthenticated, isTrue);
        expect(provider.user, isNotNull);

        provider.handleSessionExpired();

        expect(provider.isAuthenticated, isFalse);
        expect(provider.user, isNull);
        expect(provider.status, AuthStatus.unauthenticated);
      },
    );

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
  await provider.login(email: 'test@example.com', password: 'password');
  return provider;
}

class _AuthRepositoryStub implements AuthRepository {
  _AuthRepositoryStub(this.user);

  final User user;
  bool isLoggedInCalled = false;

  @override
  Future<User> getProfile() async => user;

  @override
  Future<User> login({
    required String email,
    required String password,
    bool rememberMe = false,
  }) async => user;

  @override
  Future<bool> isLoggedIn() async {
    isLoggedInCalled = true;
    return true;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _GoogleAuthRepositoryStub implements GoogleAuthRepository {
  _GoogleAuthRepositoryStub({this.user, this.cancelled = false});

  final User? user;
  final bool cancelled;
  bool? register;
  String? accountType;

  @override
  Future<User?> loginWithGoogle({
    required bool register,
    String? accountType,
  }) async {
    this.register = register;
    this.accountType = accountType;
    return cancelled ? null : user;
  }

  @override
  Future<bool> linkGoogleAccount() async => true;
}

class _EnabledBiometricCredentialStore extends BiometricCredentialStore {
  @override
  Future<bool> get isEnabled async => true;
}
