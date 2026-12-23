import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:logefacile/features/shared/support/domain/entities/faq.dart';
import 'package:logefacile/features/shared/support/domain/entities/faq_catalog_snapshot.dart';
import 'package:logefacile/features/shared/support/domain/repositories/support_repository.dart';
import 'package:logefacile/features/shared/support/presentation/providers/support_provider.dart';

void main() {
  test(
    'keeps stale FAQ catalog state visible when serving cached content',
    () async {
      final provider = SupportProvider(
        supportRepository: _FakeSupportRepository(
          catalog: FaqCatalogSnapshot(
            faqs: [_faq(1, 'Question enregistrée')],
            categories: const [],
            isStale: true,
          ),
        ),
      );

      await provider.loadFaqs();

      expect(provider.faqs.single.question, 'Question enregistrée');
      expect(provider.isCacheStale, isTrue);
      expect(provider.errorMessage, contains('Hors ligne'));
      provider.dispose();
    },
  );

  test(
    'ignores an older response when FAQ searches finish out of order',
    () async {
      final oldSearch = Completer<List<Faq>>();
      final newSearch = Completer<List<Faq>>();
      final provider = SupportProvider(
        supportRepository: _FakeSupportRepository(
          searches: {'ancien': oldSearch, 'récent': newSearch},
        ),
      );

      final oldRequest = provider.searchFaqs('ancien');
      final newRequest = provider.searchFaqs('récent');
      newSearch.complete([_faq(2, 'Résultat récent')]);
      await newRequest;
      oldSearch.complete([_faq(1, 'Résultat ancien')]);
      await oldRequest;

      expect(provider.faqs.single.question, 'Résultat récent');
      provider.dispose();
    },
  );
}

Faq _faq(int id, String question) => Faq(
  id: id,
  question: question,
  answer: 'Réponse de test',
  slug: 'question-$id',
);

class _FakeSupportRepository implements SupportRepository {
  _FakeSupportRepository({
    this.catalog = const FaqCatalogSnapshot(
      faqs: [],
      categories: [],
      isStale: false,
    ),
    this.searches = const {},
  });

  final FaqCatalogSnapshot catalog;
  final Map<String, Completer<List<Faq>>> searches;

  @override
  Future<FaqCatalogSnapshot> getFaqCatalog() async => catalog;

  @override
  Future<List<Faq>> searchFaqs(String query) => searches[query]!.future;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
