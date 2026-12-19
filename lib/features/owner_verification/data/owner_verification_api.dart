import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../../../core/constants/api_constants.dart';
import '../../../core/network/api_client.dart';

class OwnerVerificationApi {
  OwnerVerificationApi({ApiClient? client}) : _client = client ?? ApiClient();

  final ApiClient _client;

  Uri _uri(String path, [Map<String, String>? query]) {
    final base = ApiConstants.baseUrl.endsWith('/')
        ? ApiConstants.baseUrl
        : ApiConstants.baseUrl + '/';
    final relativePath = path.startsWith('/') ? path.substring(1) : path;
    final uri = Uri.parse(base + relativePath);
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
    final decoded = response.body.isEmpty ? <String, dynamic>{} : jsonDecode(response.body);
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
        if (first is List && first.isNotEmpty) return Exception(first.first.toString());
      }
      final message = decoded['message'];
      if (message is String && message.isNotEmpty) return Exception(message);
    }
    return Exception(switch (status) {
      401 => 'Session expirée. Reconnectez-vous.',
      403 => 'Accès refusé.',
      404 => 'Ressource introuvable.',
      409 => 'Cette opération n’est plus possible dans l’état actuel du dossier.',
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
    return _json('GET', '/admin/owner-verifications', query: {
      'page': '$page',
      'per_page': '$perPage',
      if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
      if (status != null && status.isNotEmpty) 'status': status,
      if (identityStatus != null && identityStatus.isNotEmpty) 'identity_status': identityStatus,
      if (authorityStatus != null && authorityStatus.isNotEmpty) 'authority_status': authorityStatus,
      if (assignedTo != null) 'assigned_to': '$assignedTo',
      if (unassigned) 'unassigned': '1',
      if (submittedFrom != null) 'submitted_from': date(submittedFrom),
      if (submittedTo != null) 'submitted_to': date(submittedTo),
    });
  }

  Future<Map<String, dynamic>> getAdminStats() async =>
      _json('GET', '/admin/owner-verifications/stats');

  Future<List<Map<String, dynamic>>> getAgents() async {
    final response = await _json('GET', '/admin/owner-verifications/agents');
    final data = response['data'];
    return data is List
        ? data.whereType<Map>().map((item) => Map<String, dynamic>.from(item)).toList()
        : <Map<String, dynamic>>[];
  }

  Future<Map<String, dynamic>> assignAgent(int caseId, int? agentId) async =>
      _json('POST', '/admin/owner-verifications/cases/$caseId/assign', body: {
        'assigned_to': agentId,
      });

  Future<Map<String, dynamic>> getAdminCase(int id) async =>
      _json('GET', '/admin/owner-verifications/cases/$id');

  Future<Map<String, dynamic>> getAdminHistory(int id) async =>
      _json('GET', '/admin/owner-verifications/cases/$id/history');

  Future<Map<String, dynamic>> assignToMe(int id, int agentId) async =>
      _json('POST', '/admin/owner-verifications/cases/$id/assign', body: {'assigned_to': agentId});

  Future<Map<String, dynamic>> startReview(int id) async =>
      _json('POST', '/admin/owner-verifications/cases/$id/start-review');

  Future<Map<String, dynamic>> reviewDocument(
    int caseId,
    int documentId, {
    required String status,
    String? reason,
  }) async =>
      _json('PATCH', '/admin/owner-verifications/cases/$caseId/documents/$documentId/review', body: {
        'review_status': status,
        if (reason != null && reason.trim().isNotEmpty) 'reason': reason.trim(),
      });

  Future<Map<String, dynamic>> requestCorrection(
    int caseId, {
    required String category,
    required String reason,
    required String expectedAction,
    int? documentId,
  }) async =>
      _json('POST', '/admin/owner-verifications/cases/$caseId/request-correction', body: {
        'category': category,
        'reason': reason,
        'expected_action': expectedAction,
        if (documentId != null) 'document_id': documentId,
      });

  Future<Map<String, dynamic>> approve(int id) async =>
      _json('POST', '/admin/owner-verifications/cases/$id/approve');

  Future<Map<String, dynamic>> reject(int id, String reason) async =>
      _json('POST', '/admin/owner-verifications/cases/$id/reject', body: {'reason': reason});

  Future<Map<String, dynamic>> requestReverification(int id, String reason) async =>
      _json('POST', '/admin/owner-verifications/cases/$id/request-reverification', body: {'reason': reason});

  Future<Uint8List> getDocumentBytes(int caseId, int documentId) async {
    final response = await _client.sendAuthenticatedHttp(
      method: 'GET',
      uri: _uri('/admin/owner-verifications/cases/$caseId/documents/$documentId'),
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

  Future<Map<String, dynamic>> getOwnerCase() async =>
      _json('GET', '/owner/verification');

  Future<Map<String, dynamic>> createOwnerCase(String representationType) async =>
      _json('POST', '/owner/verification', body: {'representation_type': representationType});

  Future<Map<String, dynamic>> uploadOwnerDocument({
    required int caseId,
    required String documentType,
    required Uint8List bytes,
    required String fileName,
    int? replacesDocumentId,
  }) async {
    final response = await _client.sendAuthenticatedMultipart(
      buildRequest: (headers) async {
        final request = http.MultipartRequest(
          'POST',
          _uri('/owner/verification/$caseId/documents'),
        );
        request.headers.addAll(headers);
        request.fields['document_type'] = documentType;
        if (replacesDocumentId != null) {
          request.fields['replaces_document_id'] = '$replacesDocumentId';
        }
        request.files.add(http.MultipartFile.fromBytes('document', bytes, filename: fileName));
        return request;
      },
    );
    final decoded = response.body.isEmpty ? <String, dynamic>{} : jsonDecode(response.body);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw _message(decoded, response.statusCode);
    }
    return Map<String, dynamic>.from(decoded as Map);
  }

  Future<Map<String, dynamic>> submitOwnerCase(int caseId) async =>
      _json('POST', '/owner/verification/$caseId/submit');

  Future<Map<String, dynamic>> removeOwnerDocument(int caseId, int documentId) async =>
      _json('DELETE', '/owner/verification/$caseId/documents/$documentId');

  Future<Map<String, dynamic>> respondToCorrection(
    int caseId,
    int correctionId,
    String responseNote,
  ) async =>
      _json('POST', '/owner/verification/$caseId/corrections/$correctionId/respond', body: {
        'response_note': responseNote,
      });

  Future<Map<String, dynamic>> getOwnerHistory() async =>
      _json('GET', '/owner/verification/history');
}
