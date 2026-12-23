import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../../../core/constants/api_constants.dart';
import '../../../../../core/network/api_client.dart';
import '../models/legal_document_model.dart';

class LegalApi {
  LegalApi({ApiClient? apiClient, http.Client? client, String? baseUrl})
    : _apiClient = apiClient ?? ApiClient(),
      _client = client,
      _baseUrl = baseUrl ?? ApiConstants.baseUrl;

  final ApiClient _apiClient;
  final http.Client? _client;
  final String _baseUrl;

  Future<Map<String, dynamic>> acceptDocument(
    int documentId, {
    String? context,
  }) async {
    final response = await _request(
      'POST',
      '/legal/documents/$documentId/accept',
      body: context != null && context.isNotEmpty ? {'context': context} : null,
    );
    final envelope = _decodeEnvelope(response.body);
    if (response.statusCode == 200 &&
        envelope['success'] == true &&
        envelope['data'] is Map) {
      return _stringKeyedMap(envelope['data'] as Map);
    }
    throw Exception('Impossible d’enregistrer l’acceptation du document.');
  }

  Future<List<LegalDocumentModel>> getLegalDocuments() async {
    final response = await _getDocumentEndpoint('/legal/documents');
    final payload = _responsePayload(response.body);
    if (response.statusCode != 200 || payload is! List) {
      throw _handleHttpError(response.statusCode, response.body);
    }

    return payload
        .whereType<Map>()
        .map(
          (document) => LegalDocumentModel.fromJson(_stringKeyedMap(document)),
        )
        .toList(growable: false);
  }

  Future<LegalDocumentModel?> getDocumentBySlug(String slug) async {
    final encodedSlug = Uri.encodeComponent(slug);
    final response = await _getDocumentEndpoint(
      '/legal/documents/$encodedSlug',
    );
    final payload = _responsePayload(response.body);
    if (response.statusCode == 200 && payload is Map) {
      return LegalDocumentModel.fromJson(_stringKeyedMap(payload));
    }
    if (response.statusCode == 404) return null;
    throw _handleHttpError(response.statusCode, response.body);
  }

  Future<LegalDocumentModel?> getDocumentByType(String type) async {
    return _findDocumentByType(await getLegalDocuments(), type);
  }

  Future<http.Response> _getDocumentEndpoint(String path) async {
    final response = await _request('GET', path);
    if (response.statusCode != 404) return response;

    final legacyPath = path.replaceFirst(
      '/legal/documents',
      '/legal/document',
    );
    return _request('GET', legacyPath);
  }

  Future<http.Response> _request(
    String method,
    String path, {
    Object? body,
  }) async {
    final uri = Uri.parse('$_baseUrl$path');
    if (_client == null) {
      return _apiClient.sendAuthenticatedHttp(
        method: method,
        uri: uri,
        body: body,
      );
    }

    final request = http.Request(method, uri)
      ..headers['Accept'] = 'application/json';
    if (body != null) {
      request.headers['Content-Type'] = 'application/json';
      request.body = jsonEncode(body);
    }
    final streamed = await _client.send(request);
    return http.Response.fromStream(streamed);
  }

  Map<String, dynamic> _decodeEnvelope(String body) {
    final decoded = jsonDecode(body);
    if (decoded is! Map) {
      throw const FormatException('Réponse API légale invalide.');
    }
    return _stringKeyedMap(decoded);
  }

  dynamic _responsePayload(String body) {
    final envelope = _decodeEnvelope(body);
    if (envelope['success'] != true) return null;

    dynamic payload = envelope['data'];
    while (payload is Map && payload.containsKey('data')) {
      payload = payload['data'];
    }
    return payload;
  }

  Map<String, dynamic> _stringKeyedMap(Map<dynamic, dynamic> value) {
    return value.map((key, value) => MapEntry(key.toString(), value));
  }

  LegalDocumentModel? _findDocumentByType(
    List<LegalDocumentModel> documents,
    String type,
  ) {
    for (final document in documents) {
      if (document.type == type) return document;
    }
    return null;
  }

  Future<LegalDocumentModel?> getTermsConditions() =>
      getDocumentByType('terms_conditions');

  Future<LegalDocumentModel?> getPrivacyPolicy() =>
      getDocumentByType('privacy_policy');

  Future<LegalDocumentModel?> getRefundPolicy() =>
      getDocumentByType('refund_policy');

  Future<LegalDocumentModel?> getShippingPolicy() =>
      getDocumentByType('shipping_policy');

  Future<LegalDocumentModel?> getAbout() => getDocumentByType('about');

  Exception _handleHttpError(int statusCode, String body) {
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map && decoded['message'] != null) {
        return Exception(decoded['message'].toString());
      }
    } catch (_) {
      // La réponse n'est pas nécessairement du JSON.
    }

    if (statusCode == 404) return Exception('Document introuvable.');
    if (statusCode >= 500) {
      return Exception('Le serveur rencontre un problème. Réessayez plus tard.');
    }
    return Exception('Erreur HTTP $statusCode lors du chargement du document.');
  }
}
