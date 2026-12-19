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
    const supported = {'overview', 'users', 'listings', 'visits', 'reviews', 'support'};
    if (!supported.contains(report)) {
      throw ArgumentError.value(report, 'report', 'Rapport immobilier non pris en charge.');
    }

    final query = <String, String>{
      'period': period,
      'page': page.toString(),
      'per_page': perPage.toString(),
      if (from != null) 'from': from,
      if (to != null) 'to': to,
      if (timezone != null && timezone.isNotEmpty) 'timezone': timezone,
      if (groupBy != null) 'group_by': groupBy,
      ...filters,
    };
    final uri = Uri.parse('${ApiConstants.baseUrl}/admin/reports/$report')
        .replace(queryParameters: query);
    final authorization = await _tokens.getAuthorizationHeader();
    final response = await http.get(uri, headers: {
      'Accept': 'application/json',
      if (authorization != null) 'Authorization': authorization,
    });

    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Réponse API de rapport invalide.');
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(decoded['message']?.toString() ?? 'Impossible de charger le rapport.');
    }
    if (decoded['success'] != true || decoded['data'] is! Map) {
      throw const FormatException('Le contenu du rapport est invalide.');
    }
    return Map<String, dynamic>.from(decoded['data'] as Map);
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
    const supportedReports = {'users', 'listings', 'visits', 'reviews', 'support'};
    const supportedFormats = {'csv', 'xlsx', 'pdf'};
    if (!supportedReports.contains(report) || !supportedFormats.contains(format)) {
      throw ArgumentError('Format ou domaine de rapport non pris en charge.');
    }

    final query = <String, String>{
      'period': period,
      'format': format,
      if (from != null) 'from': from,
      if (to != null) 'to': to,
      if (timezone != null && timezone.isNotEmpty) 'timezone': timezone,
      ...filters,
    };
    final uri = Uri.parse('${ApiConstants.baseUrl}/admin/reports/$report/export')
        .replace(queryParameters: query);
    final authorization = await _tokens.getAuthorizationHeader();
    final response = await http.get(uri, headers: {
      'Accept': format == 'pdf'
          ? 'application/pdf'
          : format == 'xlsx'
              ? 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet'
              : 'text/csv',
      if (authorization != null) 'Authorization': authorization,
    });
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('Échec de génération de l’export (HTTP ${response.statusCode}).');
    }
    return response.bodyBytes;
  }
}
