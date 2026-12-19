import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

import '../../../../core/constants/api_constants.dart';
import '../../../../core/network/api_client.dart';

class AdminSupportApi {
  AdminSupportApi({ApiClient? apiClient})
      : _apiClient = apiClient ?? ApiClient();

  final ApiClient _apiClient;

  Uri _uri(String path, [Map<String, String>? query]) {
    final uri = Uri.parse('${ApiConstants.baseUrl}$path');
    return query == null ? uri : uri.replace(queryParameters: query);
  }

  Future<Map<String, dynamic>> _request(
    String method,
    String path, {
    Map<String, String>? query,
    Map<String, dynamic>? body,
  }) async {
    final response = await _apiClient.sendAuthenticatedHttp(
      method: method,
      uri: _uri(path, query),
      body: body,
    );
    return _parse(response);
  }

  Map<String, dynamic> _parse(http.Response response) {
    dynamic decoded;
    try {
      decoded = response.body.trim().isEmpty ? <String, dynamic>{} : jsonDecode(response.body);
    } catch (_) {
      throw Exception('Réponse invalide du serveur de support.');
    }
    if (decoded is! Map) {
      throw Exception('Réponse invalide du serveur de support.');
    }
    final data = Map<String, dynamic>.from(decoded);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      final message = data['message']?.toString();
      if (response.statusCode == 401) throw Exception('Session expirée. Reconnectez-vous.');
      if (response.statusCode == 403) throw Exception('Vous ne disposez pas de cette autorisation.');
      if (response.statusCode == 404) throw Exception('Ticket ou ressource introuvable.');
      if (response.statusCode == 409) throw Exception(message ?? 'Cette opération n’est plus compatible avec l’état du ticket.');
      if (response.statusCode == 422) {
        throw Exception(message ?? 'Les données envoyées ne sont pas valides.');
      }
      if (response.statusCode >= 500) throw Exception('Le serveur rencontre un problème. Réessayez plus tard.');
      throw Exception(message ?? 'Erreur HTTP ${response.statusCode}.');
    }
    if (data['success'] == false) {
      throw Exception(data['message']?.toString() ?? 'Opération impossible.');
    }
    return data;
  }

  Future<Map<String, dynamic>> getStats() =>
      _request('GET', '/admin/support/tickets/stats');

  Future<Map<String, dynamic>> getAgents() =>
      _request('GET', '/admin/support/agents');

  Future<Map<String, dynamic>> getTickets({
    required int page,
    required int perPage,
    String? search,
    String? status,
    String? priority,
    String? category,
    int? assignedTo,
    bool? unassignedOnly,
    bool? urgentOnly,
    bool? unreadOnly,
    DateTime? dateFrom,
    DateTime? dateTo,
  }) {
    return _request('GET', '/admin/support/tickets', query: {
      'page': '$page',
      'per_page': '$perPage',
      if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
      if (status != null && status.isNotEmpty) 'status': status,
      if (priority != null && priority.isNotEmpty) 'priority': priority,
      if (category != null && category.isNotEmpty) 'category': category,
      if (assignedTo != null) 'assigned_to': '$assignedTo',
      if (unassignedOnly == true) 'unassigned_only': '1',
      if (urgentOnly == true) 'urgent_only': '1',
      if (unreadOnly == true) 'unread_only': '1',
      if (dateFrom != null) 'date_from': _date(dateFrom),
      if (dateTo != null) 'date_to': _date(dateTo),
    });
  }

  Future<Map<String, dynamic>> getTicket(int ticketId) =>
      _request('GET', '/admin/support/tickets/$ticketId');

  Future<Map<String, dynamic>> assignTicket(
    int ticketId, {
    required int? agentId,
  }) =>
      _request('POST', '/admin/support/tickets/$ticketId/assign', body: {
        'assigned_to': agentId,
      });

  Future<Map<String, dynamic>> updatePriority(
    int ticketId, {
    required String priority,
    String? reason,
  }) =>
      _request('PATCH', '/admin/support/tickets/$ticketId/priority', body: {
        'priority': priority,
        if (reason != null && reason.trim().isNotEmpty) 'reason': reason.trim(),
      });

  Future<Map<String, dynamic>> updateStatus(
    int ticketId, {
    required String status,
    String? note,
  }) =>
      _request('PATCH', '/admin/support/tickets/$ticketId/status', body: {
        'status': status,
        if (note != null && note.trim().isNotEmpty) 'note': note.trim(),
      });

  Future<Map<String, dynamic>> reply(
    int ticketId, {
    required String message,
    String? attachmentPath,
  }) async {
    final path = attachmentPath?.trim();
    if (path == null || path.isEmpty) {
      return _request(
        'POST',
        '/admin/support/tickets/$ticketId/messages',
        body: {'message': message.trim()},
      );
    }

    final response = await _apiClient.sendAuthenticatedMultipart(
      buildRequest: (headers) async {
        final request = http.MultipartRequest(
          'POST',
          _uri('/admin/support/tickets/$ticketId/messages'),
        );
        request.headers.addAll(headers);
        request.fields['message'] = message.trim();
        request.files.add(await http.MultipartFile.fromPath('attachment', path));
        return request;
      },
    );
    return _parse(response);
  }

  Future<String> downloadAttachment(String url) async {
    final response = await _apiClient.sendAuthenticatedHttp(
      method: 'GET',
      uri: Uri.parse(url),
    );
    if (response.statusCode < 200 || response.statusCode >= 300) {
      _parse(response);
      throw Exception('Téléchargement de la pièce jointe impossible.');
    }
    final directory = await getTemporaryDirectory();
    final contentType = response.headers['content-type']?.split(';').first.trim().toLowerCase();
    final extension = switch (contentType) {
      'image/jpeg' => 'jpg',
      'image/png' => 'png',
      'image/webp' => 'webp',
      _ => 'bin',
    };
    final file = File(
      '${directory.path}/support-${DateTime.now().microsecondsSinceEpoch}.$extension',
    );
    await file.writeAsBytes(response.bodyBytes, flush: true);
    return file.path;
  }

  String _date(DateTime value) =>
      '${value.year.toString().padLeft(4, '0')}-${value.month.toString().padLeft(2, '0')}-${value.day.toString().padLeft(2, '0')}';
}
