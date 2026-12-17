import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../../core/constants/api_constants.dart';
import '../../../../core/services/token_service.dart';

class OwnerDashboardApi {
  final TokenService _tokens = TokenService();

  Future<Map<String, dynamic>> getDashboard() async {
    final authorization = await _tokens.getAuthorizationHeader();
    final headers = <String, String>{'Accept': 'application/json'};
    if (authorization != null) {
      headers['Authorization'] = authorization;
    }
    final response = await http.get(
      Uri.parse('${ApiConstants.baseUrl}/proprietaire/dashboard'),
      headers: headers,
    );

    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic>) {
      throw Exception('Réponse API invalide.');
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(
        decoded['message']?.toString() ??
            'Impossible de charger le tableau de bord.',
      );
    }

    final data = decoded['data'];
    if (data is! Map<String, dynamic>) {
      throw Exception('Données du tableau de bord invalides.');
    }
    return data;
  }

  Future<void> dismissOnboarding() async {
    final authorization = await _tokens.getAuthorizationHeader();
    final headers = <String, String>{'Accept': 'application/json'};
    if (authorization != null) {
      headers['Authorization'] = authorization;
    }

    final response = await http.post(
      Uri.parse('${ApiConstants.baseUrl}/proprietaire/onboarding/dismiss'),
      headers: headers,
    );
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('Impossible de masquer la checklist.');
    }
  }

  Future<void> reopenOnboarding() async {
    final authorization = await _tokens.getAuthorizationHeader();
    final headers = <String, String>{'Accept': 'application/json'};
    if (authorization != null) {
      headers['Authorization'] = authorization;
    }
    final response = await http.post(
      Uri.parse('${ApiConstants.baseUrl}/proprietaire/onboarding/reopen'),
      headers: headers,
    );
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('Impossible de réouvrir la checklist.');
    }
  }
}
