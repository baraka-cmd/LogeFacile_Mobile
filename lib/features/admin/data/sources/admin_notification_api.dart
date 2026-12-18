import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../../core/constants/api_constants.dart';
import '../../../../core/network/api_client.dart';

class AdminNotificationApi {
  AdminNotificationApi({ApiClient? apiClient})
    : _apiClient = apiClient ?? ApiClient();

  final ApiClient _apiClient;

  Future<Map<String, dynamic>> getNotifications({
    int page = 1,
    int perPage = 20,
    String? type,
    String? priority,
    bool? isRead,
    bool? isArchived,
    String? sortBy,
    String? sortDirection,
  }) {
    return _request('GET', '/admin/notifications', query: {
      'page': '$page',
      'per_page': '$perPage',
      if (type != null && type.isNotEmpty) 'type': type,
      if (priority != null && priority.isNotEmpty) 'priority': priority,
      if (isRead != null) 'is_read': '$isRead',
      if (isArchived != null) 'is_archived': '$isArchived',
      if (sortBy != null) 'sort_by': sortBy,
      if (sortDirection != null) 'sort_direction': sortDirection,
    });
  }

  Future<Map<String, dynamic>> searchNotifications(
    String query, {
    int limit = 20,
  }) {
    return _request(
      'GET',
      '/admin/notifications',
      query: {'search': query, 'per_page': '$limit'},
    );
  }

  Future<Map<String, dynamic>> getUnreadNotifications({
    int page = 1,
    int perPage = 20,
  }) => _request('GET', '/admin/notifications/unread', query: {
    'page': '$page',
    'per_page': '$perPage',
  });

  Future<Map<String, dynamic>> getReadNotifications({
    int page = 1,
    int perPage = 20,
  }) => _request('GET', '/admin/notifications/read', query: {
    'page': '$page',
    'per_page': '$perPage',
  });

  Future<Map<String, dynamic>> getArchivedNotifications({
    int page = 1,
    int perPage = 20,
  }) => _request('GET', '/admin/notifications/archived', query: {
    'page': '$page',
    'per_page': '$perPage',
  });

  Future<Map<String, dynamic>> getUrgentNotifications() =>
      _request('GET', '/admin/notifications/urgent');

  Future<Map<String, dynamic>> getHighPriorityNotifications() =>
      _request('GET', '/admin/notifications/high-priority');

  Future<Map<String, dynamic>> getNotificationsByType(String type) =>
      _request(
        'GET',
        '/admin/notifications/by-type/${Uri.encodeComponent(type)}',
      );

  Future<Map<String, dynamic>> getRecentNotifications({int limit = 20}) =>
      _request(
        'GET',
        '/admin/notifications/recent',
        query: {'limit': '$limit'},
      );

  Future<Map<String, dynamic>> getNotificationById(int id) =>
      _request('GET', '/admin/notifications/$id');

  Future<Map<String, dynamic>> markAsRead(int id) =>
      _request('POST', '/admin/notifications/$id/read');

  Future<Map<String, dynamic>> markAsUnread(int id) =>
      _request('POST', '/admin/notifications/$id/unread');

  Future<Map<String, dynamic>> markAllAsRead() =>
      _request('POST', '/admin/notifications/mark-all-read');

  Future<Map<String, dynamic>> bulkMarkAsRead(List<int> notificationIds) =>
      _request(
        'POST',
        '/admin/notifications/bulk-read',
        body: {'ids': notificationIds},
      );

  Future<Map<String, dynamic>> archiveNotification(int id) =>
      _request('POST', '/admin/notifications/$id/archive');

  Future<Map<String, dynamic>> unarchiveNotification(int id) =>
      _request('POST', '/admin/notifications/$id/unarchive');

  Future<Map<String, dynamic>> archiveAllReadNotifications() =>
      _request('POST', '/admin/notifications/archive-all-read');

  Future<Map<String, dynamic>> bulkArchiveNotifications(
    List<int> notificationIds,
  ) => _request(
    'POST',
    '/admin/notifications/bulk-archive',
    body: {'ids': notificationIds},
  );

  Future<Map<String, dynamic>> deleteNotification(int id) =>
      _request('DELETE', '/admin/notifications/$id');

  Future<Map<String, dynamic>> deleteAllReadNotifications() =>
      _request('DELETE', '/admin/notifications/delete-all-read');

  Future<Map<String, dynamic>> deleteAllArchivedNotifications() =>
      _request('DELETE', '/admin/notifications/delete-all-archived');

  Future<Map<String, dynamic>> clearAllNotifications() =>
      _request('DELETE', '/admin/notifications/clear-all');

  Future<Map<String, dynamic>> bulkDeleteNotifications(
    List<int> notificationIds,
  ) => _request(
    'POST',
    '/admin/notifications/bulk-delete',
    body: {'ids': notificationIds},
  );

  Future<Map<String, dynamic>> getTotalNotificationsCount() =>
      _request('GET', '/admin/notifications/stats/count');

  Future<Map<String, dynamic>> getUnreadCount() =>
      _request('GET', '/admin/notifications/stats/unread-count');

  Future<Map<String, dynamic>> getNotificationsCountByType() =>
      _request('GET', '/admin/notifications/stats/by-type');

  Future<Map<String, dynamic>> getNotificationsCountByPriority() =>
      _request('GET', '/admin/notifications/stats/by-priority');

  Future<Map<String, dynamic>> _request(
    String method,
    String path, {
    Map<String, String>? query,
    Map<String, dynamic>? body,
  }) async {
    final baseUri = Uri.parse('${ApiConstants.baseUrl}$path');
    final response = await _apiClient.sendAuthenticatedHttp(
      method: method,
      uri: query == null ? baseUri : baseUri.replace(queryParameters: query),
      body: body,
    );
    return _parseResponse(response);
  }

  Map<String, dynamic> _parseResponse(http.Response response) {
    if (response.body.trim().isEmpty &&
        response.statusCode >= 200 &&
        response.statusCode < 300) {
      return {'success': true, 'data': null};
    }
    dynamic decoded;
    try {
      decoded = jsonDecode(response.body);
    } catch (_) {
      throw Exception('Réponse API des notifications invalide.');
    }
    if (decoded is! Map) {
      throw Exception('Réponse API des notifications invalide.');
    }
    final data = Map<String, dynamic>.from(decoded);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      final message = data['message']?.toString();
      if (response.statusCode == 401) {
        throw Exception('Non autorisé. Veuillez vous reconnecter.');
      }
      if (response.statusCode == 403) throw Exception('Accès refusé.');
      if (response.statusCode == 404) throw Exception('Notification introuvable.');
      if (response.statusCode == 422) {
        throw Exception(
          'Erreur de validation: ${data['errors'] ?? message ?? 'données invalides'}.',
        );
      }
      if (response.statusCode >= 500) throw Exception('Erreur serveur.');
      throw Exception(message ?? 'Erreur HTTP ${response.statusCode}.');
    }
    return data;
  }
}
