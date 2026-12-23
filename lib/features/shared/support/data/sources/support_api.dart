import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../../../core/constants/api_constants.dart';
import '../../../../../core/network/api_client.dart';
import '../models/faq_model.dart';
import '../models/faq_category_model.dart';
import '../models/support_ticket_model.dart';
import '../models/ticket_message_model.dart';

class SupportApi {
  SupportApi({ApiClient? apiClient})
    : _apiClient = apiClient ?? ApiClient();

  final ApiClient _apiClient;

  Uri _uri(String path, [Map<String, String>? query]) {
    final uri = Uri.parse('${ApiConstants.baseUrl}$path');
    return query == null ? uri : uri.replace(queryParameters: query);
  }

  Future<http.Response> _request(
    String method,
    String path, {
    Map<String, String>? query,
    Object? body,
  }) {
    return _apiClient.sendAuthenticatedHttp(
      method: method,
      uri: _uri(path, query),
      body: body,
    );
  }

  Map<String, dynamic>? _envelope(http.Response response) {
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw _handleError(response.statusCode, response.body);
    }
    final decoded = jsonDecode(response.body);
    if (decoded is! Map) return null;
    return Map<String, dynamic>.from(decoded);
  }

  dynamic _data(http.Response response) {
    final envelope = _envelope(response);
    if (envelope?['success'] != true) return null;
    return envelope?['data'];
  }

  List<T> _list<T>(
    http.Response response,
    T Function(Map<String, dynamic>) fromJson,
  ) {
    final data = _data(response);
    if (data is! List) return [];
    return data
        .whereType<Map>()
        .map((entry) => fromJson(Map<String, dynamic>.from(entry)))
        .toList(growable: false);
  }

  T? _item<T>(
    http.Response response,
    T Function(Map<String, dynamic>) fromJson,
  ) {
    final data = _data(response);
    if (data is! Map) return null;
    return fromJson(Map<String, dynamic>.from(data));
  }

  // FAQ

  Future<List<FaqModel>> getFaqs() async {
    return _list(await _request('GET', '/faqs'), FaqModel.fromJson);
  }

  Future<FaqModel?> getFaqById(int faqId) async {
    return _item(
      await _request('GET', '/faqs/$faqId'),
      FaqModel.fromJson,
    );
  }

  Future<List<FaqModel>> getPopularFaqs({int limit = 10}) async {
    return _list(
      await _request(
        'GET',
        '/faqs',
        query: {'popular': 'true', 'limit': '$limit'},
      ),
      FaqModel.fromJson,
    );
  }

  Future<List<FaqModel>> searchFaqs(String query) async {
    return _list(
      await _request('GET', '/faqs', query: {'search': query}),
      FaqModel.fromJson,
    );
  }

  Future<List<FaqModel>> getFaqsByCategory(int categoryId) async {
    return _list(
      await _request(
        'GET',
        '/faqs',
        query: {'category_id': '$categoryId'},
      ),
      FaqModel.fromJson,
    );
  }

  Future<int?> markFaqHelpful(int faqId) async {
    final data = _data(
      await _request('POST', '/faqs/$faqId/helpful'),
    );
    if (data is Map && data['helpful_count'] is num) {
      return (data['helpful_count'] as num).toInt();
    }
    return null;
  }

  // FAQ categories

  Future<List<FaqCategoryModel>> getFaqCategories() async {
    return _list(
      await _request('GET', '/faq-categories'),
      FaqCategoryModel.fromJson,
    );
  }

  // Support tickets

  Future<List<SupportTicketModel>> getTickets() async {
    return _list(
      await _request('GET', '/support/tickets'),
      SupportTicketModel.fromJson,
    );
  }

  Future<SupportTicketModel?> getTicketById(int ticketId) async {
    return _item(
      await _request('GET', '/support/tickets/$ticketId'),
      SupportTicketModel.fromJson,
    );
  }

  Future<SupportTicketModel?> createTicket({
    required String subject,
    required String description,
    required String category,
    String priority = 'medium',
    int? orderId,
    String? attachmentPath,
  }) async {
    final payload = <String, dynamic>{
      'subject': subject,
      'description': description,
      'category': category,
      'priority': priority,
      'annonce_id': null,
    };

    final hasAttachment =
        attachmentPath != null && attachmentPath.trim().isNotEmpty;
    final http.Response response;
    if (hasAttachment) {
      response = await _apiClient.sendAuthenticatedMultipart(
        buildRequest: (headers) async {
          final request = http.MultipartRequest(
            'POST',
            _uri('/support/tickets'),
          );
          request.headers.addAll(headers);
          payload.forEach((key, value) {
            if (value != null) request.fields[key] = value.toString();
          });
          request.files.add(
            await http.MultipartFile.fromPath('attachment', attachmentPath),
          );
          return request;
        },
      );
    } else {
      response = await _request(
        'POST',
        '/support/tickets',
        body: payload,
      );
    }

    return _item(response, SupportTicketModel.fromJson);
  }

  Future<SupportTicketModel?> closeTicket(int ticketId) async {
    return _item(
      await _request('POST', '/support/tickets/$ticketId/close'),
      SupportTicketModel.fromJson,
    );
  }

  Future<List<TicketMessageModel>> getTicketMessages(int ticketId) async {
    return _list(
      await _request('GET', '/support/tickets/$ticketId/messages'),
      TicketMessageModel.fromJson,
    );
  }

  Future<TicketMessageModel?> sendTicketMessage({
    required int ticketId,
    required String message,
    String? attachment,
  }) async {
    return _item(
      await _request(
        'POST',
        '/support/tickets/$ticketId/messages',
        body: {'message': message, 'attachment': attachment},
      ),
      TicketMessageModel.fromJson,
    );
  }

  // Contact

  Future<SupportTicketModel?> sendContactMessage({
    required String subject,
    required String message,
    required String category,
    String priority = 'medium',
    int? orderId,
  }) async {
    return _item(
      await _request(
        'POST',
        '/contact',
        body: {
          'subject': subject,
          'message': message,
          'category': category,
          'priority': priority,
          'annonce_id': null,
        },
      ),
      SupportTicketModel.fromJson,
    );
  }

  Exception _handleError(int statusCode, String body) {
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map && decoded['message'] != null) {
        return Exception(decoded['message'].toString());
      }
    } catch (_) {
      // Le corps peut être vide ou non JSON.
    }

    if (statusCode == 401) {
      return Exception('Session expirée. Veuillez vous reconnecter.');
    }
    if (statusCode == 404) return Exception('Ressource introuvable.');
    if (statusCode == 422) {
      return Exception('Données invalides. Vérifiez les champs saisis.');
    }
    if (statusCode >= 500) {
      return Exception('Le serveur rencontre un problème. Réessayez plus tard.');
    }
    return Exception('Erreur HTTP $statusCode.');
  }
}
