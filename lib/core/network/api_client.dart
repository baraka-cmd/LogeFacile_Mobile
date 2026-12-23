// Client réseau LogeFacile.
// Les requêtes actives utilisent package:http avec refresh token partagé.
// Le transport Dio sert encore aux écrans admin Utilisateurs et Notifications.

import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart';
import '../constants/api_constants.dart';
import 'biometric_credential_store.dart';
import '../services/token_service.dart';

class ApiClient {
  static final ApiClient _instance = ApiClient._internal();
  factory ApiClient() => _instance;
  ApiClient._internal();

  late final Dio dio;
  bool _initialized = false;
  final TokenService _tokenService = TokenService();
  final BiometricCredentialStore _biometricCredentialStore =
      BiometricCredentialStore();
  final http.Client _httpClient = http.Client();
  bool _refreshRejectedByServer = false;

  /// Envoie une requête HTTP authentifiée avec le même cycle de refresh token
  /// que le client Dio historique. La requête est reconstruite après refresh.
  Future<http.Response> sendAuthenticatedHttp({
    required String method,
    required Uri uri,
    Map<String, String> headers = const {},
    Object? body,
    bool jsonBody = true,
  }) async {
    Future<http.Response> sendOnce() async {
      final request = http.Request(method, uri);
      request.headers.addAll(headers);
      request.headers.putIfAbsent('Accept', () => 'application/json');
      if (body != null && jsonBody) {
        request.headers.putIfAbsent('Content-Type', () => 'application/json');
      }
      if (body != null) {
        request.body = body is String ? body : jsonEncode(body);
      }

      final authorization = await _tokenService.getAuthorizationHeader();
      if (authorization != null) {
        request.headers['Authorization'] = authorization;
      }

      final streamed = await _httpClient.send(request);
      return http.Response.fromStream(
        streamed,
      ).timeout(const Duration(milliseconds: ApiConstants.receiveTimeout));
    }

    final response = await sendOnce();
    if (response.statusCode != 401) return response;

    if (!await _refreshToken()) {
      if (_refreshRejectedByServer) await _handleUnauthorized();
      return response;
    }

    final retriedResponse = await sendOnce();
    if (retriedResponse.statusCode == 401) {
      await _handleUnauthorized();
    }
    return retriedResponse;
  }

  /// Envoie une requête multipart authentifiée avec un retry 401.
  /// Le builder est rappelé après le refresh afin de recréer le flux de fichier.
  Future<http.Response> sendAuthenticatedMultipart({
    required Future<http.MultipartRequest> Function(Map<String, String> headers)
    buildRequest,
  }) async {
    Future<http.Response> sendOnce() async {
      final headers = <String, String>{'Accept': 'application/json'};
      final authorization = await _tokenService.getAuthorizationHeader();
      if (authorization != null) {
        headers['Authorization'] = authorization;
      }

      final request = await buildRequest(headers);
      request.headers.addAll(headers);
      final streamed = await _httpClient.send(request);
      return http.Response.fromStream(
        streamed,
      ).timeout(const Duration(milliseconds: ApiConstants.receiveTimeout));
    }

    final response = await sendOnce();
    if (response.statusCode != 401) return response;

    if (!await _refreshToken()) {
      if (_refreshRejectedByServer) await _handleUnauthorized();
      return response;
    }

    final retriedResponse = await sendOnce();
    if (retriedResponse.statusCode == 401) {
      await _handleUnauthorized();
    }
    return retriedResponse;
  }

  // Callback pour gérer la déconnexion automatique
  VoidCallback? onUnauthorized;
  Future<bool>? _refreshFuture;

  /// Initialise le transport Dio utilisé par les sources admin actives.
  void init() {
    if (_initialized) return;

    final apiUri = Uri.tryParse(ApiConstants.baseUrl);
    if (apiUri == null || !apiUri.hasAuthority) {
      throw StateError('L’URL de l’API LogeFacile est invalide.');
    }
    if (!kDebugMode && apiUri.scheme != 'https') {
      throw StateError('Une URL HTTPS est obligatoire hors mode debug.');
    }

    dio = Dio(
      BaseOptions(
        baseUrl: ApiConstants.baseUrl,
        connectTimeout: const Duration(
          milliseconds: ApiConstants.connectionTimeout,
        ),
        receiveTimeout: const Duration(
          milliseconds: ApiConstants.receiveTimeout,
        ),
        sendTimeout: const Duration(milliseconds: ApiConstants.sendTimeout),
        headers: {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
        },
      ),
    );

    // Ajouter les intercepteurs
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          await _handleRequest(options);
          return handler.next(options);
        },
        onResponse: (response, handler) {
          return handler.next(response);
        },
        onError: (DioException error, handler) async {
          await _handleError(error, handler);
        },
      ),
    );
    _initialized = true;
  }

  /// Gérer la requête (ajouter le token)
  Future<void> _handleRequest(RequestOptions options) async {
    final isTokenValid = await _tokenService.isTokenValid();

    if (isTokenValid) {
      final authHeader = await _tokenService.getAuthorizationHeader();
      if (authHeader != null) {
        options.headers['Authorization'] = authHeader;
      }
    }
  }

  /// Gérer les erreurs (401, etc.)
  Future<void> _handleError(
    DioException error,
    ErrorInterceptorHandler handler,
  ) async {
    // Gérer les erreurs 401 (non autorisé)
    if (error.response?.statusCode == 401) {
      if (error.requestOptions.extra['authRefreshRetry'] == true) {
        await _handleUnauthorized();
        return handler.next(error);
      }

      final refreshed = await _refreshToken();

      if (refreshed) {
        // Réessayer la requête avec le nouveau token
        try {
          final response = await dio.request(
            error.requestOptions.path,
            options: Options(
              method: error.requestOptions.method,
              headers: await _getHeadersWithToken(),
              extra: {...error.requestOptions.extra, 'authRefreshRetry': true},
            ),
            data: error.requestOptions.data,
            queryParameters: error.requestOptions.queryParameters,
          );
          return handler.resolve(response);
        } catch (retryError) {
          final dioError = retryError is DioException
              ? retryError
              : DioException(
                  requestOptions: error.requestOptions,
                  error: retryError,
                );
          return handler.next(dioError);
        }
      } else {
        // Keep credentials when the refresh failed because the network is down.
        if (_refreshRejectedByServer) await _handleUnauthorized();
      }
    }

    // Gérer les erreurs réseau
    if (error.type == DioExceptionType.connectionTimeout ||
        error.type == DioExceptionType.receiveTimeout ||
        error.type == DioExceptionType.sendTimeout) {
      debugPrint('Timeout error: ${error.message}');
    }

    if (error.type == DioExceptionType.connectionError) {
      debugPrint('Connection error: ${error.message}');
    }

    return handler.next(error);
  }

  /// Récupérer les headers avec le token
  Future<Map<String, dynamic>> _getHeadersWithToken() async {
    final headers = <String, dynamic>{
      'Accept': 'application/json',
      'Content-Type': 'application/json',
    };

    final authHeader = await _tokenService.getAuthorizationHeader();
    if (authHeader != null) {
      headers['Authorization'] = authHeader;
    }

    return headers;
  }

  /// Rafraîchir la session pour les requêtes HTTP qui ne passent pas par Dio.
  /// Le client HTTP métier reste package:http ; ce mécanisme réutilise le
  /// service d'authentification central existant.
  Future<bool> refreshAuthentication() async {
    final refreshed = await _refreshToken();
    if (!refreshed && _refreshRejectedByServer) {
      await _handleUnauthorized();
    }
    return refreshed;
  }

  /// Termine la session si une requête reste non autorisée après le refresh.
  Future<void> handleUnauthorizedResponse() async {
    await _handleUnauthorized();
  }

  Future<bool> _refreshToken() {
    final inFlight = _refreshFuture;
    if (inFlight != null) {
      return inFlight;
    }

    final refreshFuture = _performTokenRefresh();
    _refreshFuture = refreshFuture;
    return refreshFuture.whenComplete(() {
      if (identical(_refreshFuture, refreshFuture)) {
        _refreshFuture = null;
      }
    });
  }

  Future<bool> _performTokenRefresh() async {
    _refreshRejectedByServer = false;
    try {
      final biometricEnabled = await _biometricCredentialStore.isEnabled;
      final refreshToken = biometricEnabled
          ? await _biometricCredentialStore.readRefreshToken()
          : await _tokenService.getRefreshToken();

      if (refreshToken == null || refreshToken.isEmpty) {
        _refreshRejectedByServer = true;
        return false;
      }

      // Le refresh utilise également package:http afin que le transport
      // LogeFacile reste homogène et ne puisse pas boucler sur un intercepteur.
      final response = await _httpClient
          .post(
            Uri.parse('${ApiConstants.baseUrl}${ApiConstants.refreshToken}'),
            headers: const {
              'Accept': 'application/json',
              'Content-Type': 'application/json',
            },
            body: jsonEncode({'refresh_token': refreshToken}),
          )
          .timeout(const Duration(milliseconds: ApiConstants.receiveTimeout));
      if (response.statusCode != 200) {
        _refreshRejectedByServer =
            response.statusCode == 401 || response.statusCode == 403;
        return false;
      }
      final decoded = jsonDecode(response.body);

      if (decoded is Map) {
        final data = decoded['data'];
        if (data is! Map) {
          return false;
        }
        final newToken = data['token'] ?? data['access_token'];

        if (newToken is String && newToken.isNotEmpty) {
          await _tokenService.saveAccessToken(newToken);

          final newRefreshToken = data['refresh_token'];
          if (newRefreshToken is String && newRefreshToken.isNotEmpty) {
            if (biometricEnabled) {
              await _biometricCredentialStore.storeRotatedRefreshToken(
                newRefreshToken,
              );
            } else {
              await _tokenService.saveRefreshToken(newRefreshToken);
            }
          }

          // Sauvegarder aussi la date d'expiration si fournie
          if (data['expires_at'] != null) {
            final expiresAt = DateTime.tryParse(data['expires_at'].toString());
            if (expiresAt != null) {
              await _tokenService.saveExpiryDate(expiresAt);
            }
          }

          return true;
        }
      }

      return false;
    } catch (e) {
      debugPrint('Refresh token error: $e');
      return false;
    }
  }

  /// Gérer la déconnexion (token invalide)
  Future<void> _handleUnauthorized() async {
    // Supprimer tous les tokens
    await _tokenService.clearAll();
    try {
      await _biometricCredentialStore.clear();
    } catch (_) {}

    // Appeler le callback de déconnexion
    if (onUnauthorized != null) {
      onUnauthorized!();
    }
  }

  /// Définir le callback de déconnexion
  void setOnUnauthorized(VoidCallback callback) {
    onUnauthorized = callback;
  }

  // ============================================
  // MÉTHODES UTILITAIRES
  // ============================================

  /// Vérifier si l'utilisateur est connecté
  Future<bool> isAuthenticated() async {
    return await _tokenService.isTokenValid();
  }

  /// Sauvegarder un nouveau token après connexion
  Future<void> saveToken({
    required String accessToken,
    String? refreshToken,
    Duration? expiryDuration,
  }) async {
    await _tokenService.saveCompleteToken(
      accessToken: accessToken,
      refreshToken: refreshToken,
      expiryDuration: expiryDuration,
    );
  }

  /// Déconnexion (supprimer les tokens)
  Future<void> logout() async {
    await _tokenService.clearAll();
  }

  /// Récupérer le token actuel
  Future<String?> getToken() async {
    return await _tokenService.getAccessToken();
  }

  /// Récupérer le header d'autorisation
  Future<String?> getAuthorizationHeader() async {
    return await _tokenService.getAuthorizationHeader();
  }
}
