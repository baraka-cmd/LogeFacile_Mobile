import 'package:flutter_test/flutter_test.dart';
import 'package:logefacile/features/legal/domain/entities/legal_document.dart';
import 'package:logefacile/features/legal/data/models/legal_document_model.dart';

void main() {
  group('LegalDocument LogeFacile audiences and effective dates', () {
    test('parses audience and effective date from the API contract', () {
      final document = LegalDocument.fromJson({
        'id': 12,
        'title': 'Règles relatives aux visites',
        'slug': 'regles-visites',
        'type': 'visit_rules',
        'content': 'Contenu légal',
        'version': '1.1',
        'audience': 'tenant',
        'requires_acceptance': true,
        'is_accepted': true,
        'published_at': '2026-12-10T10:00:00+00:00',
        'effective_at': '2026-12-20T00:00:00+00:00',
        'is_active': true,
      });

      expect(document.audience, 'tenant');
      expect(document.requiresAcceptance, isTrue);
      expect(document.isAccepted, isTrue);
      expect(document.effectiveAt, isNotNull);
      expect(document.typeLabel, 'Règles relatives aux visites');
      expect(document.formattedEffectiveAt, isNotEmpty);
    });

    test('fails closed for cached documents without audience metadata', () {
      final legacyCache = LegalDocumentModel.fromJson({
        'id': 14,
        'title': 'Document historique',
        'slug': 'document-historique',
        'type': 'other',
        'content': 'Contenu',
        'is_active': true,
      });

      expect(legacyCache.audience, 'unknown');
    });

    test('does not consider a future-effective publication applicable yet', () {
      final document = LegalDocument(
        id: 13,
        title: 'Politique de modération',
        slug: 'moderation',
        type: LegalDocument.typeModerationPolicy,
        content: 'Contenu légal',
        publishedAt: DateTime.now().subtract(const Duration(days: 1)),
        effectiveAt: DateTime.now().add(const Duration(days: 2)),
        isActive: true,
      );

      expect(document.isPublished, isFalse);
    });
  });
}
