import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../../core/constants/api_constants.dart';
import '../../../../core/network/api_client.dart';

class AdminSettingApi {
  AdminSettingApi({ApiClient? apiClient})
    : _apiClient = apiClient ?? ApiClient();

  final ApiClient _apiClient;

  Future<Map<String, dynamic>> getSettings({
    String? group,
    bool? isPublic,
    bool? isActive,
  }) {
    return _request(
      'GET',
      '/admin/settings',
      query: {
        if (group != null && group.isNotEmpty) 'group': group,
        if (isPublic != null) 'is_public': '$isPublic',
        if (isActive != null) 'is_active': '$isActive',
      },
    );
  }

  Future<Map<String, dynamic>> getGroupedSettings() =>
      _request('GET', '/admin/settings/grouped');

  Future<Map<String, dynamic>> getSettingByKey(String key) =>
      _request('GET', '/admin/settings/${Uri.encodeComponent(key)}');

  Future<Map<String, dynamic>> getSettingHistory(String key) =>
      _request('GET', '/admin/settings/${Uri.encodeComponent(key)}/history');

  Future<Map<String, dynamic>> getSettingsByGroup(String group) =>
      _request('GET', '/admin/settings/group/${Uri.encodeComponent(group)}');

  Future<Map<String, dynamic>> getPublicSettings() =>
      _request('GET', '/admin/settings/public');

  Future<Map<String, dynamic>> updateSetting(
    String key,
    String value, {
    DateTime? effectiveAt,
    String? reason,
    DateTime? expectedUpdatedAt,
    int? expectedVersion,
  }) {
    return _request(
      'PUT',
      '/admin/settings/${Uri.encodeComponent(key)}',
      body: {
        'value': value,
        if (reason != null && reason.trim().isNotEmpty) 'reason': reason.trim(),
        if (expectedUpdatedAt != null) 'expected_updated_at': expectedUpdatedAt.toIso8601String(),
        if (expectedVersion != null) 'expected_version': expectedVersion,
        if (effectiveAt != null)
          'effective_at': effectiveAt.toIso8601String(),
      },
    );
  }

  Future<Map<String, dynamic>> uploadLogo(
    String filePath, {
    String? reason,
    DateTime? expectedUpdatedAt,
    int? expectedVersion,
  }) async {
    final response = await _apiClient.sendAuthenticatedMultipart(
      buildRequest: (headers) async {
        final request = http.MultipartRequest(
          'POST',
          Uri.parse('${ApiConstants.baseUrl}/admin/settings/logo'),
        );
        request.headers.addAll(headers);
        if (reason != null && reason.trim().isNotEmpty) {
          request.fields['reason'] = reason.trim();
        }
        if (expectedUpdatedAt != null) {
          request.fields['expected_updated_at'] = expectedUpdatedAt.toIso8601String();
        }
        if (expectedVersion != null) {
          request.fields['expected_version'] = expectedVersion.toString();
        }
        request.files.add(await http.MultipartFile.fromPath('logo', filePath));
        return request;
      },
    );
    return _parseResponse(response);
  }

  Future<Map<String, dynamic>> bulkUpdateSettings(
    List<Map<String, dynamic>> settings,
  ) {
    return _request(
      'PUT',
      '/admin/settings/bulk-update',
      body: {'settings': settings},
    );
  }

  Future<Map<String, dynamic>> updateGroupSettings(
    String group,
    List<Map<String, dynamic>> settings,
  ) {
    return _request(
      'PUT',
      '/admin/settings/group/${Uri.encodeComponent(group)}',
      body: {'settings': settings},
    );
  }

  Future<Map<String, dynamic>> createSetting(Map<String, dynamic> data) =>
      _request('POST', '/admin/settings', body: data);

  Future<Map<String, dynamic>> deleteSetting(String key) =>
      _request('DELETE', '/admin/settings/${Uri.encodeComponent(key)}');

  Future<Map<String, dynamic>> activateSetting(
    String key, {
    required int expectedVersion,
    required String expectedUpdatedAt,
    String? reason,
  }) => _request(
    'POST',
    '/admin/settings/${Uri.encodeComponent(key)}/activate',
    body: {
      'expected_version': expectedVersion,
      'expected_updated_at': expectedUpdatedAt,
      if (reason != null) 'reason': reason,
    },
  );

  Future<Map<String, dynamic>> deactivateSetting(
    String key, {
    required int expectedVersion,
    required String expectedUpdatedAt,
    String? reason,
  }) => _request(
    'POST',
    '/admin/settings/${Uri.encodeComponent(key)}/deactivate',
    body: {
      'expected_version': expectedVersion,
      'expected_updated_at': expectedUpdatedAt,
      if (reason != null) 'reason': reason,
    },
  );

  Future<Map<String, dynamic>> keyExists(String key) =>
      _request(
        'GET',
        '/admin/settings/check-key/${Uri.encodeComponent(key)}',
      );

  Future<Map<String, dynamic>> getTotalSettingsCount() =>
      _request('GET', '/admin/settings/stats/count');

  Future<Map<String, dynamic>> getSettingsCountByGroup() =>
      _request('GET', '/admin/settings/stats/by-group');

  Future<Map<String, dynamic>> refreshCache() =>
      _request('POST', '/admin/settings/cache/refresh');

  Future<Map<String, dynamic>> clearCache() =>
      _request('POST', '/admin/settings/cache/clear');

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
      throw Exception('Réponse API des paramètres invalide.');
    }
    if (decoded is! Map) {
      throw Exception('Réponse API des paramètres invalide.');
    }
    final data = Map<String, dynamic>.from(decoded);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      final message = data['message']?.toString();
      final errors = data['errors'];
      if (response.statusCode == 401) {
        throw Exception('Non autorisé. Veuillez vous reconnecter.');
      }
      if (response.statusCode == 403) throw Exception('Accès refusé.');
      if (response.statusCode == 404) throw Exception('Paramètre introuvable.');
      if (response.statusCode == 409) {
        throw Exception(message ?? 'Ce paramètre a été modifié. Rechargez les données.');
      }
      if (response.statusCode == 422) {
        throw Exception(
          message ?? 'Erreur de validation: ${errors ?? 'données invalides'}.',
        );
      }
      if (response.statusCode >= 500) throw Exception('Erreur serveur.');
      throw Exception(message ?? 'Erreur HTTP ${response.statusCode}.');
    }
    return data;
  }
}
