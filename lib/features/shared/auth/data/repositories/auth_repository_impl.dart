// ============================================
// IMPLÉMENTATION DU REPOSITORY D'AUTHENTIFICATION
// ============================================
// Cette classe implémente l'interface AuthRepository.
// Gère les tokens, le stockage sécurisé et les réponses API.
// ============================================

// ============================================
// IMPORTS
// ============================================

import 'dart:convert';
import 'dart:io';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../../domain/entities/user.dart';
import '../../domain/repositories/auth_repository.dart';
import '../models/user_model.dart';
import '../sources/auth_api.dart';
import 'package:flutter/foundation.dart';
import '../../../../../core/network/biometric_credential_store.dart';
import '../../../../../core/network/api_client.dart';
import '../sources/google_sign_in_data_source.dart';

// ============================================
// CLASSE PRINCIPALE
// ============================================

class AuthRepositoryImpl
    implements
        AuthRepository,
        GoogleAuthRepository,
        BiometricSessionRepository {
  final AuthApi _authApi;
  final FlutterSecureStorage _secureStorage;
  final GoogleSignInDataSource _googleSignInDataSource;
  final BiometricCredentialStore _biometricCredentialStore;

  static const String _tokenKey = 'auth_token';
  static const String _userKey = 'user_data';

  AuthRepositoryImpl({
    AuthApi? authApi,
    FlutterSecureStorage? secureStorage,
    GoogleSignInDataSource? googleSignInDataSource,
    BiometricCredentialStore? biometricCredentialStore,
  }) : _authApi = authApi ?? AuthApi(),
       _secureStorage = secureStorage ?? const FlutterSecureStorage(),
       _googleSignInDataSource =
           googleSignInDataSource ?? NativeGoogleSignInDataSource(),
       _biometricCredentialStore =
           biometricCredentialStore ?? BiometricCredentialStore();

  // ============================================
  // INSCRIPTION
  // ============================================

  @override
  Future<User> register({
    required String name,
    required String email,
    required String password,
    required String passwordConfirmation,
    required String accountType,
    String? phone,
  }) async {
    try {
      final response = await _authApi.register(
        name: name,
        email: email,
        password: password,
        passwordConfirmation: passwordConfirmation,
        accountType: accountType,
        phone: phone,
      );

      // Sauvegarder le token si présent
      if (response['token'] != null) {
        await saveToken(response['token'].toString());
      }

      // Extraire l'utilisateur de la réponse
      return _handleAuthResponse(response);
    } catch (e) {
      rethrow;
    }
  }

  // ============================================
  // CONNEXION
  // ============================================

  @override
  Future<User> login({
    required String email,
    required String password,
    bool rememberMe = false,
  }) async {
    final response = await _authApi.login(
      email: email,
      password: password,
      rememberMe: rememberMe,
    );
    return _handleAuthResponse(response);
  }

  @override
  Future<User?> loginWithGoogle({
    required bool register,
    String? accountType,
  }) async {
    final idToken = await _googleSignInDataSource.authenticate();
    if (idToken == null) return null;
    final response = await _authApi.loginWithGoogle(
      idToken: idToken,
      intent: register ? 'register' : 'login',
      accountType: register ? accountType : null,
    );
    return _handleAuthResponse(response);
  }

  @override
  Future<bool> linkGoogleAccount() async {
    final idToken = await _googleSignInDataSource.authenticate();
    if (idToken == null) return false;
    await _authApi.linkGoogleAccount(idToken);
    return true;
  }

  @override
  Future<User> restoreBiometricSession(String refreshToken) async {
    await _authApi.refreshToken(refreshToken);
    return getProfile();
  }

  // ============================================
  // DÉCONNEXION
  // ============================================

  @override
  Future<void> logout() async {
    final refreshToken = await _secureStorage.read(key: 'refresh_token');
    try {
      await _authApi.logout(refreshToken: refreshToken);
    } finally {
      await deleteToken();
      await deleteStoredUser();
    }
  }

  // ============================================
  // PROFIL
  // ============================================

  @override
  Future<User> getProfile() async {
    final response = await _authApi.getProfile();
    final data = _extractData(response);
    final user = UserModel.fromJson(data);
    await saveUser(user);
    return user;
  }

  @override
  Future<User> updateProfile(Map<String, dynamic> data) async {
    final response = await _authApi.updateProfile(data);
    final innerData = _extractData(response);
    final user = UserModel.fromJson(innerData);
    await saveUser(user);
    return user;
  }

  @override
  Future<User> uploadAvatar(File image) async {
    final response = await _authApi.uploadAvatar(image);
    return _handleAuthResponse(response);
  }

  // ============================================
  // MOT DE PASSE
  // ============================================

  @override
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
    required String newPasswordConfirmation,
  }) async {
    await _authApi.changePassword(
      currentPassword: currentPassword,
      newPassword: newPassword,
      newPasswordConfirmation: newPasswordConfirmation,
    );
    await deleteToken();
    await deleteStoredUser();
  }

  @override
  Future<void> resendEmailVerification() async {
    await _authApi.resendEmailVerification();
  }

  @override
  Future<void> forgotPassword(String email) async {
    await _authApi.forgotPassword(email);
  }

  // ============================================
  // STOCKAGE LOCAL
  // ============================================

  @override
  Future<User?> getStoredUser() async {
    try {
      final userJson = await _secureStorage.read(key: _userKey);
      if (userJson != null && userJson.isNotEmpty) {
        final Map<String, dynamic> userMap =
            json.decode(userJson) as Map<String, dynamic>;
        return UserModel.fromJson(userMap);
      }
      return null;
    } catch (e) {
      debugPrint('Erreur lors de la lecture du profil sauvegardé.');
      return null;
    }
  }

  @override
  Future<void> saveUser(User user) async {
    final userModel = UserModel.fromEntity(user);
    await _secureStorage.write(
      key: _userKey,
      value: json.encode(userModel.toJson()),
    );
  }

  @override
  Future<void> deleteStoredUser() async {
    await _secureStorage.delete(key: _userKey);
  }

  @override
  Future<bool> isLoggedIn() async {
    final token = await getToken();
    if (token == null || token.isEmpty) return false;

    final expiry = await _secureStorage.read(key: 'token_expiry');
    final expiryDate = expiry == null ? null : DateTime.tryParse(expiry);
    if (expiryDate == null || DateTime.now().isBefore(expiryDate)) {
      return true;
    }

    return refreshSession();
  }

  @override
  Future<bool> refreshSession() async {
    try {
      final refreshed = await ApiClient().refreshAuthentication();
      if (!refreshed) return false;
      await getProfile();
      return true;
    } catch (error) {
      debugPrint('Impossible de renouveler la session: $error');
      await deleteToken();
      await deleteStoredUser();
      return false;
    }
  }

  // ============================================
  // GESTION DES TOKENS
  // ============================================

  @override
  Future<String?> getToken() async {
    return await _secureStorage.read(key: _tokenKey);
  }

  @override
  Future<void> saveToken(String token) async {
    await _secureStorage.write(key: _tokenKey, value: token);
  }

  @override
  Future<void> deleteToken() async {
    await _secureStorage.delete(key: _tokenKey);
    await _secureStorage.delete(key: 'refresh_token');
    await _secureStorage.delete(key: 'token_expiry');
    await _secureStorage.delete(key: 'token_issued_at');
    await _secureStorage.delete(key: 'token_data');
  }

  // ============================================
  // HELPERS PRIVÉS
  // ============================================

  /// Gère la réponse d'authentification (login/register)
  Future<User> _handleAuthResponse(Map<String, dynamic> response) async {
    // ============================================
    // 1. EXTRAIRE LE TOKEN DANS TOUS LES FORMATS
    // ============================================
    String? token;
    String? refreshToken;
    DateTime? expiresAt;

    final data = response['data'];

    // Format 1 : { token: "..." } directement
    if (response['token'] != null) {
      token = response['token'].toString();
    }

    // Format 2 : { data: { token: "..." } }
    if (data is Map<String, dynamic> && data['token'] != null) {
      token = data['token'].toString();
    } else if (data is Map && data['token'] != null) {
      token = data['token'].toString();
    }

    // Format 3 : { data: { access_token: "..." } }
    if (data is Map<String, dynamic> && data['access_token'] != null) {
      token = data['access_token'].toString();
    } else if (data is Map && data['access_token'] != null) {
      token = data['access_token'].toString();
    }

    // Refresh token
    if (data is Map<String, dynamic> && data['refresh_token'] != null) {
      refreshToken = data['refresh_token'].toString();
    } else if (response['refresh_token'] != null) {
      refreshToken = response['refresh_token'].toString();
    }

    // Expiration
    if (data is Map<String, dynamic> && data['expires_at'] != null) {
      expiresAt = DateTime.tryParse(data['expires_at'].toString());
    } else if (response['expires_at'] != null) {
      expiresAt = DateTime.tryParse(response['expires_at'].toString());
    }

    await _saveSessionTokens(
      token: token,
      refreshToken: refreshToken,
      expiresAt: expiresAt,
    );

    // ============================================
    // 2. EXTRAIRE L'UTILISATEUR
    // ============================================
    Map<String, dynamic> userData = {};

    final user = response['user'];

    if (data is Map<String, dynamic> && data['user'] is Map) {
      userData = Map<String, dynamic>.from(data['user'] as Map);
    } else if (data is Map && data['user'] is Map) {
      userData = Map<String, dynamic>.from(data['user'] as Map);
    } else if (user is Map) {
      userData = Map<String, dynamic>.from(user);
    } else if (data is Map<String, dynamic>) {
      userData = data;
    } else if (data is Map) {
      userData = Map<String, dynamic>.from(data);
    }

    if (userData.isNotEmpty) {
      final userModel = UserModel.fromJson(userData);
      await saveUser(userModel);
      return userModel;
    }

    throw Exception(
      response['message']?.toString() ?? 'Erreur d\'authentification',
    );
  }

  Future<void> _saveSessionTokens({
    required String? token,
    required String? refreshToken,
    required DateTime? expiresAt,
  }) async {
    if (token != null && token.isNotEmpty) {
      await saveToken(token);
    }
    if (refreshToken != null && refreshToken.isNotEmpty) {
      if (await _biometricCredentialStore.isEnabled) {
        try {
          await _biometricCredentialStore.storeRotatedRefreshToken(
            refreshToken,
          );
        } catch (_) {
          // A password/Google sign-in is an explicit fallback after biometric
          // enrollment changed. Drop the stale gate and keep the new session.
          try {
            await _biometricCredentialStore.clear();
          } catch (_) {}
          await _secureStorage.write(key: 'refresh_token', value: refreshToken);
        }
      } else {
        await _secureStorage.write(key: 'refresh_token', value: refreshToken);
      }
    }
    if (expiresAt != null) {
      await _secureStorage.write(
        key: 'token_expiry',
        value: expiresAt.toIso8601String(),
      );
    }
  }

  /// Extrait les données utilisateur d'une réponse
  Map<String, dynamic> _extractData(Map<String, dynamic> response) {
    final data = response['data'];

    if (data is Map<String, dynamic>) {
      return data;
    }

    if (data is Map) {
      return Map<String, dynamic>.from(data);
    }

    throw Exception('Format de réponse invalide');
  }
}
