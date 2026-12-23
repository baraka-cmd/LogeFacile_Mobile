import 'dart:convert';
import 'dart:typed_data';

import 'package:logefacile/core/constants/api_constants.dart';
import 'package:logefacile/core/network/api_client.dart';

/// API client for the administrator's owner verification workflow.
class AdminOwnerVerificationApi {
  AdminOwnerVerificationApi({ApiClient? client})
    : _client = client ?? ApiClient();

  final ApiClient _client;

  Uri _uri(String path, [Map<String, String>? query]) {
    final base = ApiConstants.baseUrl.endsWith('/')
        ? ApiConstants.baseUrl
        : '${ApiConstants.baseUrl}/';
    final relativePath = path.startsWith('/') ? path.substring(1) : path;
    final uri = Uri.parse('$base$relativePath');
    return query == null ? uri : uri.replace(queryParameters: query);
  }

  Future<Map<String, dynamic>> _json(
    String method,
    String path, {
    Map<String, dynamic>? body,
    Map<String, String>? query,
  }) async {
    final response = await _client.sendAuthenticatedHttp(
      method: method,
      uri: _uri(path, query),
      body: body,
    );
    final decoded = response.body.isEmpty
        ? <String, dynamic>{}
        : jsonDecode(response.body);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw _message(decoded, response.statusCode);
    }
    if (decoded is Map<String, dynamic>) return decoded;
    if (decoded is Map) return Map<String, dynamic>.from(decoded);
    throw Exception('Réponse API invalide.');
  }

  Exception _message(dynamic decoded, int status) {
    if (decoded is Map) {
      final errors = decoded['errors'];
      if (errors is Map && errors.isNotEmpty) {
        final first = errors.values.first;
        if (first is List && first.isNotEmpty) {
          return Exception(first.first.toString());
        }
      }
      final message = decoded['message'];
      if (message is String && message.isNotEmpty) return Exception(message);
    }
    return Exception(switch (status) {
      401 => 'Session expirée. Reconnectez-vous.',
      403 => 'Accès refusé.',
      404 => 'Ressource introuvable.',
      409 =>
        'Cette opération n’est plus possible dans l’état actuel du dossier.',
      422 => 'Les informations transmises sont invalides.',
      _ => 'Erreur du serveur ($status).',
    });
  }

  Future<Map<String, dynamic>> getAdminCases({
    int page = 1,
    int perPage = 20,
    String? search,
    String? status,
    String? identityStatus,
    String? authorityStatus,
    int? assignedTo,
    bool unassigned = false,
    DateTime? submittedFrom,
    DateTime? submittedTo,
  }) async {
    String date(DateTime value) => value.toIso8601String().substring(0, 10);
    return _json(
      'GET',
      '/admin/owner-verifications',
      query: {
        'page': '$page',
        'per_page': '$perPage',
        if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
        if (status != null && status.isNotEmpty) 'status': status,
        if (identityStatus != null && identityStatus.isNotEmpty)
          'identity_status': identityStatus,
        if (authorityStatus != null && authorityStatus.isNotEmpty)
          'authority_status': authorityStatus,
        if (assignedTo != null) 'assigned_to': '$assignedTo',
        if (unassigned) 'unassigned': '1',
        if (submittedFrom != null) 'submitted_from': date(submittedFrom),
        if (submittedTo != null) 'submitted_to': date(submittedTo),
      },
    );
  }

  Future<Map<String, dynamic>> getAdminStats() =>
      _json('GET', '/admin/owner-verifications/stats');

  Future<List<Map<String, dynamic>>> getAgents() async {
    final response = await _json('GET', '/admin/owner-verifications/agents');
    final data = response['data'];
    return data is List
        ? data
              .whereType<Map>()
              .map((item) => Map<String, dynamic>.from(item))
              .toList()
        : <Map<String, dynamic>>[];
  }

  Future<Map<String, dynamic>> assignAgent(int caseId, int? agentId) => _json(
    'POST',
    '/admin/owner-verifications/cases/$caseId/assign',
    body: {'assigned_to': agentId},
  );

  Future<Map<String, dynamic>> getAdminCase(int id) =>
      _json('GET', '/admin/owner-verifications/cases/$id');

  Future<Map<String, dynamic>> getAdminHistory(int id) =>
      _json('GET', '/admin/owner-verifications/cases/$id/history');

  Future<Map<String, dynamic>> startReview(int id) =>
      _json('POST', '/admin/owner-verifications/cases/$id/start-review');

  Future<Map<String, dynamic>> reviewDocument(
    int caseId,
    int documentId, {
    required String status,
    String? reason,
  }) => _json(
    'PATCH',
    '/admin/owner-verifications/cases/$caseId/documents/$documentId/review',
    body: {
      'review_status': status,
      if (reason != null && reason.trim().isNotEmpty) 'reason': reason.trim(),
    },
  );

  Future<Map<String, dynamic>> requestCorrection(
    int caseId, {
    required String category,
    required String reason,
    required String expectedAction,
    int? documentId,
  }) => _json(
    'POST',
    '/admin/owner-verifications/cases/$caseId/request-correction',
    body: {
      'category': category,
      'reason': reason,
      'expected_action': expectedAction,
      if (documentId != null) 'document_id': documentId,
    },
  );

  Future<Map<String, dynamic>> approve(int id) =>
      _json('POST', '/admin/owner-verifications/cases/$id/approve');

  Future<Map<String, dynamic>> reject(int id, String reason) => _json(
    'POST',
    '/admin/owner-verifications/cases/$id/reject',
    body: {'reason': reason},
  );

  Future<Map<String, dynamic>> requestReverification(int id, String reason) =>
      _json(
        'POST',
        '/admin/owner-verifications/cases/$id/request-reverification',
        body: {'reason': reason},
      );

  Future<Uint8List> getDocumentBytes(int caseId, int documentId) async {
    final response = await _client.sendAuthenticatedHttp(
      method: 'GET',
      uri: _uri(
        '/admin/owner-verifications/cases/$caseId/documents/$documentId',
      ),
    );
    if (response.statusCode < 200 || response.statusCode >= 300) {
      dynamic decoded;
      try {
        decoded = jsonDecode(response.body);
      } catch (_) {
        decoded = null;
      }
      throw _message(decoded, response.statusCode);
    }
    return response.bodyBytes;
  }
}
