import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../../core/constants/api_constants.dart';
import '../../../../core/services/token_service.dart';

class OwnerDashboardApiException implements Exception {
  final String message;
  final int? statusCode;

  const OwnerDashboardApiException(this.message, {this.statusCode});

  @override
  String toString() => message;
}

class OwnerDashboardApi {
  final TokenService _tokens = TokenService();
  final http.Client _client;

  OwnerDashboardApi({http.Client? client}) : _client = client ?? http.Client();

  Future<Map<String, dynamic>> getDashboard() async {
    final response = await _client.get(
      Uri.parse('${ApiConstants.baseUrl}/proprietaire/dashboard'),
      headers: await _headers(),
    );
    final decoded = _decode(response);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw OwnerDashboardApiException(
        decoded['message']?.toString() ?? 'Impossible de charger le tableau de bord.',
        statusCode: response.statusCode,
      );
    }

    final data = decoded['data'];
    if (data is! Map<String, dynamic>) {
      throw const OwnerDashboardApiException('Données du tableau de bord invalides.');
    }
    return data;
  }

  Future<void> dismissOnboarding() async {
    await _post('/proprietaire/onboarding/dismiss', 'Impossible de masquer la checklist.');
  }

  Future<void> reopenOnboarding() async {
    await _post('/proprietaire/onboarding/reopen', 'Impossible de réouvrir la checklist.');
  }

  Future<void> _post(String path, String fallbackMessage) async {
    final response = await _client.post(
      Uri.parse('${ApiConstants.baseUrl}$path'),
      headers: await _headers(),
    );
    if (response.statusCode < 200 || response.statusCode >= 300) {
      String message = fallbackMessage;
      try {
        final decoded = _decode(response);
        message = decoded['message']?.toString() ?? fallbackMessage;
      } on OwnerDashboardApiException {
        // Le message de repli reste disponible si le serveur ne renvoie pas du JSON.
      }
      throw OwnerDashboardApiException(message, statusCode: response.statusCode);
    }
  }

  Future<Map<String, String>> _headers() async {
    final authorization = await _tokens.getAuthorizationHeader();
    return {
      'Accept': 'application/json',
      if (authorization != null) 'Authorization': authorization,
    };
  }

  Map<String, dynamic> _decode(http.Response response) {
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic>) return decoded;
    } on FormatException {
      // Transformé en erreur de transport explicite ci-dessous.
    }
    throw OwnerDashboardApiException(
      'Réponse API invalide.',
      statusCode: response.statusCode,
    );
  }
}
