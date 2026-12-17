// ============================================
// SERVICE API LÉGAL - VERSION PREMIUM
// ============================================
// Contient les requêtes HTTP pour les
// documents légaux. Design ShopPro.
// ============================================

import 'package:dio/dio.dart';
import '../../../../core/network/api_client.dart';
import '../models/legal_document_model.dart';

class LegalApi {
  final Dio _dio;

  LegalApi({Dio? dio}) : _dio = dio ?? ApiClient().dio;

  Future<Map<String, dynamic>> acceptDocument(
    int documentId, {
    String? context,
  }) async {
    final response = await _dio.post(
      '/legal/documents/$documentId/accept',
      data: context != null && context.isNotEmpty ? {'context': context} : null,
    );
    final envelope = response.data;
    if (response.statusCode == 200 &&
        envelope is Map &&
        envelope['success'] == true &&
        envelope['data'] is Map) {
      return _stringKeyedMap(envelope['data'] as Map);
    }
    throw Exception('Impossible d’enregistrer l’acceptation du document.');
  }

  // ============================================
  // DOCUMENTS LÉGAUX
  // ============================================

  /// Récupérer tous les documents légaux
  Future<List<LegalDocumentModel>> getLegalDocuments() async {
    try {
      final response = await _getDocumentEndpoint('/legal/documents');

      final payload = _responsePayload(response.data);
      if (response.statusCode != 200 || payload is! List) {
        throw const FormatException(
          'Réponse de la liste des documents légaux invalide.',
        );
      }

      return payload
          .whereType<Map>()
          .map(
            (document) =>
                LegalDocumentModel.fromJson(_stringKeyedMap(document)),
          )
          .toList(growable: false);
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  /// Récupérer un document par son slug
  Future<LegalDocumentModel?> getDocumentBySlug(String slug) async {
    try {
      final response = await _getDocumentEndpoint('/legal/documents/$slug');

      final payload = _responsePayload(response.data);
      if (response.statusCode == 200 && payload is Map) {
        return LegalDocumentModel.fromJson(_stringKeyedMap(payload));
      }

      return null;
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  /// Récupérer un document par son type
  Future<LegalDocumentModel?> getDocumentByType(String type) async {
    return _findDocumentByType(await getLegalDocuments(), type);
  }

  Future<Response<dynamic>> _getDocumentEndpoint(String path) async {
    try {
      return await _dio.get(path);
    } on DioException catch (error) {
      if (error.response?.statusCode != 404) rethrow;

      final legacyPath = path.replaceFirst(
        '/legal/documents',
        '/legal/document',
      );
      return _dio.get(legacyPath);
    }
  }

  dynamic _responsePayload(dynamic responseData) {
    if (responseData is! Map) return null;

    final envelope = _stringKeyedMap(responseData);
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

  /// Récupérer les conditions d'utilisation
  Future<LegalDocumentModel?> getTermsConditions() async {
    return await getDocumentByType('terms_conditions');
  }

  /// Récupérer la politique de confidentialité
  Future<LegalDocumentModel?> getPrivacyPolicy() async {
    return await getDocumentByType('privacy_policy');
  }

  /// Récupérer la politique de remboursement
  Future<LegalDocumentModel?> getRefundPolicy() async {
    return await getDocumentByType('refund_policy');
  }

  /// Récupérer la politique de livraison
  Future<LegalDocumentModel?> getShippingPolicy() async {
    return await getDocumentByType('shipping_policy');
  }

  /// Récupérer la page À propos
  Future<LegalDocumentModel?> getAbout() async {
    return await getDocumentByType('about');
  }

  // ============================================
  // GESTION DES ERREURS
  // ============================================

  Exception _handleError(DioException e) {
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.sendTimeout:
        return Exception(
          'Connexion lente. Vérifiez votre réseau et réessayez.',
        );

      case DioExceptionType.connectionError:
        return Exception('Impossible de se connecter au serveur.');

      case DioExceptionType.badResponse:
        final statusCode = e.response?.statusCode;
        final data = e.response?.data;

        if (data is Map<String, dynamic> && data['message'] != null) {
          return Exception(data['message'].toString());
        }

        if (statusCode == 404) {
          return Exception('Document introuvable.');
        }

        return Exception('Erreur ${statusCode ?? 'inconnue'}.');

      default:
        return Exception('Une erreur est survenue. Veuillez réessayer.');
    }
  }
}
