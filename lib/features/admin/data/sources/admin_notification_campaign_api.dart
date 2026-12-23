import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../../core/constants/api_constants.dart';
import '../../../../core/network/api_client.dart';
import '../models/admin_notification_campaign_model.dart';

class AdminNotificationCampaignApi {
  AdminNotificationCampaignApi({ApiClient? apiClient})
    : _apiClient = apiClient ?? ApiClient();

  final ApiClient _apiClient;

  Future<http.Response> _request(
    String method,
    String path, {
    Map<String, dynamic>? body,
    Map<String, String>? query,
  }) async {
    final uri = Uri.parse('${ApiConstants.baseUrl}$path');
    final response = await _apiClient.sendAuthenticatedHttp(
      method: method,
      uri: query == null ? uri : uri.replace(queryParameters: query),
      body: body,
    );
    if (response.statusCode < 200 || response.statusCode >= 300) {
      var message = 'Erreur HTTP ${response.statusCode}.';
      try {
        final decoded = jsonDecode(response.body);
        if (decoded is Map) {
          final apiMessage = decoded['message']?.toString();
          if (apiMessage != null && apiMessage.trim().isNotEmpty) {
            message = apiMessage;
          }
        }
      } catch (_) {
        // Retain the status-based message when the server response is not JSON.
      }
      throw Exception(message);
    }
    return response;
  }

  Future<Map<String, dynamic>> getCampaignsPage({
    int page = 1,
    int perPage = 25,
    String? status,
    String? search,
    String? audience,
  }) async {
    final response = await _request(
      'GET',
      '/admin/notifications/campaigns',
      query: {
        'page': '$page',
        'per_page': '$perPage',
        if (status != null && status != 'all') 'status': status,
        if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
        if (audience != null && audience != 'all') 'audience': audience,
      },
    );
    return _asMap(response);
  }

  Future<List<AdminNotificationCampaignModel>> getCampaigns() async {
    final root = await getCampaignsPage(perPage: 50);
    final payload = root['data'];
    final items = payload is Map ? payload['data'] : payload;
    if (items is! List) {
      throw const FormatException('Format de liste de campagnes invalide.');
    }
    return items
        .whereType<Map>()
        .map(
          (item) => AdminNotificationCampaignModel.fromJson(
            Map<String, dynamic>.from(item),
          ),
        )
        .toList(growable: false);
  }

  Future<void> createDraft({
    required String name,
    required String title,
    required String body,
    required String audience,
  }) async {
    await _request(
      'POST',
      '/admin/notifications/campaigns',
      body: {
        'title': title,
        'name': name,
        'body': body,
        'audience': audience,
        'channels': const ['in_app'],
      },
    );
  }

  Future<void> updateDraft(
    int id, {
    required String name,
    required String title,
    required String body,
    required String audience,
  }) async {
    await _request(
      'PUT',
      '/admin/notifications/campaigns/$id',
      body: {
        'name': name,
        'title': title,
        'body': body,
        'audience': audience,
        'channels': const ['in_app'],
      },
    );
  }

  Future<Map<String, dynamic>> preview(int id) async {
    final response = await _request(
      'POST',
      '/admin/notifications/campaigns/$id/preview',
    );
    return _asMap(response);
  }

  Future<void> submitReview(int id) async {
    await _request('POST', '/admin/notifications/campaigns/$id/submit-review');
  }

  Future<void> rejectReview(int id, String reason) async {
    await _request(
      'POST',
      '/admin/notifications/campaigns/$id/reject-review',
      body: {'reason': reason},
    );
  }

  Future<void> approve(int id) async {
    await _request('POST', '/admin/notifications/campaigns/$id/approve');
  }

  Future<Map<String, dynamic>> getCampaignDetail(int id) async {
    final response = await _request(
      'GET',
      '/admin/notifications/campaigns/$id',
    );
    return _asMap(response);
  }

  Future<Map<String, dynamic>> getRecipients(
    int id, {
    int page = 1,
    int perPage = 25,
    String? status,
    String? channel,
    String? search,
  }) async {
    final response = await _request(
      'GET',
      '/admin/notifications/campaigns/$id/recipients',
      query: {
        'page': '$page',
        'per_page': '$perPage',
        if (status != null && status != 'all') 'status': status,
        if (channel != null && channel != 'all') 'channel': channel,
        if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
      },
    );
    return _asMap(response);
  }

  Future<Map<String, dynamic>> getStatistics(int id) async {
    final response = await _request(
      'GET',
      '/admin/notifications/campaigns/$id/statistics',
    );
    return _asMap(response);
  }

  Future<void> send(int id) async {
    await _request('POST', '/admin/notifications/campaigns/$id/send');
  }

  Future<void> schedule(int id, DateTime dateTime) async {
    await _request(
      'POST',
      '/admin/notifications/campaigns/$id/schedule',
      body: {'scheduled_at': dateTime.toIso8601String()},
    );
  }

  Future<void> retry(int id) async {
    await _request('POST', '/admin/notifications/campaigns/$id/retry');
  }

  Future<void> cancel(int id) async {
    await _request('POST', '/admin/notifications/campaigns/$id/cancel');
  }

  Map<String, dynamic> _asMap(http.Response response) {
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('Erreur HTTP ${response.statusCode}.');
    }
    final decoded = jsonDecode(response.body);
    if (decoded is Map<String, dynamic>) return decoded;
    if (decoded is Map) return Map<String, dynamic>.from(decoded);
    throw const FormatException('Format de réponse API invalide.');
  }
}
