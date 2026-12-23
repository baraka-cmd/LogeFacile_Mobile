import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../../core/constants/api_constants.dart';
import '../../../../core/services/token_service.dart';

class LogeFacileAdminApi {
  final TokenService _tokens = TokenService();

  Future<Map<String, dynamic>> dashboard({
    String period = '30d',
    String? from,
    String? to,
    String? timezone,
    int activityPage = 1,
    int activityPerPage = 10,
  }) async {
    final query = <String, String>{
      'period': period,
      'activity_page': activityPage.toString(),
      'activity_per_page': activityPerPage.toString(),
      if (from != null) 'from': from,
      if (to != null) 'to': to,
      if (timezone != null && timezone.isNotEmpty) 'timezone': timezone,
    };
    final uri = Uri.parse('${ApiConstants.baseUrl}/admin/dashboard')
        .replace(queryParameters: query);
    return _request(uri);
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
    Map<String, String> filters = const {},
    String? search,
    String? moderationStatus,
  }) async {
    final query = <String, String>{
      'per_page': '50',
      ...filters,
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

  Future<Map<String, dynamic>> listingHistory(int listingId) async {
    return _request(
      Uri.parse('${ApiConstants.baseUrl}/admin/annonces/$listingId/history'),
    );
  }

  Future<Map<String, dynamic>> listingReports(int listingId) async {
    return _request(
      Uri.parse('${ApiConstants.baseUrl}/admin/annonces/$listingId/reports'),
    );
  }

  Future<Map<String, dynamic>> listingReportInbox({
    Map<String, String> filters = const {},
  }) async {
    return _request(
      Uri.parse('${ApiConstants.baseUrl}/admin/listing-reports')
          .replace(queryParameters: {'per_page': '20', ...filters}),
    );
  }

  Future<Map<String, dynamic>> assignListingReport(int reportId) async {
    return _request(
      Uri.parse('${ApiConstants.baseUrl}/admin/listing-reports/$reportId/assign'),
      method: 'POST',
    );
  }

  Future<Map<String, dynamic>> resolveListingReport(
    int reportId, {
    required String resolutionCode,
    required String resolution,
  }) async {
    return _request(
      Uri.parse('${ApiConstants.baseUrl}/admin/listing-reports/$reportId/resolve'),
      method: 'POST',
      body: {
        'resolution_code': resolutionCode,
        'resolution': resolution,
      },
    );
  }

  Future<Map<String, dynamic>> dismissListingReport(
    int reportId, {
    required String resolution,
  }) async {
    return _request(
      Uri.parse('${ApiConstants.baseUrl}/admin/listing-reports/$reportId/dismiss'),
      method: 'POST',
      body: {
        'resolution_code': 'not_confirmed',
        'resolution': resolution,
      },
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
    String action, {
    required String reason,
    String reasonCode = 'policy_violation',
    String removalScope = 'temporary',
    List<int> reportIds = const [],
  }) async {
    await _request(
      Uri.parse('${ApiConstants.baseUrl}/admin/annonces/$listingId/moderation'),
      method: 'PATCH',
      body: {
        'action': action,
        'reason_code': reasonCode,
        'reason': reason.trim(),
        if (action == 'remove') 'removal_scope': removalScope,
        if (reportIds.isNotEmpty) 'report_ids': reportIds,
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
