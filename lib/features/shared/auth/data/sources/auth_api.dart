import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

import '../../../../../core/constants/api_constants.dart';
import '../../../../../core/network/api_client.dart';
import '../../../../../core/network/biometric_credential_store.dart';

class AuthApi {
  AuthApi({
    http.Client? client,
    FlutterSecureStorage? secureStorage,
    BiometricCredentialStore? biometricCredentialStore,
  }) : _client = client ?? http.Client(),
       _secureStorage = secureStorage ?? const FlutterSecureStorage(),
       _biometricCredentialStore =
           biometricCredentialStore ?? BiometricCredentialStore();

  final http.Client _client;
  final FlutterSecureStorage _secureStorage;
  final BiometricCredentialStore _biometricCredentialStore;

  Future<Map<String, dynamic>> register({
    required String name,
    required String email,
    required String password,
    required String passwordConfirmation,
    required String accountType,
    String? phone,
  }) async {
    return _sendJson(
      httpMethod: 'POST',
      path: ApiConstants.register,
      body: {
        'account_type': accountType,
        'name': name,
        'email': email,
        'password': password,
        'password_confirmation': passwordConfirmation,
        if (phone != null && phone.isNotEmpty) 'phone': phone,
      },
      authenticated: false,
    );
  }

  Future<Map<String, dynamic>> login({
    required String email,
    required String password,
    bool rememberMe = false,
  }) async {
    return _sendJson(
      httpMethod: 'POST',
      path: ApiConstants.login,
      body: {'email': email, 'password': password, 'remember_me': rememberMe},
      authenticated: false,
    );
  }

  Future<Map<String, dynamic>> loginWithGoogle({
    required String idToken,
    required String intent,
    String? accountType,
  }) async {
    return _sendJson(
      httpMethod: 'POST',
      path: ApiConstants.googleAuth,
      authenticated: false,
      body: {
        'id_token': idToken,
        'intent': intent,
        ...?accountType == null ? null : {'account_type': accountType},
      },
    );
  }

  Future<void> linkGoogleAccount(String idToken) async {
    await _sendJson(
      httpMethod: 'POST',
      path: ApiConstants.googleAccountLink,
      body: {'id_token': idToken},
    );
  }

  Future<void> logout({String? refreshToken}) async {
    await _sendJson(
      httpMethod: 'POST',
      path: ApiConstants.logout,
      body: {
        if (refreshToken != null && refreshToken.isNotEmpty)
          'refresh_token': refreshToken,
      },
    );
  }

  Future<Map<String, dynamic>> getProfileSummary() async {
    return _sendJson(httpMethod: 'GET', path: ApiConstants.profileSummary);
  }

  Future<Map<String, dynamic>> getProfile() async {
    return _sendJson(httpMethod: 'GET', path: ApiConstants.profile);
  }

  Future<Map<String, dynamic>> updateProfile(Map<String, dynamic> data) async {
    return _sendJson(
      httpMethod: 'PUT',
      path: ApiConstants.updateProfile,
      body: data,
    );
  }

  Future<void> resendEmailVerification() async {
    await _sendJson(
      httpMethod: 'POST',
      path: ApiConstants.resendVerification,
      body: const <String, dynamic>{},
    );
  }

  Future<Map<String, dynamic>> uploadAvatar(File image) async {
    final request = http.MultipartRequest(
      'POST',
      _uri(ApiConstants.uploadAvatar),
    );
    final headers = await _headers(authenticated: true);
    headers.remove('Content-Type');
    request.headers.addAll(headers);
    request.files.add(
      await http.MultipartFile.fromPath(
        'avatar',
        image.path,
        filename: image.path.split(RegExp(r'[\\/]')).last,
      ),
    );

    try {
      final streamed = await _client.send(request);
      final response = await http.Response.fromStream(streamed);
      return _decodeResponse(response);
    } on http.ClientException catch (error) {
      debugPrint(
        'Connexion API impossible vers ${_uri(ApiConstants.uploadAvatar)}: '
        '$error',
      );
      throw Exception(
        'Impossible de joindre le serveur LogeFacile. Vérifiez que l’API est '
        'démarrée et que son adresse et son port sont corrects.',
      );
    }
  }

  Future<Map<String, dynamic>> refreshToken(String refreshToken) async {
    final response = await _sendJson(
      httpMethod: 'POST',
      path: ApiConstants.refreshToken,
      body: {'refresh_token': refreshToken},
      authenticated: false,
    );
    await _saveSessionTokens(response);
    return response;
  }

  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
    required String newPasswordConfirmation,
  }) async {
    await _sendJson(
      httpMethod: 'POST',
      path: ApiConstants.changePassword,
      body: {
        'current_password': currentPassword,
        'new_password': newPassword,
        'new_password_confirmation': newPasswordConfirmation,
      },
    );
  }

  Future<void> forgotPassword(String email) async {
    await _sendJson(
      httpMethod: 'POST',
      path: ApiConstants.forgotPassword,
      body: {'email': email},
      authenticated: false,
    );
  }

  Future<Map<String, dynamic>> _sendJson({
    required String httpMethod,
    required String path,
    Map<String, dynamic>? body,
    bool authenticated = true,
  }) async {
    final headers = await _headers(authenticated: authenticated);
    var response = await _performRequest(
      httpMethod: httpMethod,
      path: path,
      body: body,
      headers: headers,
    );

    if (authenticated && response.statusCode == 401) {
      final refreshed = await _refreshSession();
      if (refreshed) {
        response = await _performRequest(
          httpMethod: httpMethod,
          path: path,
          body: body,
          headers: await _headers(authenticated: true),
        );
      }
    }

    return _decodeResponse(response);
  }

  Future<http.Response> _performRequest({
    required String httpMethod,
    required String path,
    required Map<String, String> headers,
    Map<String, dynamic>? body,
  }) async {
    try {
      switch (httpMethod) {
        case 'GET':
          return await _client.get(_uri(path), headers: headers);
        case 'PUT':
          return await _client.put(
            _uri(path),
            headers: headers,
            body: jsonEncode(body ?? const <String, dynamic>{}),
          );
        default:
          return await _client.post(
            _uri(path),
            headers: headers,
            body: jsonEncode(body ?? const <String, dynamic>{}),
          );
      }
    } on http.ClientException catch (error) {
      debugPrint('Connexion API impossible vers ${_uri(path)}: $error');
      throw Exception(
        'Impossible de joindre le serveur LogeFacile. Vérifiez que l’API est '
        'démarrée et que son adresse et son port sont corrects.',
      );
    }
  }

  Future<bool> _refreshSession() async {
    try {
      return await ApiClient().refreshAuthentication();
    } catch (_) {
      return false;
    }
  }

  Future<void> _saveSessionTokens(Map<String, dynamic> response) async {
    final data = response['data'];
    if (data is! Map) return;

    final token = data['token']?.toString();
    final refreshToken = data['refresh_token']?.toString();
    final expiresAt = data['expires_at']?.toString();

    if (token != null && token.isNotEmpty) {
      await _secureStorage.write(key: 'auth_token', value: token);
    }
    if (refreshToken != null && refreshToken.isNotEmpty) {
      if (await _biometricCredentialStore.isEnabled) {
        await _biometricCredentialStore.storeRotatedRefreshToken(refreshToken);
      } else {
        await _secureStorage.write(key: 'refresh_token', value: refreshToken);
      }
    }
    if (expiresAt != null && expiresAt.isNotEmpty) {
      await _secureStorage.write(key: 'token_expiry', value: expiresAt);
    }
  }

  Future<Map<String, String>> _headers({required bool authenticated}) async {
    final headers = <String, String>{
      'Accept': 'application/json',
      'Content-Type': 'application/json',
    };
    if (authenticated) {
      final token = await _secureStorage.read(key: 'auth_token');
      if (token != null && token.isNotEmpty) {
        headers['Authorization'] = 'Bearer $token';
      }
    }
    return headers;
  }

  Uri _uri(String path) {
    final base = ApiConstants.baseUrl.endsWith('/')
        ? ApiConstants.baseUrl
        : '${ApiConstants.baseUrl}/';
    final cleanPath = path.startsWith('/') ? path.substring(1) : path;
    return Uri.parse('$base$cleanPath');
  }

  Map<String, dynamic> _decodeResponse(http.Response response) {
    Map<String, dynamic> data = const <String, dynamic>{};
    if (response.body.isNotEmpty) {
      final decoded = jsonDecode(response.body);
      if (decoded is Map) {
        data = Map<String, dynamic>.from(decoded);
      }
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return data;
    }

    final errors = data['errors'];
    if (errors is Map && errors.isNotEmpty) {
      final firstErrors = errors.values.first;
      if (firstErrors is List && firstErrors.isNotEmpty) {
        throw Exception(firstErrors.first.toString());
      }
    }

    final message = data['message'];
    if (message is String && message.isNotEmpty) {
      throw Exception(message);
    }

    throw Exception('Erreur ${response.statusCode}. Veuillez réessayer.');
  }
}
