// ============================================
// IMPLÉMENTATION DU REPOSITORY LÉGAL - PREMIUM
// ============================================
// Gère la logique métier avec API et cache local.
// Design ShopPro.
// ============================================

import '../../domain/entities/legal_document.dart';
import '../../domain/repositories/legal_repository.dart';
import '../models/legal_document_model.dart';
import '../sources/legal_api.dart';
import '../sources/legal_local_data_source.dart';

class LegalRepositoryImpl implements LegalRepository {
  final LegalApi _legalApi;
  final LegalLocalDataSource _localDataSource;

  LegalRepositoryImpl({
    LegalApi? legalApi,
    LegalLocalDataSource? localDataSource,
  }) : _legalApi = legalApi ?? LegalApi(),
       _localDataSource = localDataSource ?? LegalLocalDataSource();

  @override
  Future<Map<String, dynamic>> acceptDocument(
    int documentId, {
    String? context,
  }) {
    return _legalApi.acceptDocument(documentId, context: context);
  }

  // ============================================
  // DOCUMENTS LÉGAUX
  // ============================================

  @override
  Future<List<LegalDocument>> getLegalDocuments() async {
    try {
      final documents = await _legalApi.getLegalDocuments();
      await _localDataSource.saveDocuments(documents);
      return documents;
    } catch (e) {
      final cachedDocuments = await _localDataSource.getCachedDocuments();
      if (cachedDocuments.isNotEmpty) {
        // Le cache local n'est pas encore cloisonné par compte. En mode hors ligne,
        // ne jamais réexposer un document réservé à une autre audience.
        return cachedDocuments
            .where((document) => document.audience == 'all')
            // isAccepted is account-specific and must never be trusted from
            // a shared local cache when the active account is unknown/offline.
            .map((document) => document.copyWith(isAccepted: false))
            .toList(growable: false);
      }
      rethrow;
    }
  }

  @override
  Future<LegalDocument?> getDocumentBySlug(String slug) async {
    try {
      final document = await _legalApi.getDocumentBySlug(slug);
      if (document != null) await _cacheDocument(document);
      return document;
    } catch (e) {
      final cached = await _localDataSource.getCachedDocumentBySlug(slug);
      return cached?.audience == 'all'
          ? cached!.copyWith(isAccepted: false)
          : null;
    }
  }

  @override
  Future<LegalDocument?> getDocumentByType(String type) async {
    try {
      final document = await _legalApi.getDocumentByType(type);
      if (document != null) await _cacheDocument(document);
      if (document != null) return document;
      final cached = await _localDataSource.getCachedDocumentByType(type);
      return cached?.audience == 'all'
          ? cached!.copyWith(isAccepted: false)
          : null;
    } catch (e) {
      final cachedDocument = await _localDataSource.getCachedDocumentByType(
        type,
      );
      if (cachedDocument?.audience == 'all') {
        return cachedDocument!.copyWith(isAccepted: false);
      }
      rethrow;
    }
  }

  // ============================================
  // DOCUMENTS SPÉCIFIQUES
  // ============================================

  @override
  Future<LegalDocument?> getTermsConditions() async {
    return await getDocumentByType(LegalDocument.typeTermsConditions);
  }

  @override
  Future<LegalDocument?> getPrivacyPolicy() async {
    return await getDocumentByType(LegalDocument.typePrivacyPolicy);
  }

  @override
  Future<LegalDocument?> getRefundPolicy() async {
    return await getDocumentByType(LegalDocument.typeRefundPolicy);
  }

  @override
  Future<LegalDocument?> getShippingPolicy() async {
    return await getDocumentByType(LegalDocument.typeShippingPolicy);
  }

  @override
  Future<LegalDocument?> getAbout() async {
    return await getDocumentByType(LegalDocument.typeAbout);
  }

  // ============================================
  // SYNCHRONISATION
  // ============================================

  @override
  Future<void> syncWithBackend() async {
    try {
      final documents = await _legalApi.getLegalDocuments();
      await _localDataSource.saveDocuments(documents);
    } catch (e) {
      rethrow;
    }
  }

  @override
  Future<bool> isSynced() async {
    return await _localDataSource.isCacheFresh();
  }

  @override
  Future<DateTime?> getLastSync() => _localDataSource.getLastSync();

  Future<void> _cacheDocument(LegalDocument document) async {
    final cached = await _localDataSource.getCachedDocuments();
    final updated = cached.where((item) => item.id != document.id).toList();
    updated.add(LegalDocumentModel.fromEntity(document));
    await _localDataSource.saveDocuments(updated);
  }

  // ============================================
  // CACHE LOCAL
  // ============================================

  @override
  Future<List<LegalDocument>> getCachedDocuments() async {
    final cached = await _localDataSource.getCachedDocuments();
    return cached
        .where((document) => document.audience == 'all')
        .map((document) => document.copyWith(isAccepted: false))
        .toList(growable: false);
  }

  @override
  Future<void> saveDocuments(List<LegalDocument> documents) async {
    final documentModels = documents
        .map((document) => LegalDocumentModel.fromEntity(document))
        .toList();
    await _localDataSource.saveDocuments(documentModels);
  }

  @override
  Future<void> clearCache() async {
    await _localDataSource.clearAll();
  }
}
