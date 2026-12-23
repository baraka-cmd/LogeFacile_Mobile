import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../../../core/constants/api_constants.dart';
import '../../../../../core/services/token_service.dart';
import '../models/app_notification_model.dart';

class NotificationApi {
  NotificationApi({http.Client? client, TokenService? tokenService})
    : _client = client ?? http.Client(),
      _tokens = tokenService ?? TokenService();

  final http.Client _client;
  final TokenService _tokens;

  Future<List<AppNotificationModel>> getNotifications() async {
    final response = await _request(method: 'GET', path: '/me/notifications');
    final data = _decode(response)['data'];
    if (data is! List) {
      throw const FormatException('Réponse de notifications invalide.');
    }
    return data
        .whereType<Map>()
        .map(
          (entry) =>
              AppNotificationModel.fromJson(Map<String, dynamic>.from(entry)),
        )
        .toList(growable: false);
  }

  Future<int> getUnreadCount() async {
    final response = await _request(
      method: 'GET',
      path: '/me/notifications/unread-count',
    );
    final body = _decode(response);
    final data = body['data'];
    if (data is! Map) return 0;
    return int.tryParse(data['unread_count']?.toString() ?? '0') ?? 0;
  }

  Future<void> markAsRead(int id) async {
    await _request(method: 'PATCH', path: '/me/notifications/$id/read');
  }

  Future<void> markAsUnread(int id) async {
    await _request(method: 'PATCH', path: '/me/notifications/$id/unread');
  }

  Future<void> markAllAsRead() async {
    await _request(method: 'PATCH', path: '/me/notifications/read-all');
  }

  Future<void> remove(int id) async {
    await _request(method: 'DELETE', path: '/me/notifications/$id');
  }

  Future<void> clearAll() async {
    await _request(method: 'DELETE', path: '/me/notifications');
  }

  Future<void> restore(int id) async {
    await _request(method: 'POST', path: '/notifications/$id/restore');
  }

  Future<http.Response> _request({
    required String method,
    required String path,
  }) async {
    final token = await _tokens.getAccessToken();
    final headers = <String, String>{
      'Accept': 'application/json',
      'Content-Type': 'application/json',
      if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
    };
    final uri = Uri.parse(
      '${ApiConstants.baseUrl}${path.startsWith('/') ? path : '/$path'}',
    );

    try {
      switch (method) {
        case 'PATCH':
          return await _client.patch(uri, headers: headers);
        case 'DELETE':
          return await _client.delete(uri, headers: headers);
        case 'POST':
          return await _client.post(uri, headers: headers);
        default:
          return await _client.get(uri, headers: headers);
      }
    } on http.ClientException {
      throw Exception(
        'Impossible de se connecter au serveur. Vérifiez votre connexion.',
      );
    }
  }

  Map<String, dynamic> _decode(http.Response response) {
    Map<String, dynamic> body = const <String, dynamic>{};
    if (response.body.isNotEmpty) {
      final decoded = jsonDecode(response.body);
      if (decoded is Map) {
        body = Map<String, dynamic>.from(decoded);
      }
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(
        body['message']?.toString() ??
            'Erreur ${response.statusCode} sur les notifications.',
      );
    }
    if (body['success'] == false) {
      throw Exception(
        body['message']?.toString() ?? 'Action sur la notification impossible.',
      );
    }
    return body;
  }
}
