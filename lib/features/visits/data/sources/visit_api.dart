import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../../core/constants/api_constants.dart';
import '../../../../core/services/token_service.dart';
import '../../domain/entities/visit_page.dart';
import '../../domain/entities/visit_listing_option.dart';
import '../models/visit_model.dart';

class VisitApi {
  VisitApi({http.Client? client, TokenService? tokenService})
    : _client = client ?? http.Client(),
      _tokens = tokenService ?? TokenService();

  final http.Client _client;
  final TokenService _tokens;

  String _basePath(bool ownerMode) =>
      ownerMode ? '/owner/visits' : '/me/visits';

  Future<VisitPage> getVisits({
    required bool ownerMode,
    int page = 1,
    int perPage = 20,
    int? listingId,
    String? status,
    String? search,
    String? period,
    String? sort,
  }) async {
    final response = await _request(
      method: 'GET',
      path: _basePath(ownerMode),
      query: {
        'page': '$page',
        'per_page': '$perPage',
        if (listingId != null) 'listing_id': '$listingId',
        if (status != null && status.isNotEmpty) 'status': status,
        if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
        if (period != null && period.isNotEmpty) 'period': period,
        if (sort != null && sort.isNotEmpty) 'sort': sort,
      },
    );
    final body = _decode(response);
    final data = body['data'];
    if (data is! List) {
      throw const FormatException('La liste des visites est invalide.');
    }
    final pagination = _asMap(body['pagination']);
    final counts = _asMap(body['counts']);
    final statusCounts = _asMap(counts['statuses']);

    return VisitPage(
      visits: data
          .whereType<Map>()
          .map((json) => VisitModel.fromJson(Map<String, dynamic>.from(json)))
          .toList(growable: false),
      currentPage: _asInt(pagination['current_page'], page),
      lastPage: _asInt(pagination['last_page'], page),
      hasMore: pagination['has_more'] == true,
      total: _asInt(pagination['total'], data.length),
      counts: {
        for (final key in ['action_required', 'proposals_received', 'confirmed', 'today', 'upcoming', 'completed'])
          key: _asInt(counts[key], 0),
      },
      statusCounts: {
        for (final entry in statusCounts.entries)
          entry.key: _asInt(entry.value, 0),
      },
    );
  }

  Future<List<VisitListingOption>> getOwnerListings() async {
    final response = await _request(
      method: 'GET',
      path: '/owner/listings',
      query: const {
        'filter': 'all',
        'per_page': '50',
        'sort': 'recent',
      },
    );
    final data = _decode(response)['data'];
    if (data is! List) {
      throw const FormatException('La liste des logements du propriétaire est invalide.');
    }
    return data.whereType<Map>().map((item) {
      final json = Map<String, dynamic>.from(item);
      return VisitListingOption(
        id: _asInt(json['id'], 0),
        title: json['title']?.toString() ?? 'Logement sans titre',
      );
    }).where((listing) => listing.id > 0).toList(growable: false);
  }

  Future<VisitModel> getVisit({
    required int id,
    required bool ownerMode,
  }) async {
    final body = _decode(
      await _request(method: 'GET', path: '${_basePath(ownerMode)}/$id'),
    );
    return _visitFromBody(body);
  }

  Future<VisitModel> requestVisit({
    required int listingId,
    required DateTime requestedFor,
    String? message,
  }) async {
    final body = _decode(
      await _request(
        method: 'POST',
        path: '/me/visits',
        data: {
          'listing_id': listingId,
          'requested_for': requestedFor.toUtc().toIso8601String(),
          if (message != null && message.trim().isNotEmpty) 'message': message.trim(),
        },
      ),
    );
    return _visitFromBody(body);
  }

  Future<VisitModel> acceptVisit(int id) =>
      _post('/owner/visits/$id/accept');

  Future<VisitModel> rejectVisit(int id, {String? reason}) =>
      _post('/owner/visits/$id/reject', data: {'reason': reason});

  Future<VisitModel> confirmVisit({required int id, required bool ownerMode}) =>
      _post('${_basePath(ownerMode)}/$id/confirm');

  Future<VisitModel> proposeTime({
    required int id,
    required bool ownerMode,
    required DateTime proposedFor,
    String? reason,
  }) => _post(
    '${_basePath(ownerMode)}/$id/propose-time',
    data: {
      'proposed_for': proposedFor.toUtc().toIso8601String(),
      if (reason != null && reason.trim().isNotEmpty) 'reason': reason.trim(),
    },
  );

  Future<VisitModel> cancelVisit({
    required int id,
    required bool ownerMode,
    String? reason,
  }) => _post('${_basePath(ownerMode)}/$id/cancel', data: {'reason': reason});

  Future<VisitModel> completeVisit(
    int id, {
    required bool noShow,
    String? noShowBy,
    String? reason,
  }) => _post(
    '/owner/visits/$id/${noShow ? 'no-show' : 'complete'}',
    data: noShow
        ? {
            'no_show_by': noShowBy ?? 'unknown',
            if (reason != null && reason.trim().isNotEmpty) 'reason': reason.trim(),
          }
        : null,
  );

  Future<VisitModel> _post(String path, {Object? data}) async {
    final body = _decode(
      await _request(method: 'POST', path: path, data: data),
    );
    return _visitFromBody(body);
  }

  Future<http.Response> _request({
    required String method,
    required String path,
    Map<String, String>? query,
    Object? data,
  }) async {
    final authorization = await _tokens.getAuthorizationHeader();
    final headers = <String, String>{
      'Accept': 'application/json',
      'Content-Type': 'application/json',
      if (authorization != null) 'Authorization': authorization,
    };
    final normalizedPath = path.startsWith('/') ? path : '/$path';
    final uri = Uri.parse('${ApiConstants.baseUrl}$normalizedPath')
        .replace(queryParameters: query);

    try {
      switch (method) {
        case 'POST':
          return await _client.post(uri, headers: headers, body: jsonEncode(data ?? {}));
        case 'PUT':
          return await _client.put(uri, headers: headers, body: jsonEncode(data ?? {}));
        case 'PATCH':
          return await _client.patch(uri, headers: headers, body: jsonEncode(data ?? {}));
        case 'DELETE':
          return await _client.delete(uri, headers: headers);
        default:
          return await _client.get(uri, headers: headers);
      }
    } on http.ClientException {
      throw Exception('Impossible de se connecter au serveur. Vérifiez votre connexion.');
    }
  }

  Map<String, dynamic> _decode(http.Response response) {
    final dynamic decoded;
    try {
      decoded = response.body.isEmpty ? <String, dynamic>{} : jsonDecode(response.body);
    } on FormatException {
      throw const FormatException('Réponse invalide du serveur.');
    }
    if (decoded is! Map) {
      throw const FormatException('Réponse invalide du serveur.');
    }
    final body = Map<String, dynamic>.from(decoded);
    if (response.statusCode < 200 || response.statusCode >= 300 || body['success'] == false) {
      final errors = body['errors'];
      if (errors is Map && errors.isNotEmpty) {
        final first = errors.values.first;
        if (first is List && first.isNotEmpty) {
          throw Exception(first.first.toString());
        }
      }
      throw Exception(body['message']?.toString() ?? 'Erreur du serveur.');
    }
    return body;
  }

  VisitModel _visitFromBody(Map<String, dynamic> body) {
    final data = body['data'];
    if (data is! Map) {
      throw const FormatException('Le serveur n’a pas retourné la visite.');
    }
    return VisitModel.fromJson(Map<String, dynamic>.from(data));
  }

  Map<String, dynamic> _asMap(Object? value) {
    if (value is Map<String, dynamic>) return value;
    if (value is Map) return Map<String, dynamic>.from(value);
    return const {};
  }

  int _asInt(Object? value, int fallback) =>
      value is num ? value.toInt() : int.tryParse(value?.toString() ?? '') ?? fallback;
}
