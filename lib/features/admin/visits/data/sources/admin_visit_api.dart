import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';

import '../../../../../core/constants/api_constants.dart';
import '../../../../../core/services/token_service.dart';

class AdminVisitApi {
  final TokenService _tokens = TokenService();

  Future<Map<String, dynamic>> visits(Map<String, String> filters) => _request(
    Uri.parse(
      '${ApiConstants.baseUrl}/admin/visits',
    ).replace(queryParameters: filters),
  );

  Future<Map<String, dynamic>> owners(Map<String, String> filters) => _request(
    Uri.parse(
      '${ApiConstants.baseUrl}/admin/visits/owners',
    ).replace(queryParameters: filters),
  );

  Future<Map<String, dynamic>> visit(int id) =>
      _request(Uri.parse('${ApiConstants.baseUrl}/admin/visits/$id'));

  Future<Map<String, dynamic>> disputes(Map<String, String> filters) =>
      _request(
        Uri.parse(
          '${ApiConstants.baseUrl}/admin/visit-disputes',
        ).replace(queryParameters: filters),
      );

  Future<Map<String, dynamic>> dispute(int id) =>
      _request(Uri.parse('${ApiConstants.baseUrl}/admin/visit-disputes/$id'));

  Future<Map<String, dynamic>> openDispute(
    int visitId,
    String category,
    String description, {
    int? subjectUserId,
    List<int> contestedEventIds = const [],
  }) => _request(
    Uri.parse('${ApiConstants.baseUrl}/admin/visits/$visitId/disputes'),
    method: 'POST',
    body: {
      'category': category,
      'description': description,
      if (subjectUserId != null) 'subject_user_id': subjectUserId,
      'contested_event_ids': contestedEventIds,
    },
  );

  Future<Map<String, dynamic>> assign(int id, int? userId) => _request(
    Uri.parse('${ApiConstants.baseUrl}/admin/visit-disputes/$id/assignment'),
    method: 'PATCH',
    body: {'assigned_to': userId},
  );

  Future<Map<String, dynamic>> requestExplanation(
    int id,
    int recipientId,
    String body,
  ) => _request(
    Uri.parse('${ApiConstants.baseUrl}/admin/visit-disputes/$id/requests'),
    method: 'POST',
    body: {'recipient_id': recipientId, 'body': body},
  );

  Future<Map<String, dynamic>> requestEvidence(
    int id,
    int recipientId,
    String body,
  ) => _request(
    Uri.parse(
      '${ApiConstants.baseUrl}/admin/visit-disputes/$id/requests/evidence',
    ),
    method: 'POST',
    body: {'recipient_id': recipientId, 'body': body},
  );

  Future<Map<String, dynamic>> resolve(
    int id,
    String resolution,
    String reason, {
    bool notifyParticipants = true,
  }) => _request(
    Uri.parse('${ApiConstants.baseUrl}/admin/visit-disputes/$id/resolve'),
    method: 'POST',
    body: {
      'resolution': resolution,
      'reason': reason,
      'notify_participants': notifyParticipants,
    },
  );

  Future<Map<String, dynamic>> dismiss(int id, String reason) => _request(
    Uri.parse('${ApiConstants.baseUrl}/admin/visit-disputes/$id/dismiss'),
    method: 'POST',
    body: {'reason': reason},
  );

  Future<Map<String, dynamic>> escalationRecipients() => _request(
    Uri.parse(
      '${ApiConstants.baseUrl}/admin/visit-disputes/escalation-recipients',
    ),
  );

  Future<Map<String, dynamic>> escalate(
    int id,
    String reason,
    int recipientId,
  ) => _request(
    Uri.parse('${ApiConstants.baseUrl}/admin/visit-disputes/$id/escalate'),
    method: 'POST',
    body: {'reason': reason, 'recipient_id': recipientId},
  );

  Future<void> openEvidence(
    int disputeId,
    int evidenceId,
    String fileName,
  ) async {
    final authorization = await _tokens.getAuthorizationHeader();
    final response = await http.get(
      Uri.parse(
        '${ApiConstants.baseUrl}/admin/visit-disputes/$disputeId/evidences/$evidenceId/download',
      ),
      headers: {
        'Accept': '*/*',
        if (authorization != null) 'Authorization': authorization,
      },
    );
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(
        'Téléchargement de la preuve refusé (${response.statusCode}).',
      );
    }
    final directory = await getTemporaryDirectory();
    final safeName = fileName.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
    final file = File('${directory.path}/visit-dispute-$disputeId-$safeName');
    await file.writeAsBytes(response.bodyBytes, flush: true);
    final result = await OpenFilex.open(file.path);
    if (result.type != ResultType.done) {
      throw Exception(
        result.message.isEmpty
            ? 'Impossible d’ouvrir le document.'
            : result.message,
      );
    }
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
        body: jsonEncode(body ?? {}),
      ),
      _ => await http.get(uri, headers: headers),
    };
    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic>)
      throw Exception('Réponse API invalide.');
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(
        decoded['message']?.toString() ??
            'Erreur API (${response.statusCode}).',
      );
    }
    return decoded;
  }
}
