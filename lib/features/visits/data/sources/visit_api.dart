import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../../core/constants/api_constants.dart';
import '../../../../core/network/api_client.dart';
import '../models/visit_model.dart';
import '../../domain/entities/visit.dart';

class VisitApi {
  VisitApi({http.Client? client, ApiClient? authClient})
      : _client = client ?? http.Client(),
        _authClient = authClient ?? ApiClient();

  final http.Client _client;
  final ApiClient _authClient;

  String _basePath(bool ownerMode) => ownerMode ? '/owner/visits' : '/me/visits';

  Future<VisitPage> getVisits({
    required bool ownerMode,
    int? listingId,
    int page = 1,
    int perPage = 20,
    String? search,
    String? category,
  }) async {
    final query = <String, String>{
      'page': '$page',
      'per_page': '$perPage',
      if (listingId != null) 'listing_id': '$listingId',
      if (search != null && search.trim().isNotEmpty) 'q': search.trim(),
      if (category != null && category != 'all') 'category': category,
    };
    final payload = await _request('GET', _basePath(ownerMode), query: query);
    final data = payload['data'];
    if (data is! List) {
      throw Exception('Le serveur n’a pas retourné la liste des visites.');
    }
    final pagination = _asMap(payload['pagination']);
    final summary = _asMap(payload['summary']);
    return VisitPage(
      visits: data.whereType<Map>()
          .map((item) => VisitModel.fromJson(Map<String, dynamic>.from(item)))
          .toList(growable: false),
      total: _asInt(pagination['total'], fallback: data.length),
      currentPage: _asInt(pagination['current_page'], fallback: page),
      lastPage: _asInt(pagination['last_page'], fallback: page),
      perPage: _asInt(pagination['per_page'], fallback: perPage),
      hasMore: pagination['has_more'] == true,
      summary: summary.map((key, value) => MapEntry(key, _asInt(value))),
    );
  }

  Future<VisitModel> getVisit({required int id, required bool ownerMode}) async {
    final payload = await _request('GET', '${_basePath(ownerMode)}/$id');
    return _visitFromPayload(payload);
  }

  Future<VisitModel> requestVisit({
    required int listingId,
    required DateTime requestedFor,
    String? message,
  }) async {
    final payload = await _request('POST', '/me/visits', body: {
      'listing_id': listingId,
      'requested_for': requestedFor.toUtc().toIso8601String(),
      if (message != null && message.trim().isNotEmpty) 'message': message.trim(),
    });
    return _visitFromPayload(payload);
  }

  Future<VisitModel> acceptVisit(int id) =>
      _post('/owner/visits/$id/accept');

  Future<VisitModel> rejectVisit(int id, {String? reason}) =>
      _post('/owner/visits/$id/reject', data: {'reason': reason});

  Future<VisitModel> confirmVisit({required int id, required bool ownerMode}) =>
      _post('${_basePath(ownerMode)}/$id/confirm');

  Future<VisitModel> declineProposal({
    required int id,
    required bool ownerMode,
    String? reason,
  }) => _post('${_basePath(ownerMode)}/$id/decline-proposal', data: {
    if (reason != null && reason.trim().isNotEmpty) 'reason': reason.trim(),
  });

  Future<VisitModel> proposeTime({
    required int id,
    required bool ownerMode,
    required DateTime proposedFor,
    String? reason,
  }) => _post('${_basePath(ownerMode)}/$id/propose-time', data: {
    'proposed_for': proposedFor.toUtc().toIso8601String(),
    if (reason != null && reason.trim().isNotEmpty) 'reason': reason.trim(),
  });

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
            if (reason?.trim().isNotEmpty == true) 'reason': reason!.trim(),
          }
        : null,
  );

  Future<VisitModel> _post(String path, {Object? data}) async {
    final payload = await _request('POST', path, body: data);
    return _visitFromPayload(payload);
  }

  Future<Map<String, dynamic>> _request(
    String method,
    String path, {
    Map<String, String>? query,
    Object? body,
  }) async {
    Future<http.Response> send() async {
      final authHeader = await _authClient.getAuthorizationHeader();
      final headers = <String, String>{
        'Accept': 'application/json',
        'Content-Type': 'application/json',
        if (authHeader != null) 'Authorization': authHeader,
      };
      final uri = Uri.parse('${ApiConstants.baseUrl}$path').replace(queryParameters: query);
      final requestBody = body == null ? null : jsonEncode(body);
      return switch (method) {
        'GET' => _client.get(uri, headers: headers).timeout(const Duration(seconds: 30)),
        'POST' => _client.post(uri, headers: headers, body: requestBody).timeout(const Duration(seconds: 30)),
        _ => throw UnsupportedError('Méthode HTTP non prise en charge.'),
      };
    }

    try {
      var response = await send();
      if (response.statusCode == 401) {
        final refreshed = await _authClient.refreshAuthentication();
        if (refreshed) {
          response = await send();
        }
      }
      final decoded = response.body.isEmpty
          ? <String, dynamic>{}
          : jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) {
        throw Exception('Réponse serveur invalide.');
      }
      if (response.statusCode < 200 || response.statusCode >= 300 ||
          decoded['success'] != true) {
        throw Exception(_errorMessage(decoded));
      }
      return decoded;
    } on http.ClientException {
      throw Exception('Connexion au serveur impossible. Vérifiez votre réseau.');
    } on FormatException {
      throw Exception('Le serveur a retourné une réponse illisible.');
    }
  }

  VisitModel _visitFromPayload(Map<String, dynamic> payload) {
    final data = payload['data'];
    if (data is! Map) {
      throw Exception('Le serveur n’a pas retourné la visite.');
    }
    return VisitModel.fromJson(Map<String, dynamic>.from(data));
  }

  String _errorMessage(Map<String, dynamic> payload) {
    final message = payload['message']?.toString();
    if (message != null && message.trim().isNotEmpty) return message;
    final errors = _asMap(payload['errors']);
    if (errors.isNotEmpty) {
      final first = errors.values.first;
      if (first is List && first.isNotEmpty) return first.first.toString();
    }
    return 'Impossible de communiquer avec le serveur.';
  }

  static Map<String, dynamic> _asMap(Object? value) {
    if (value is Map<String, dynamic>) return value;
    if (value is Map) return Map<String, dynamic>.from(value);
    return const {};
  }

  static int _asInt(Object? value, {int fallback = 0}) =>
      value is num ? value.toInt() : fallback;
}
