// ============================================
// CONSTANTES DE L'API - VERSION COMPLÈTE
// ============================================
// Ce fichier centralise toutes les URLs et endpoints de l'API.
// En production, utilisez une configuration sécurisée.
// ============================================

import 'package:flutter/foundation.dart';

class ApiConstants {
  static const String productionBaseUrl =
      'https://logefacile-api.onrender.com/api/v1';

  static const String _configuredBaseUrl = String.fromEnvironment(
    'LOGEFACILE_API_BASE_URL',
  );

  static String get baseUrl => resolveBaseUrl(
    configuredBaseUrl: _configuredBaseUrl,
    isWeb: kIsWeb,
    targetPlatform: defaultTargetPlatform,
    browserUri: Uri.base,
    isProductionBuild: !kDebugMode,
  );

  @visibleForTesting
  static String resolveBaseUrl({
    required String configuredBaseUrl,
    required bool isWeb,
    required TargetPlatform targetPlatform,
    required Uri browserUri,
    bool isProductionBuild = false,
  }) {
    if (configuredBaseUrl.isNotEmpty) {
      return configuredBaseUrl;
    }

    if (isProductionBuild && !isWeb) {
      return productionBaseUrl;
    }

    if (isWeb) {
      final browserHost = browserUri.host;
      final host =
          browserHost.isEmpty ||
              browserHost == 'localhost' ||
              browserHost == '::1'
          ? '127.0.0.1'
          : browserHost;
      final scheme = browserUri.scheme == 'https' ? 'https' : 'http';
      return Uri(
        scheme: scheme,
        host: host,
        port: 8000,
        path: '/api/v1',
      ).toString();
    }

    if (targetPlatform == TargetPlatform.android) {
      return 'http://127.0.0.1:8001/api/v1';
    }

    return 'http://127.0.0.1:8000/api/v1';
  }

  // Render peut mettre plus de 50 secondes à réveiller une instance gratuite.
  // Les appels locaux gardent un délai court pour signaler vite une API arrêtée.
  static int get connectionTimeout => timeoutMillisecondsForBaseUrl(baseUrl);
  static int get receiveTimeout => timeoutMillisecondsForBaseUrl(baseUrl);
  static int get sendTimeout => timeoutMillisecondsForBaseUrl(baseUrl);

  @visibleForTesting
  static int timeoutMillisecondsForBaseUrl(String apiBaseUrl) {
    final uri = Uri.tryParse(apiBaseUrl);
    return uri?.scheme == 'https' ? 90000 : 30000;
  }

  // ============================================
  // 🔐 AUTHENTIFICATION
  // ============================================
  static const String register = '/auth/register';
  static const String login = '/auth/login';
  static const String googleAuth = '/auth/google';
  static const String googleAccountLink = '/auth/google/link';
  static const String logout = '/auth/logout';
  static const String logoutAll = '/auth/logout-all';
  static const String profile = '/auth/profile';
  static const String profileSummary = '/me/profile-summary';
  static const String updateProfile = '/auth/profile';
  static const String changePassword = '/auth/change-password';
  static const String forgotPassword = '/auth/forgot-password';
  static const String resetPassword = '/auth/reset-password';
  static const String uploadAvatar = '/auth/upload-avatar';
  static const String checkToken = '/auth/check-token';
  static const String verifyEmail = '/auth/verify-email';
  static const String resendVerification =
      '/auth/email/verification-notification';
  static const String refreshToken = '/auth/refresh-token';
}
