import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../../../core/constants/api_constants.dart';
import '../../../../../core/network/api_client.dart';

class AdminListingReviewApi {
  AdminListingReviewApi({ApiClient? client}) : _client = client ?? ApiClient();
  final ApiClient _client;

  Uri _uri(String path, [Map<String, String>? query]) {
    final uri = Uri.parse('${ApiConstants.baseUrl}$path');
    return query == null ? uri : uri.replace(queryParameters: query);
  }

  Future<Map<String, dynamic>> listReviews(Map<String, String> filters) async =>
      _map(await _request('GET', '/admin/listing-reviews', query: filters));

  Future<Map<String, dynamic>> listReports(Map<String, String> filters) async =>
      _map(await _request('GET', '/admin/listing-review-reports', query: filters));

  Future<Map<String, dynamic>> detail(int reviewId) async =>
      _map(await _request('GET', '/admin/listing-reviews/$reviewId'));

  Future<List<Map<String, dynamic>>> history(int reviewId) async =>
      _list(_map(await _request('GET', '/admin/listing-reviews/$reviewId/history'))['data']);

  Future<void> moderate(int reviewId, {
    required String action, required String reasonCode, required String adminNote,
  }) async {
    await _request('PATCH', '/admin/listing-reviews/$reviewId/moderation', body: {
      'action': action, 'reason_code': reasonCode, 'admin_note': adminNote,
    });
  }

  Future<void> resolveReport(int reportId, {
    required String decision, required String reasonCode, required String adminNote,
  }) async {
    await _request('PATCH', '/admin/listing-review-reports/$reportId/resolve', body: {
      'decision': decision, 'reason_code': reasonCode, 'admin_note': adminNote,
    });
  }

  Future<http.Response> _request(String method, String path, {
    Map<String, String>? query, Map<String, dynamic>? body,
  }) async {
    final response = await _client.sendAuthenticatedHttp(
      method: method, uri: _uri(path, query), body: body,
    );
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw _httpError(response);
    }
    return response;
  }

  Map<String, dynamic> _map(http.Response response) {
    final decoded = jsonDecode(response.body);
    if (decoded is! Map) throw const FormatException('Format de réponse API invalide.');
    return Map<String, dynamic>.from(decoded);
  }

  List<Map<String, dynamic>> _list(dynamic value) {
    if (value is! List) return const [];
    return value.whereType<Map>().map((item) => Map<String, dynamic>.from(item)).toList();
  }

  Exception _httpError(http.Response response) {
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map && decoded['message'] != null) return Exception(decoded['message'].toString());
    } catch (_) {}
    if (response.statusCode == 401) return Exception('Session expirée. Reconnectez-vous.');
    if (response.statusCode == 403) return Exception('Vous ne disposez pas des droits nécessaires.');
    if (response.statusCode == 404) return Exception('Ressource introuvable.');
    if (response.statusCode == 409) return Exception('Cette ressource a été modifiée ou traitée par un autre agent.');
    if (response.statusCode == 422) return Exception('Les informations fournies sont invalides.');
    return Exception('Erreur serveur (${response.statusCode}).');
  }
}
