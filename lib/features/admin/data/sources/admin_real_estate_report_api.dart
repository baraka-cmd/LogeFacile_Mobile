import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../../../../core/constants/api_constants.dart';
import '../../../../core/services/token_service.dart';

class AdminRealEstateReportApi {
  final TokenService _tokens = TokenService();

  Future<Map<String, dynamic>> getReport({
    required String report,
    String period = '30d',
    String? from,
    String? to,
    String? timezone,
    String? groupBy,
    Map<String, String> filters = const {},
    int page = 1,
    int perPage = 25,
  }) async {
    const supported = {
      'overview',
      'users',
      'listings',
      'visits',
      'reviews',
      'support',
    };
    if (!supported.contains(report)) {
      throw ArgumentError.value(
        report,
        'report',
        'Rapport immobilier non pris en charge.',
      );
    }

    final query = <String, String>{
      'report': report,
      'period': period,
      'page': page.toString(),
      'per_page': perPage.toString(),
      if (timezone != null && timezone.isNotEmpty) 'timezone': timezone,
      ...filters,
    };
    if (from != null) query['from'] = from;
    if (to != null) query['to'] = to;
    if (groupBy != null) query['group_by'] = groupBy;
    // Laravel exposes one property analytics endpoint. The old per-domain
    // /admin/reports/{report} paths do not exist and return 404.
    final uri = Uri.parse(
      '${ApiConstants.baseUrl}/admin/reports/properties',
    ).replace(queryParameters: query);
    final authorization = await _tokens.getAuthorizationHeader();
    final headers = <String, String>{'Accept': 'application/json'};
    if (authorization != null) headers['Authorization'] = authorization;
    final response = await http.get(uri, headers: headers);

    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Réponse API de rapport invalide.');
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(
        decoded['message']?.toString() ?? 'Impossible de charger le rapport.',
      );
    }
    if (decoded['success'] != true || decoded['data'] is! Map) {
      throw const FormatException('Le contenu du rapport est invalide.');
    }
    final raw = Map<String, dynamic>.from(decoded['data'] as Map);
    final summary = raw['summary'] is Map
        ? Map<String, dynamic>.from(raw['summary'] as Map)
        : <String, dynamic>{};
    final datasets = <String, dynamic>{
      'users': {
        'new_owners': summary['new_owners'] ?? 0,
        'new_tenants': summary['new_tenants'] ?? 0,
      },
      'listings': {
        for (final key in summary.keys.where(
          (key) => key.toString().contains('listing'),
        ))
          key: summary[key],
        'by_moderation_status':
            raw['listings_by_moderation_status'] ?? const {},
      },
      'visits': {
        for (final key in summary.keys.where(
          (key) => key.toString().startsWith('visits_'),
        ))
          key: summary[key],
        'by_status': raw['visits_by_status'] ?? const {},
      },
      'reviews': {
        for (final key in summary.keys.where(
          (key) =>
              key.toString().contains('review') ||
              key.toString().contains('rating'),
        ))
          key: summary[key],
        'by_rating': raw['published_reviews_by_rating'] ?? const {},
      },
      'support': {
        for (final key in summary.keys.where(
          (key) => key.toString().startsWith('support_'),
        ))
          key: summary[key],
        'by_status': raw['support_by_status'] ?? const {},
      },
    };
    if (report == 'overview') {
      return {
        'reports':
            raw['reports'] ??
            {
              'summary': summary,
              'listings_by_moderation_status':
                  raw['listings_by_moderation_status'] ?? const {},
              'visits_by_status': raw['visits_by_status'] ?? const {},
              'support_by_status': raw['support_by_status'] ?? const {},
              'published_reviews_by_rating':
                  raw['published_reviews_by_rating'] ?? const {},
            },
      };
    }
    return {
      ...raw,
      'summary': summary.isEmpty
          ? (datasets[report] ?? const <String, dynamic>{})
          : summary,
      'period': decoded['period'],
      'generated_at': (decoded['meta'] as Map?)?['generated_at'],
    };
  }

  Future<Uint8List> exportReport({
    required String report,
    required String format,
    String period = '30d',
    String? timezone,
    String? from,
    String? to,
    Map<String, String> filters = const {},
  }) async {
    const supportedReports = {
      'users',
      'listings',
      'visits',
      'reviews',
      'support',
    };
    const supportedFormats = {'csv'};
    if (!supportedReports.contains(report) ||
        !supportedFormats.contains(format)) {
      throw ArgumentError('Format ou domaine de rapport non pris en charge.');
    }

    final query = <String, String>{
      'report': report,
      'period': period,
      'format': format,
      if (timezone != null && timezone.isNotEmpty) 'timezone': timezone,
      ...filters,
    };
    if (from != null) query['from'] = from;
    if (to != null) query['to'] = to;
    final uri = Uri.parse(
      '${ApiConstants.baseUrl}/admin/reports/properties/export',
    ).replace(queryParameters: query);
    final authorization = await _tokens.getAuthorizationHeader();
    final headers = <String, String>{'Accept': 'text/csv'};
    if (authorization != null) headers['Authorization'] = authorization;
    final response = await http.get(uri, headers: headers);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(
        'Échec de génération de l’export (HTTP ${response.statusCode}).',
      );
    }
    return response.bodyBytes;
  }
}
