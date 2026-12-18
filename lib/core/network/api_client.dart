// Client HTTP (Dio) avec gestion complète des tokens
// Ajoute automatiquement le token, gère les erreurs 401 et le refresh token

import 'package:dio/dio.dart';
import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart';
import '../constants/api_constants.dart';
import '../services/token_service.dart';

class ApiClient {
  static final ApiClient _instance = ApiClient._internal();
  factory ApiClient() => _instance;
  ApiClient._internal();

  late final Dio dio;
  final TokenService _tokenService = TokenService();
  final http.Client _httpClient = http.Client();

  /// Envoie une requête HTTP authentifiée avec le même cycle de refresh token
  /// que le client Dio historique. La requête est reconstruite après refresh.
  Future<http.Response> sendAuthenticatedHttp({
    required String method,
    required Uri uri,
    Map<String, String> headers = const {},
  }) async {
    Future<http.Response> sendOnce() async {
      final request = http.Request(method, uri);
      request.headers.addAll(headers);
      request.headers.putIfAbsent('Accept', () => 'application/json');

      final authorization = await _tokenService.getAuthorizationHeader();
      if (authorization != null) {
        request.headers['Authorization'] = authorization;
      }

      final streamed = await _httpClient.send(request);
      return http.Response.fromStream(streamed);
    }

    final response = await sendOnce();
    if (response.statusCode != 401) return response;

    if (!await _refreshToken()) {
      await _handleUnauthorized();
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

  /// Initialiser le client HTTP
  void init() {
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
        connectTimeout: const Duration(seconds: ApiConstants.connectionTimeout),
        receiveTimeout: const Duration(seconds: ApiConstants.receiveTimeout),
        sendTimeout: const Duration(seconds: ApiConstants.sendTimeout),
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
        // Impossible de rafraîchir le token
        await _handleUnauthorized();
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

  /// Rafraîchir le token expiré
  /// Expose le mécanisme de refresh partagé aux clients HTTP spécialisés.
  Future<bool> refreshAuthentication() => _refreshToken();

  /// Expose la déconnexion centralisée après un second 401.
  Future<void> handleUnauthorizedResponse() => _handleUnauthorized();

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
    try {
      final refreshToken = await _tokenService.getRefreshToken();

      if (refreshToken == null || refreshToken.isEmpty) {
        return false;
      }

      // Use a separate client so a rejected refresh token cannot recurse.
      final refreshDio = Dio(
        BaseOptions(
          baseUrl: ApiConstants.baseUrl,
          connectTimeout: const Duration(
            seconds: ApiConstants.connectionTimeout,
          ),
          receiveTimeout: const Duration(seconds: ApiConstants.receiveTimeout),
          sendTimeout: const Duration(seconds: ApiConstants.sendTimeout),
          headers: const {
            'Accept': 'application/json',
            'Content-Type': 'application/json',
          },
        ),
      );
      final response = await refreshDio.post(
        ApiConstants.refreshToken,
        data: {'refresh_token': refreshToken},
      );

      if (response.statusCode == 200 && response.data is Map) {
        final data = response.data['data'];
        if (data is! Map) {
          return false;
        }
        final newToken = data['token'];

        if (newToken is String && newToken.isNotEmpty) {
          await _tokenService.saveAccessToken(newToken);

          final newRefreshToken = data['refresh_token'];
          if (newRefreshToken is String && newRefreshToken.isNotEmpty) {
            await _tokenService.saveRefreshToken(newRefreshToken);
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
