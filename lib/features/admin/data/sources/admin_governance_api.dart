import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../../core/constants/api_constants.dart';
import '../../../../core/network/api_client.dart';

class AdminGovernanceApi {
  AdminGovernanceApi({ApiClient? apiClient})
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
    Map<String, dynamic>? body,
  }) async {
    final response = await _apiClient.sendAuthenticatedHttp(
      method: method,
      uri: _uri(path, query),
      body: body,
    );
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw _httpError(response);
    }
    return response;
  }

  Map<String, dynamic> _envelope(http.Response response) {
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw _httpError(response);
    }
    final decoded = jsonDecode(response.body);
    if (decoded is! Map) {
      throw const FormatException('Format de réponse API invalide.');
    }
    return Map<String, dynamic>.from(decoded);
  }

  Future<List<Map<String, dynamic>>> getManageablePermissions() async =>
      _listData(await _request('GET', '/admin/access/permissions'));

  Future<Map<String, dynamic>> getStaffRole() async =>
      _mapData(await _request('GET', '/admin/access/staff-role'));

  Future<void> updateStaffPermissions(
    List<String> permissionNames, {
    required int expectedVersion,
  }) async {
    await _request(
      'PUT',
      '/admin/access/staff-role/permissions',
      body: {
        'permission_names': permissionNames,
        'expected_version': expectedVersion,
      },
    );
  }

  Future<List<Map<String, dynamic>>> getAccessRoles() async =>
      _listData(await _request('GET', '/admin/access/roles'));

  Future<void> createAccessRole(Map<String, dynamic> data) async {
    await _request('POST', '/admin/access/roles', body: data);
  }

  Future<void> updateAccessRole(int id, Map<String, dynamic> data) async {
    await _request('PUT', '/admin/access/roles/$id', body: data);
  }

  Future<void> deleteAccessRole(int id) async {
    await _request('DELETE', '/admin/access/roles/$id');
  }

  Future<Map<String, dynamic>> getAdminStaff({
    String? search,
    int page = 1,
  }) async {
    return _mapData(
      await _request(
        'GET',
        '/admin/access/staff',
        query: {
          'page': page.toString(),
          'per_page': '50',
          if (search?.trim().isNotEmpty == true) 'search': search!.trim(),
        },
      ),
    );
  }

  Future<void> updateAdminStaffRoles(int userId, List<String> roleNames) async {
    await _request(
      'PUT',
      '/admin/access/staff/$userId/roles',
      body: {'role_names': roleNames},
    );
  }

  Future<Map<String, dynamic>> getAuditLogPage(
    String section, {
    Map<String, dynamic>? filters,
  }) async {
    if (section == 'technical') {
      throw ArgumentError.value(section, 'section', 'La vue technique n’est pas paginée.');
    }
    final query = filters?.map(
      (key, value) => MapEntry(key, value.toString()),
    );
    final root = _envelope(
      await _request('GET', '/admin/audit/$section', query: query),
    );
    final data = root['data'];
    if (data is! Map) {
      throw const FormatException('Format de pagination du journal invalide.');
    }
    final page = Map<String, dynamic>.from(data);
    return {
      'items': _list(page['data']),
      'current_page': (page['current_page'] as num?)?.toInt() ?? 1,
      'last_page': (page['last_page'] as num?)?.toInt() ?? 1,
      'total': (page['total'] as num?)?.toInt() ?? 0,
    };
  }

  Future<Map<String, dynamic>> getAuditLogDetail(int id) async =>
      _mapData(await _request('GET', '/admin/audit/logs/$id'));

  Future<List<Map<String, dynamic>>> getAuditLogs(
    String section, {
    Map<String, dynamic>? filters,
  }) async {
    final query = filters?.map(
      (key, value) => MapEntry(key, value.toString()),
    );
    final root = _envelope(
      await _request('GET', '/admin/audit/$section', query: query),
    );
    final data = root['data'];
    if (section == 'technical' && data is Map) {
      final jobs = data['failed_jobs'];
      return [
        if (jobs is List)
          ...jobs.whereType<Map>().map(
            (job) => {
              ...Map<String, dynamic>.from(job),
              'event_type': 'failed_job',
              'description': 'Échec d’un traitement en arrière-plan',
            },
          ),
        {
          'event_type': 'notification_delivery_failures',
          'description':
              'Échecs de livraison des notifications : ${data['notification_delivery_failures'] ?? 0}',
          'created_at': data['captured_at'],
        },
      ];
    }
    if (data is Map && data['data'] is List) {
      return _list(data['data']);
    }
    if (data is List) return _list(data);
    return const [];
  }

  Future<List<int>> exportAuditLogs({Map<String, dynamic>? filters}) async {
    final query = filters?.map((key, value) => MapEntry(key, value.toString()));
    final response = await _request('GET', '/admin/audit/logs/export', query: query);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw _httpError(response);
    }
    if (response.bodyBytes.isEmpty) {
      throw const FormatException('L’export ne contient aucune donnée.');
    }
    return response.bodyBytes;
  }

  Future<List<Map<String, dynamic>>> getLegalDocuments() async =>
      _listData(await _request('GET', '/admin/legal-documents'));

  Future<List<Map<String, dynamic>>> getLegalVersions(int id) async =>
      _listData(await _request('GET', '/admin/legal-documents/$id/versions'));

  Future<void> saveLegalDocument({
    int? id,
    required String title,
    required String slug,
    required String type,
    required String content,
    required String version,
  }) async {
    final payload = {
      'title': title,
      'slug': slug,
      'type': type,
      'content': content,
      'version': version,
    };
    await _request(
      id == null ? 'POST' : 'PUT',
      id == null ? '/admin/legal-documents' : '/admin/legal-documents/$id',
      body: payload,
    );
  }

  Future<void> publishLegalDocument(int id, {DateTime? effectiveAt}) async {
    await _request(
      'POST',
      '/admin/legal-documents/$id/publish',
      body: {
        if (effectiveAt != null) 'effective_at': effectiveAt.toIso8601String(),
      },
    );
  }

  Future<void> submitLegalDocumentForReview(int id) async {
    await _request('POST', '/admin/legal-documents/$id/submit-review');
  }

  Future<void> approveLegalDocument(int id) async {
    await _request('POST', '/admin/legal-documents/$id/approve');
  }

  Future<void> unpublishLegalDocument(int id) async {
    await _request('POST', '/admin/legal-documents/$id/unpublish');
  }

  Future<void> archiveLegalDocument(int id) async {
    await _request('DELETE', '/admin/legal-documents/$id');
  }

  Future<Map<String, dynamic>> getFaqsPage({
    String? search,
    int? categoryId,
    String? audience,
    String? status,
    int page = 1,
    int perPage = 25,
  }) async {
    final response = _envelope(await _request(
      'GET',
      '/admin/faqs',
      query: {
        'page': '$page',
        'per_page': '$perPage',
        if (search?.trim().isNotEmpty == true) 'search': search!.trim(),
        if (categoryId != null) 'category_id': '$categoryId',
        if (audience != null && audience.isNotEmpty) 'audience': audience,
        if (status != null && status.isNotEmpty) 'status': status,
      },
    ));
    final raw = response['data'];
    if (raw is! Map) throw const FormatException('Format de page FAQ invalide.');
    final data = raw['data'];
    if (data is! List) throw const FormatException('Format de liste FAQ invalide.');
    return {
      'items': _list(data),
      'current_page': (raw['current_page'] as num?)?.toInt() ?? page,
      'last_page': (raw['last_page'] as num?)?.toInt() ?? page,
      'total': (raw['total'] as num?)?.toInt() ?? data.length,
    };
  }

  Future<List<Map<String, dynamic>>> getFaqs() async =>
      _listData(await _request('GET', '/admin/faqs'));

  Future<List<Map<String, dynamic>>> getFaqCategories() async =>
      _listData(await _request('GET', '/admin/faq-categories'));

  Future<Map<String, dynamic>> getFaqStats() async =>
      _mapData(await _request('GET', '/admin/faqs/stats'));

  Future<void> reorderFaqCategories(List<Map<String, dynamic>> items) async {
    await _request(
      'PUT',
      '/admin/faq-categories/reorder',
      body: {'items': items},
    );
  }

  Future<void> saveFaq({
    int? id,
    required int categoryId,
    required String question,
    required String answer,
    required String audience,
  }) async {
    final payload = {
      'faq_category_id': categoryId,
      'question': question,
      'answer': answer,
      'audience': audience,
    };
    await _request(
      id == null ? 'POST' : 'PUT',
      id == null ? '/admin/faqs' : '/admin/faqs/$id',
      body: payload,
    );
  }

  Future<void> saveFaqCategory({
    int? id,
    required String name,
    required String slug,
    String? icon,
    String? description,
    int? sortOrder,
  }) async {
    final payload = {
      'name': name,
      'slug': slug,
      if (icon != null) 'icon': icon,
      if (description != null) 'description': description,
      if (sortOrder != null) 'sort_order': sortOrder,
    };
    await _request(
      id == null ? 'POST' : 'PUT',
      id == null ? '/admin/faq-categories' : '/admin/faq-categories/$id',
      body: payload,
    );
  }

  Future<void> setFaqPublished(int id, bool published) async {
    await _request(
      'POST',
      '/admin/faqs/$id/${published ? 'publish' : 'unpublish'}',
    );
  }

  Future<void> setFaqCategoryPublished(int id, bool published) async {
    await _request(
      'POST',
      '/admin/faq-categories/$id/${published ? 'publish' : 'unpublish'}',
    );
  }

  Future<void> archiveFaq(int id) async {
    await _request('DELETE', '/admin/faqs/$id');
  }

  Future<void> archiveFaqCategory(int id) async {
    await _request('DELETE', '/admin/faq-categories/$id');
  }

  List<Map<String, dynamic>> _listData(http.Response response) {
    final data = _envelope(response)['data'];
    return _list(data is Map && data.containsKey('data') ? data['data'] : data);
  }

  List<Map<String, dynamic>> _list(dynamic data) {
    if (data is! List) {
      throw const FormatException('Format de liste API invalide.');
    }
    return data
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList(growable: false);
  }

  Map<String, dynamic> _mapData(http.Response response) =>
      _map(_envelope(response)['data']);

  Map<String, dynamic> _map(dynamic value) {
    if (value is Map<String, dynamic>) return value;
    if (value is Map) return Map<String, dynamic>.from(value);
    throw const FormatException('Format de réponse API invalide.');
  }

  Exception _httpError(http.Response response) {
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map && decoded['message'] != null) {
        return Exception(decoded['message'].toString());
      }
    } catch (_) {
      // Le corps peut être un fichier binaire.
    }
    if (response.statusCode == 401) {
      return Exception('Non autorisé. Veuillez vous reconnecter.');
    }
    if (response.statusCode == 403) return Exception('Accès refusé.');
    if (response.statusCode == 404) return Exception('Ressource introuvable.');
    if (response.statusCode == 422) {
      return Exception('Données de formulaire invalides.');
    }
    if (response.statusCode >= 500) return Exception('Erreur serveur.');
    return Exception('Erreur HTTP ${response.statusCode}.');
  }
}
