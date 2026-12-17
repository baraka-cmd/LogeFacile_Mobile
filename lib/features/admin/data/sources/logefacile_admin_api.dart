import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../../core/constants/api_constants.dart';
import '../../../../core/services/token_service.dart';

class LogeFacileAdminApi {
  final TokenService _tokens = TokenService();

  Future<Map<String, dynamic>> dashboard() async {
    return _request(Uri.parse('${ApiConstants.baseUrl}/admin/dashboard'));
  }

  Future<Map<String, dynamic>> users({String? search, String? status}) async {
    final query = <String, String>{
      'per_page': '50',
      if (search != null && search.isNotEmpty) 'search': search,
      if (status != null && status.isNotEmpty) 'status': status,
    };
    return _request(
      Uri.parse(
        '${ApiConstants.baseUrl}/admin/users',
      ).replace(queryParameters: query),
    );
  }

  Future<Map<String, dynamic>> listings({
    String? search,
    String? moderationStatus,
  }) async {
    final query = <String, String>{
      'per_page': '50',
      if (search != null && search.isNotEmpty) 'search': search,
      if (moderationStatus != null && moderationStatus.isNotEmpty)
        'moderation_status': moderationStatus,
    };
    return _request(
      Uri.parse(
        '${ApiConstants.baseUrl}/admin/annonces',
      ).replace(queryParameters: query),
    );
  }

  Future<Map<String, dynamic>> listingDetail(int listingId) async {
    return _request(
      Uri.parse('${ApiConstants.baseUrl}/admin/annonces/$listingId'),
    );
  }

  Future<void> activateUser(int userId) async {
    await _request(
      Uri.parse('${ApiConstants.baseUrl}/admin/users/$userId/activate'),
      method: 'POST',
    );
  }

  Future<void> deactivateUser(int userId) async {
    await _request(
      Uri.parse('${ApiConstants.baseUrl}/admin/users/$userId/deactivate'),
      method: 'POST',
    );
  }

  Future<void> moderateListing(
    int listingId,
    String moderationStatus,
    String? reason,
  ) async {
    await _request(
      Uri.parse('${ApiConstants.baseUrl}/admin/annonces/$listingId/moderation'),
      method: 'PATCH',
      body: {
        'moderation_status': moderationStatus,
        if (reason != null) 'reason': reason,
      },
    );
  }

  Future<Map<String, dynamic>> _request(
    Uri uri, {
    String method = 'GET',
    Map<String, dynamic>? body,
  }) async {
    final authorization = await _tokens.getAuthorizationHeader();
    final headers = <String, String>{
      'Accept': 'application/json',
      if (authorization != null) 'Authorization': authorization,
      if (body != null) 'Content-Type': 'application/json',
    };
    final response = switch (method) {
      'POST' => await http.post(
        uri,
        headers: headers,
        body: jsonEncode(body ?? {}),
      ),
      'PATCH' => await http.patch(
        uri,
        headers: headers,
        body: jsonEncode(body),
      ),
      _ => await http.get(uri, headers: headers),
    };

    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic>) {
      throw Exception('Réponse API invalide.');
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(decoded['message']?.toString() ?? 'Erreur API');
    }
    return decoded;
  }
}
