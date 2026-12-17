import 'faq.dart';
import 'faq_category.dart';

class FaqCatalogSnapshot {
  const FaqCatalogSnapshot({
    required this.faqs,
    required this.categories,
    required this.isStale,
  });

  final List<Faq> faqs;
  final List<FaqCategory> categories;
  final bool isStale;
}
