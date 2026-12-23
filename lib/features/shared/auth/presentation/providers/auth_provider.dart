// ============================================
// PROVIDER D'AUTHENTIFICATION - VERSION SENIOR
// ============================================
// Gère l'état de l'authentification avec :
// - Redirection intelligente par rôle
// - Vérification du statut du compte
// - Journalisation (debugPrint)
// - Méthodes de contrôle d'accès
// - Timeout sur l'initialisation
// ============================================

// ============================================
// IMPORTS
// ============================================
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:local_auth/local_auth.dart';
import 'dart:io';
import '../../../../../routes/app_routes.dart';
import '../../../../../core/network/biometric_credential_store.dart';
import '../../domain/entities/user.dart';
import '../../domain/repositories/auth_repository.dart';
import '../../data/repositories/auth_repository_impl.dart';

// ============================================
// ENUM D'ÉTAT
// ============================================

enum AuthStatus { initial, loading, authenticated, unauthenticated, error }

// ============================================
// PROVIDER PRINCIPAL
// ============================================

class AuthProvider extends ChangeNotifier {
  late final AuthRepository _authRepository;
  late final GoogleAuthRepository _googleAuthRepository;
  late final BiometricSessionRepository _biometricSessionRepository;
  final BiometricCredentialStore _biometricCredentialStore;

  AuthProvider({
    AuthRepository? authRepository,
    GoogleAuthRepository? googleAuthRepository,
    BiometricSessionRepository? biometricSessionRepository,
    BiometricCredentialStore? biometricCredentialStore,
  }) : _biometricCredentialStore =
           biometricCredentialStore ?? BiometricCredentialStore() {
    final repository = authRepository ?? AuthRepositoryImpl();
    _authRepository = repository;
    final GoogleAuthRepository defaultGoogleRepository =
        repository is GoogleAuthRepository
        ? repository as GoogleAuthRepository
        : AuthRepositoryImpl();
    final BiometricSessionRepository defaultBiometricRepository =
        repository is BiometricSessionRepository
        ? repository as BiometricSessionRepository
        : AuthRepositoryImpl();
    _googleAuthRepository = googleAuthRepository ?? defaultGoogleRepository;
    _biometricSessionRepository =
        biometricSessionRepository ?? defaultBiometricRepository;
  }

  // ============================================
  // ÉTAT
  // ============================================

  AuthStatus _status = AuthStatus.initial;
  User? _user;
  String? _errorMessage;
  bool _isLoading = false;
  final LocalAuthentication _localAuth = LocalAuthentication();
  final FlutterSecureStorage _secureStorage = const FlutterSecureStorage();

  Future<bool> get canUseBiometrics async {
    try {
      return _biometricCredentialStore.supportsPlatform &&
          await _localAuth.isDeviceSupported() &&
          await _localAuth.canCheckBiometrics;
    } catch (_) {
      return false;
    }
  }

  Future<bool> get isBiometricLoginEnabled =>
      _biometricCredentialStore.isEnabled;

  Future<bool> enableBiometricLogin() async {
    if (!isAuthenticated ||
        !await canUseBiometrics ||
        await _authRepository.getToken() == null) {
      return false;
    }
    final refreshToken = await _authRepositoryRefreshToken();
    if (refreshToken == null || refreshToken.isEmpty) return false;
    try {
      // This write is itself protected by Android Keystore / iOS Keychain access
      // control; local_auth alone would only lock the UI, not the stored secret.
      await _biometricCredentialStore.protectRefreshToken(refreshToken);
      return true;
    } catch (error) {
      debugPrint(
        'Impossible de protéger le jeton biométrique: ${error.runtimeType}',
      );
      return false;
    }
  }

  Future<String?> loginWithBiometrics() async {
    try {
      if (!await isBiometricLoginEnabled) {
        return 'La connexion biométrique n’est pas activée.';
      }
      final refreshToken = await _biometricCredentialStore.readRefreshToken();
      if (refreshToken == null || refreshToken.isEmpty) {
        await _biometricCredentialStore.clear();
        return 'La protection biométrique a été réinitialisée. Connectez-vous avec votre mot de passe.';
      }

      // Reading the refresh token triggers the native protected-store prompt.
      // Laravel rotates it and the repository saves the replacement in the same
      // protected store before reloading the real user, status and roles.
      final user = await _biometricSessionRepository.restoreBiometricSession(
        refreshToken,
      );
      _user = user;
      _status = AuthStatus.authenticated;
      _errorMessage = null;
      notifyListeners();
      return null;
    } catch (error) {
      debugPrint('Échec de la connexion biométrique: ${error.runtimeType}');
      return 'Connexion biométrique indisponible ou session expirée. Utilisez votre mot de passe.';
    }
  }

  Future<bool> disableBiometricLogin() async {
    if (!await isBiometricLoginEnabled) return true;
    try {
      final refreshToken = await _biometricCredentialStore.readRefreshToken();
      await _biometricCredentialStore.disable(
        restoreTokenToOrdinaryStorage: refreshToken,
      );
      return true;
    } catch (error) {
      debugPrint('Échec de la désactivation biométrique: ${error.runtimeType}');
      try {
        await _biometricCredentialStore.clear();
      } catch (_) {}
      return false;
    }
  }

  Future<bool> loginWithGoogle({String? accountType}) async {
    _setLoading(true);
    _errorMessage = null;
    try {
      final user = await _googleAuthRepository.loginWithGoogle(
        register: accountType != null,
        accountType: accountType,
      );
      if (user == null) {
        _setLoading(false);
        return false; // Google account picker was cancelled.
      }
      _user = user;
      _status = AuthStatus.authenticated;
      _setLoading(false);
      notifyListeners();
      return true;
    } catch (error) {
      _setError(error.toString().replaceFirst('Exception: ', ''));
      _status = AuthStatus.unauthenticated;
      _setLoading(false);
      notifyListeners();
      return false;
    }
  }

  Future<bool> linkGoogleAccount() async {
    if (!isAuthenticated) return false;
    try {
      final linked = await _googleAuthRepository.linkGoogleAccount();
      if (!linked) return false;
      _errorMessage = null;
      notifyListeners();
      return true;
    } catch (error) {
      _setError(error.toString().replaceFirst('Exception: ', ''));
      notifyListeners();
      return false;
    }
  }

  Future<String?> _authRepositoryRefreshToken() async {
    // AuthApi and this provider use the same platform secure-storage namespace.
    return _secureStorage.read(key: 'refresh_token');
  }

  // ============================================
  // GETTERS DE BASE
  // ============================================

  AuthStatus get status => _status;
  User? get user => _user;
  String? get errorMessage => _errorMessage;
  bool get isLoading => _isLoading;
  bool get isAuthenticated => _status == AuthStatus.authenticated;
  bool get isAdmin => _user?.isAdmin ?? false;
  bool get isSeller => _user?.isSeller ?? false;
  bool get isClient => _user?.isClient ?? false;
  bool get isOwner => _user?.isOwner ?? false;
  bool get isTenant => _user?.isTenant ?? false;
  bool get isRealEstateTenant => _user?.isRealEstateTenant ?? false;
  bool get isDeliveryDriver => _user?.isDeliveryDriver ?? false;

  // ============================================
  // GETTERS DE STATUT (simplifié)
  // ============================================

  /// Vrai si le compte est actif.
  bool get isActiveUser => _user?.canAccess ?? false;

  /// Vrai si le compte est banni.
  bool get isBanned => _user?.isBanned ?? false;

  /// Vrai si le compte est suspendu.
  bool get isSuspended => _user?.isSuspended ?? false;

  /// Peut accéder aux routes admin ?
  bool canAccessAdmin() => isAdmin || (_user?.isAdminStaff ?? false);

  /// Peut accéder aux espaces de gestion propriétaire ?
  bool canAccessOwner() => isOwner || isAdmin;

  /// Peut accéder aux routes client ?
  bool canAccessClient() => isAuthenticated;

  // ============================================
  // NOM DU RÔLE
  // ============================================

  /// Nom lisible du rôle principal pour l'affichage.
  String get roleName {
    if (_user?.isAdmin ?? false) return 'Administrateur';
    if (_user?.isAdminStaff ?? false) return 'Personnel administratif';
    if (isOwner) return 'Propriétaire';
    if (isClient) return 'Client';
    if (isTenant) return 'Locataire';
    if (isSeller) return 'Vendeur';
    if (isDeliveryDriver) return 'Livreur';
    return 'Invité';
  }

  // ============================================
  // REDIRECTION PAR RÔLE
  // ============================================

  /// Retourne la route de redirection selon le rôle et le statut.
  ///
  /// Priorité : Non authentifié/Banni/Suspendu → Login,
  /// Admin → dashboard admin, Propriétaire → dashboard propriétaire,
  /// Locataire → accueil, Livreur → dashboard livreur.
  String getRedirectRoute() {
    // 1. Vérifier l'authentification
    if (!isAuthenticated) {
      debugPrint('🔴 AuthProvider: Non authentifié → Login');
      return AppRoutes.login;
    }

    // 2. Vérifier le statut du compte
    if (isBanned) {
      debugPrint('🔴 AuthProvider: Compte banni → Login');
      return AppRoutes.login;
    }

    if (isSuspended) {
      debugPrint('🔴 AuthProvider: Compte suspendu → Login');
      return AppRoutes.login;
    }

    if (!isActiveUser) {
      debugPrint('🔴 AuthProvider: Compte inactif → Login');
      return AppRoutes.login;
    }

    // 3. Redirection selon le rôle
    if (_user?.isAdminStaff == true) {
      if (_user!.permissions.contains('admin.users.view')) {
        return AppRoutes.adminUsers;
      }
      if (_user!.permissions.contains('admin.reports.view') ||
          _user!.permissions.contains('admin.reports.financial')) {
        return AppRoutes.adminDashboard;
      }
      return AppRoutes.home;
    }

    if (isAdmin) {
      debugPrint('🟣 AuthProvider: Admin → /admin/dashboard');
      return AppRoutes.adminDashboard;
    }

    if (isOwner) {
      debugPrint('🟠 AuthProvider: Propriétaire → tableau de bord');
      return AppRoutes.ownerDashboard;
    }

    if (isSeller || isDeliveryDriver) {
      debugPrint(
        '🔒 AuthProvider: rôle commercial hérité → accueil de migration',
      );
      return AppRoutes.home;
    }

    if (isTenant) {
      debugPrint('🟢 AuthProvider: Locataire → accueil');
      return AppRoutes.home;
    }

    // 4. Rôle inconnu
    debugPrint('🔴 AuthProvider: Rôle inconnu → Login');
    return AppRoutes.login;
  }

  // ============================================
  // INITIALISATION
  // ============================================

  /// Initialise le provider en vérifiant la session locale.
  ///
  /// Vérifie si un utilisateur est stocké et restaure la session.
  /// Timeout de 5 secondes pour éviter le blocage.
  Future<void> init() async {
    _setLoading(true);
    debugPrint('🔄 AuthProvider: Initialisation...');

    try {
      if (await isBiometricLoginEnabled) {
        // Do not restore a cached profile or use an unprotected access token to
        // bypass the biometric gate. The protected refresh token is used only
        // after the user explicitly taps the biometric action.
        _status = AuthStatus.unauthenticated;
        _setLoading(false);
        notifyListeners();
        return;
      }

      final isLoggedIn = await _authRepository.isLoggedIn().timeout(
        const Duration(seconds: 5),
      );

      if (isLoggedIn) {
        final storedUser = await _authRepository.getStoredUser().timeout(
          const Duration(seconds: 5),
        );

        if (storedUser != null) {
          _user = storedUser;
          _status = AuthStatus.authenticated;
          debugPrint('✅ AuthProvider: Session restaurée - ${storedUser.name}');
        } else {
          _status = AuthStatus.unauthenticated;
          debugPrint('⚠️ AuthProvider: Aucun utilisateur stocké');
        }
      } else {
        _status = AuthStatus.unauthenticated;
        debugPrint('⚠️ AuthProvider: Pas de session active');
      }
    } catch (e) {
      _status = AuthStatus.unauthenticated;
      debugPrint('❌ AuthProvider: Erreur init: $e');
    } finally {
      _setLoading(false);
      notifyListeners();
    }
  }

  // ============================================
  // INSCRIPTION
  // ============================================

  Future<bool> register({
    required String name,
    required String email,
    required String password,
    required String passwordConfirmation,
    required String accountType,
    String? phone,
  }) async {
    _setLoading(true);
    _clearError();
    debugPrint('🔄 AuthProvider: Inscription...');

    try {
      final user = await _authRepository.register(
        name: name,
        email: email,
        password: password,
        passwordConfirmation: passwordConfirmation,
        accountType: accountType,
        phone: phone,
      );

      _user = user;
      _status = AuthStatus.authenticated;
      _setLoading(false);
      notifyListeners();
      debugPrint('✅ AuthProvider: Inscription réussie - ${user.name}');
      return true;
    } catch (e) {
      _setError(e.toString());
      _status = AuthStatus.error;
      _setLoading(false);
      notifyListeners();
      debugPrint('❌ AuthProvider: Erreur inscription: $e');
      return false;
    }
  }

  // ============================================
  // CONNEXION
  // ============================================

  Future<bool> login({
    required String email,
    required String password,
    bool rememberMe = false,
  }) async {
    _setLoading(true);
    _clearError();
    debugPrint('🔄 AuthProvider: Connexion...');

    try {
      final user = await _authRepository.login(
        email: email,
        password: password,
        rememberMe: rememberMe,
      );

      _user = user;
      _status = AuthStatus.authenticated;
      _setLoading(false);
      notifyListeners();
      debugPrint('✅ AuthProvider: Connexion réussie - $roleName');
      return true;
    } catch (e) {
      _setError(e.toString());
      _status = AuthStatus.error;
      _setLoading(false);
      notifyListeners();
      debugPrint('❌ AuthProvider: Erreur connexion: $e');
      return false;
    }
  }

  // ============================================
  // DÉCONNEXION
  // ============================================

  Future<void> logout() async {
    _setLoading(true);
    debugPrint('🔄 AuthProvider: Déconnexion...');

    try {
      await _authRepository.logout();
      debugPrint('✅ AuthProvider: Déconnexion réussie');
    } catch (e) {
      debugPrint('⚠️ AuthProvider: Erreur logout: $e');
    } finally {
      try {
        await _biometricCredentialStore.clear();
      } catch (_) {}
      _user = null;
      _status = AuthStatus.unauthenticated;
      _setLoading(false);
      notifyListeners();
    }
  }

  /// Réinitialise localement la session après un échec définitif
  /// du renouvellement du token (401 après tentative de refresh).
  void handleSessionExpired() {
    if (_status == AuthStatus.unauthenticated && _user == null) return;

    _user = null;
    _status = AuthStatus.unauthenticated;
    _isLoading = false;
    _errorMessage = null;
    notifyListeners();
  }

  // ============================================
  // MISE À JOUR DU PROFIL
  // ============================================

  Future<void> refreshProfile() async {
    if (_user == null) return;

    try {
      final refreshedUser = await _authRepository.getProfile();
      _user = refreshedUser;
      notifyListeners();
    } catch (_) {
      // Keep the cached profile available when the network is temporarily down.
      debugPrint('Impossible d’actualiser le profil utilisateur.');
    }
  }

  Future<bool> updateProfile(Map<String, dynamic> data) async {
    _setLoading(true);
    _clearError();

    try {
      final user = await _authRepository.updateProfile(data);
      _user = user;
      _setLoading(false);
      notifyListeners();
      debugPrint('✅ AuthProvider: Profil mis à jour');
      return true;
    } catch (e) {
      _setError(e.toString());
      _setLoading(false);
      notifyListeners();
      debugPrint('❌ AuthProvider: Erreur updateProfile: $e');
      return false;
    }
  }

  Future<bool> resendEmailVerification() async {
    _setLoading(true);
    _clearError();

    try {
      await _authRepository.resendEmailVerification();
      _setLoading(false);
      notifyListeners();
      return true;
    } catch (e) {
      _setError(e.toString());
      _setLoading(false);
      notifyListeners();
      return false;
    }
  }

  Future<bool> uploadAvatar(File image) async {
    _setLoading(true);
    _clearError();

    try {
      final user = await _authRepository.uploadAvatar(image);
      _user = user;
      _setLoading(false);
      notifyListeners();
      return true;
    } catch (e) {
      _setError(e.toString());
      _setLoading(false);
      notifyListeners();
      return false;
    }
  }

  // ============================================
  // CHANGEMENT DE MOT DE PASSE
  // ============================================

  Future<bool> changePassword({
    required String currentPassword,
    required String newPassword,
    required String newPasswordConfirmation,
  }) async {
    _setLoading(true);
    _clearError();

    try {
      await _authRepository.changePassword(
        currentPassword: currentPassword,
        newPassword: newPassword,
        newPasswordConfirmation: newPasswordConfirmation,
      );
      _user = null;
      _status = AuthStatus.unauthenticated;
      _setLoading(false);
      notifyListeners();
      debugPrint('✅ AuthProvider: Mot de passe changé');
      return true;
    } catch (e) {
      _setError(e.toString());
      _setLoading(false);
      notifyListeners();
      debugPrint('❌ AuthProvider: Erreur changePassword: $e');
      return false;
    }
  }

  // ============================================
  // MOT DE PASSE OUBLIÉ
  // ============================================

  Future<bool> forgotPassword(String email) async {
    _setLoading(true);
    _clearError();

    try {
      await _authRepository.forgotPassword(email);
      _setLoading(false);
      notifyListeners();
      debugPrint('✅ AuthProvider: Email envoyé');
      return true;
    } catch (e) {
      _setError(e.toString());
      _setLoading(false);
      notifyListeners();
      debugPrint('❌ AuthProvider: Erreur forgotPassword: $e');
      return false;
    }
  }

  // ============================================
  // MÉTHODES UTILITAIRES
  // ============================================

  void clearError() {
    _clearError();
    notifyListeners();
  }

  // ============================================
  // MÉTHODES PRIVÉES
  // ============================================

  void _setLoading(bool value) {
    _isLoading = value;
  }

  void _clearError() {
    _errorMessage = null;
  }

  void _setError(String message) {
    _errorMessage = message.replaceFirst('Exception: ', '');
  }

  // ============================================
  // TOSTRING
  // ============================================

  @override
  String toString() {
    return 'AuthProvider(status: $_status, user: ${_user?.name ?? 'null'}, '
        'role: $roleName, active: $isActiveUser)';
  }
}
