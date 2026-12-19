import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:http/http.dart' as http;
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';

import '../../../../core/constants/api_constants.dart';
import '../../../../core/services/token_service.dart';

class ParticipantVisitDisputeApi {
  final TokenService _tokens = TokenService();

  Future<Map<String, dynamic>> listForVisit(int visitId) =>
      _request(Uri.parse('${ApiConstants.baseUrl}/visits/$visitId/disputes'));

  Future<Map<String, dynamic>> create(int visitId, String category, String description) =>
      _request(Uri.parse('${ApiConstants.baseUrl}/visits/$visitId/disputes'),
          method: 'POST', body: {'category': category, 'description': description});

  Future<Map<String, dynamic>> detail(int disputeId) =>
      _request(Uri.parse('${ApiConstants.baseUrl}/visit-disputes/$disputeId'));

  Future<Map<String, dynamic>> respond(int messageId, String body) =>
      _request(Uri.parse('${ApiConstants.baseUrl}/visit-dispute-messages/$messageId/response'),
          method: 'POST', body: {'body': body});

  Future<Map<String, dynamic>> uploadEvidence(int disputeId, PlatformFile file) async {
    final authorization = await _tokens.getAuthorizationHeader();
    final request = http.MultipartRequest(
      'POST', Uri.parse('${ApiConstants.baseUrl}/visit-disputes/$disputeId/evidence'),
    );
    request.headers['Accept'] = 'application/json';
    if (authorization != null) request.headers['Authorization'] = authorization;
    if (file.bytes != null) {
      request.files.add(http.MultipartFile.fromBytes('file', file.bytes!, filename: file.name));
    } else if (file.path != null) {
      request.files.add(await http.MultipartFile.fromPath('file', file.path!, filename: file.name));
    } else {
      throw Exception('Le fichier sélectionné est inaccessible.');
    }
    final streamed = await request.send();
    final response = await http.Response.fromStream(streamed);
    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic>) throw Exception('Réponse API invalide.');
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(decoded['message']?.toString() ?? 'Envoi de la preuve refusé.');
    }
    return decoded;
  }

  Future<void> openEvidence(int disputeId, int evidenceId, String name) async {
    final authorization = await _tokens.getAuthorizationHeader();
    final response = await http.get(
      Uri.parse('${ApiConstants.baseUrl}/visit-disputes/$disputeId/evidences/$evidenceId/download'),
      headers: {'Accept': '*/*', if (authorization != null) 'Authorization': authorization},
    );
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('Accès à cette pièce refusé (${response.statusCode}).');
    }
    final directory = await getTemporaryDirectory();
    final safeName = name.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
    final file = File('${directory.path}/my-visit-dispute-$disputeId-$safeName');
    await file.writeAsBytes(response.bodyBytes, flush: true);
    final result = await OpenFilex.open(file.path);
    if (result.type != ResultType.done) throw Exception(result.message);
  }

  Future<Map<String, dynamic>> _request(Uri uri, {String method = 'GET', Map<String, dynamic>? body}) async {
    final authorization = await _tokens.getAuthorizationHeader();
    final headers = <String, String>{
      'Accept': 'application/json',
      if (authorization != null) 'Authorization': authorization,
      if (body != null) 'Content-Type': 'application/json',
    };
    final response = switch (method) {
      'POST' => await http.post(uri, headers: headers, body: jsonEncode(body ?? {})),
      _ => await http.get(uri, headers: headers),
    };
    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic>) throw Exception('Réponse API invalide.');
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(decoded['message']?.toString() ?? 'Erreur API (${response.statusCode}).');
    }
    return decoded;
  }
}
