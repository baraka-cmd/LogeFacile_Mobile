import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../../core/constants/api_constants.dart';
import '../../../../core/services/token_service.dart';
import '../models/profile_summary_model.dart';

class ProfileSummaryApi {
  ProfileSummaryApi({
    http.Client? client,
    TokenService? tokenService,
  }) : _client = client ?? http.Client(),
       _tokens = tokenService ?? TokenService();

  final http.Client _client;
  final TokenService _tokens;

  Future<ProfileSummaryModel> getSummary() async {
    final authorization = await _tokens.getAuthorizationHeader();
    if (authorization == null || authorization.isEmpty) {
      throw Exception('Votre session a expiré. Veuillez vous reconnecter.');
    }

    final response = await _client
        .get(
          Uri.parse('${ApiConstants.baseUrl}/me/profile-summary'),
          headers: {
            'Accept': 'application/json',
            'Authorization': authorization,
          },
        )
        .timeout(const Duration(seconds: 20));

    Map<String, dynamic> decoded;
    try {
      final payload = jsonDecode(response.body);
      if (payload is! Map) {
        throw const FormatException('Réponse API invalide.');
      }
      decoded = Map<String, dynamic>.from(payload);
    } on FormatException {
      throw Exception('Le serveur a retourné une réponse invalide.');
    }

    if (response.statusCode == 401) {
      throw Exception('Votre session a expiré. Veuillez vous reconnecter.');
    }
    if (response.statusCode == 403) {
      throw Exception('Votre compte ne dispose pas d’un profil immobilier.');
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      final message = decoded['message'];
      throw Exception(
        message is String && message.isNotEmpty
            ? message
            : 'Impossible de charger le résumé du profil.',
      );
    }

    final data = decoded['data'];
    if (data is! Map) {
      throw const FormatException('Résumé du profil absent.');
    }
    return ProfileSummaryModel.fromJson(Map<String, dynamic>.from(data));
  }
}
