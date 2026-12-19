import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../../core/constants/api_constants.dart';
import '../../../../core/services/token_service.dart';

class AdminListingReviewApi {
  AdminListingReviewApi({http.Client? client, TokenService? tokens})
      : _client = client ?? http.Client(),
        _tokens = tokens ?? TokenService();

  final http.Client _client;
  final TokenService _tokens;

  Future<Map<String, dynamic>> reviews(Map<String, String> filters) =>
      _request('GET', '/admin/listing-reviews', query: filters);

  Future<Map<String, dynamic>> review(int reviewId) =>
      _request('GET', '/admin/listing-reviews/$reviewId');

  Future<Map<String, dynamic>> history(int reviewId) =>
      _request('GET', '/admin/listing-reviews/$reviewId/history');

  Future<Map<String, dynamic>> reports(Map<String, String> filters) =>
      _request('GET', '/admin/listing-review-reports', query: filters);

  Future<Map<String, dynamic>> moderate(
    int reviewId, {
    required String action,
    required String reasonCode,
    required String adminNote,
  }) =>
      _request('PATCH', '/admin/listing-reviews/$reviewId/moderation', body: {
        'action': action,
        'reason_code': reasonCode,
        'admin_note': adminNote,
      });

  Future<Map<String, dynamic>> resolveReport(
    int reportId, {
    required String decision,
    required String reasonCode,
    required String adminNote,
  }) =>
      _request('POST', '/admin/listing-review-reports/$reportId/resolve', body: {
        'decision': decision,
        'reason_code': reasonCode,
        'admin_note': adminNote,
      });

  Future<Map<String, dynamic>> _request(
    String method,
    String path, {
    Map<String, String>? query,
    Map<String, dynamic>? body,
  }) async {
    final uri = Uri.parse('${ApiConstants.baseUrl}$path')
        .replace(queryParameters: query == null || query.isEmpty ? null : query);
    final authorization = await _tokens.getAuthorizationHeader();
    final headers = <String, String>{
      'Accept': 'application/json',
      if (authorization != null) 'Authorization': authorization,
      if (body != null) 'Content-Type': 'application/json',
    };
    final response = switch (method) {
      'PATCH' => await _client.patch(uri, headers: headers, body: jsonEncode(body)),
      'POST' => await _client.post(uri, headers: headers, body: jsonEncode(body)),
      _ => await _client.get(uri, headers: headers),
    };
    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic>) {
      throw Exception('Réponse du serveur invalide.');
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      final errors = decoded['errors'];
      final detail = errors is Map
          ? errors.values.expand((value) => value is List ? value : [value]).join('\n')
          : null;
      throw Exception(detail?.toString().isNotEmpty == true
          ? detail
          : (decoded['message']?.toString() ?? 'Erreur API (${response.statusCode}).'));
    }
    return decoded;
  }

  void dispose() => _client.close();
}
