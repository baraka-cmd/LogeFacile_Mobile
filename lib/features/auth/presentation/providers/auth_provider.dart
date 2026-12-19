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
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'dart:io';
import '../../../../routes/app_routes.dart';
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

class AuthProvider extends ChangeNotifier with WidgetsBindingObserver {
  final AuthRepository _authRepository;

  AuthProvider({AuthRepository? authRepository})
    : _authRepository = authRepository ?? AuthRepositoryImpl() {
    WidgetsBinding.instance.addObserver(this);
  }

  // ============================================
  // ÉTAT
  // ============================================

  AuthStatus _status = AuthStatus.initial;
  User? _user;
  String? _errorMessage;
  bool _isLoading = false;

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
  bool get isTenant => (_user?.isTenant ?? false) || (_user?.isClient ?? false);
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
    if (isTenant || isClient) return 'Locataire';
    if (isSeller) return 'Ancien rôle non pris en charge';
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
      final permissions = _user!.permissions;
      if (permissions.contains('admin.notifications.view') ||
          permissions.contains('admin.notifications.manage')) {
        return AppRoutes.adminNotifications;
      }
      if (permissions.contains('admin.notifications.campaigns.view') ||
          permissions.contains('admin.notifications.campaigns.manage')) {
        return AppRoutes.adminNotificationCampaigns;
      }
      if (permissions.contains('admin.reports.view')) {
        return AppRoutes.adminMarketplaceReports;
      }
      if (permissions.contains('admin.dashboard.view')) {
        return AppRoutes.adminDashboard;
      }
      if (permissions.contains('admin.users.view')) {
        return AppRoutes.adminUsers;
      }
      if (permissions.contains('admin.listings.view')) {
        return AppRoutes.adminListings;
      }
      if (permissions.contains('admin.owners.verification.view')) {
        return AppRoutes.adminOwnerVerifications;
      }
      if (permissions.contains('admin.listings.reports.view') ||
          permissions.contains('admin.listings.manage')) {
        return AppRoutes.adminListingReports;
      }
      if (permissions.contains('admin.visit_disputes.view')) {
        return AppRoutes.adminVisitDisputes;
      }
      if (permissions.contains('admin.visits.view')) {
        return AppRoutes.adminVisits;
      }
      if (permissions.contains('admin.listing_reviews.view')) {
        return AppRoutes.adminListingReviews;
      }
      if (permissions.contains('admin.support.view')) {
        return AppRoutes.adminSupportInbox;
      }
      if (permissions.contains('admin.banners.view') ||
          permissions.contains('admin.banners.manage')) {
        return AppRoutes.adminBanners;
      }
      if (permissions.contains('admin.content.view') ||
          permissions.contains('admin.faq.manage')) {
        return AppRoutes.adminFaq;
      }
      if (permissions.contains('admin.legal.manage') ||
          permissions.contains('admin.legal.approve') ||
          permissions.contains('admin.legal.publish')) {
        return AppRoutes.adminLegal;
      }
      if (permissions.contains('admin.settings.view')) {
        return AppRoutes.adminSettings;
      }
      if (permissions.contains('admin.audit.view')) {
        return AppRoutes.adminAudit;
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
      debugPrint('🔒 AuthProvider: rôle commercial hérité → accueil de migration');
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

  Future<bool> registerSeller({
    required Map<String, dynamic> sellerData,
  }) async {
    _setLoading(true);
    _clearError();
    debugPrint('🔄 AuthProvider: Inscription vendeur...');

    try {
      final user = await _authRepository.registerSeller(sellerData: sellerData);

      _user = user;
      _status = AuthStatus.authenticated;
      _setLoading(false);
      notifyListeners();
      debugPrint('✅ AuthProvider: Inscription vendeur réussie - ${user.name}');
      return true;
    } catch (e) {
      _setError(e.toString());
      _status = AuthStatus.error;
      _setLoading(false);
      notifyListeners();
      debugPrint('❌ AuthProvider: Erreur inscription vendeur: $e');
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
      _user = null;
      _status = AuthStatus.unauthenticated;
      _setLoading(false);
      notifyListeners();
    }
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

  /// Actualise les rôles et permissions lorsque l'application revient au premier plan.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && isAuthenticated) {
      unawaited(refreshProfile());
    }
  }

  /// Invalide immédiatement la session locale après un refus de jeton.
  void handleSessionExpired() {
    _user = null;
    _status = AuthStatus.unauthenticated;
    _errorMessage = null;
    _isLoading = false;
    notifyListeners();
    unawaited(_clearExpiredSession());
  }

  Future<void> _clearExpiredSession() async {
    try {
      await _authRepository.logout();
    } catch (_) {
      // L'état local reste fermé même si le serveur est indisponible.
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
  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

}
