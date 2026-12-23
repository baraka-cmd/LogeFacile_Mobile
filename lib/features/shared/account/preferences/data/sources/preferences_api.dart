import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../../../../core/constants/api_constants.dart';
import '../../../../../../core/services/token_service.dart';
import '../../domain/entities/user_preferences.dart';

class PreferencesApi {
  PreferencesApi({
    http.Client? client,
    Future<String?> Function()? authorizationHeader,
  }) : _client = client ?? http.Client(),
       _ownsClient = client == null,
       _authorizationHeader =
           authorizationHeader ?? TokenService().getAuthorizationHeader;

  final http.Client _client;
  final bool _ownsClient;
  final Future<String?> Function() _authorizationHeader;

  Uri get _uri => Uri.parse('${ApiConstants.baseUrl}/me/preferences');

  Future<UserPreferences> getPreferences() async {
    final response = await _client
        .get(_uri, headers: await _headers())
        .timeout(const Duration(seconds: ApiConstants.receiveTimeout ~/ 1000));
    return _decode(response);
  }

  Future<UserPreferences> updatePreferences(
    Map<String, dynamic> payload,
  ) async {
    final response = await _client
        .put(_uri, headers: await _headers(), body: jsonEncode(payload))
        .timeout(const Duration(seconds: ApiConstants.receiveTimeout ~/ 1000));
    return _decode(response);
  }

  Future<Map<String, String>> _headers() async {
    final headers = <String, String>{
      'Accept': 'application/json',
      'Content-Type': 'application/json',
    };
    final authorization = await _authorizationHeader();
    if (authorization != null) headers['Authorization'] = authorization;
    return headers;
  }

  UserPreferences _decode(http.Response response) {
    final dynamic decoded;
    try {
      decoded = jsonDecode(response.body);
    } on FormatException {
      throw const FormatException('Réponse de préférences invalide.');
    }

    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Réponse de préférences invalide.');
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw PreferencesApiException(
        decoded['message']?.toString() ??
            'Impossible de synchroniser les préférences.',
        response.statusCode,
      );
    }

    final data = decoded['data'];
    if (decoded['success'] != true || data is! Map) {
      throw const FormatException('Réponse de préférences invalide.');
    }
    return UserPreferences.fromJson(Map<String, dynamic>.from(data));
  }

  void close() {
    if (_ownsClient) _client.close();
  }
}

class PreferencesApiException implements Exception {
  const PreferencesApiException(this.message, this.statusCode);

  final String message;
  final int statusCode;

  @override
  String toString() => message;
}
