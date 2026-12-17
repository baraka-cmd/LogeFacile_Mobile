import '../../domain/entities/listing.dart';
import '../../domain/entities/listing_page.dart';
import '../../domain/repositories/public_listing_repository.dart';
import '../listing_api.dart';

class PublicListingRepositoryImpl implements PublicListingRepository {
  PublicListingRepositoryImpl({ListingApi? api}) : _api = api ?? ListingApi();

  final ListingApi _api;

  @override
  Future<Map<String, int>> fetchCategoryCounts() async {
    final response = await _api.publicCategories();
    final data = response['data'];
    final meta = response['meta'];
    if (data is! List || meta is! Map) {
      throw const FormatException('Réponse des catégories immobilières invalide.');
    }

    final counts = <String, int>{};
    for (final item in data) {
      if (item is! Map || item['type'] is! String) {
        throw const FormatException('Catégorie immobilière invalide.');
      }
      final count = item['available_listings_count'];
      if (count is! num) {
        throw const FormatException('Compteur de catégorie invalide.');
      }
      counts[item['type'] as String] = count.toInt();
    }

    final total = meta['total_available_listings_count'];
    if (total is! num) {
      throw const FormatException('Total national du catalogue invalide.');
    }
    counts['__total__'] = total.toInt();
    return counts;
  }

  @override
  Future<ListingPage> fetchPage({
    int page = 1,
    String? queryText,
    String? neighborhood,
    double? minRent,
    double? maxRent,
    String? currency,
    int? bedrooms,
    String? propertyType,
    String sort = 'recent',
  }) async {
    final response = await _api.publicList(
      page: page,
      queryText: queryText,
      neighborhood: neighborhood,
      minRent: minRent,
      maxRent: maxRent,
      currency: currency,
      bedrooms: bedrooms,
      propertyType: propertyType,
      sort: sort,
    );
    final data = response['data'];
    final pagination = response['pagination'];

    if (data is! List || pagination is! Map) {
      throw const FormatException('Réponse catalogue invalide.');
    }

    final currentPage = pagination['current_page'];
    final hasMore = pagination['has_more'];
    final total = pagination['total'];
    if (currentPage is! num || hasMore is! bool || total is! num) {
      throw const FormatException('Pagination du catalogue invalide.');
    }
    if (currentPage.toInt() != page) {
      throw const FormatException('Page de catalogue inattendue.');
    }

    return ListingPage(
      listings: data.map((item) {
        if (item is! Map) {
          throw const FormatException('Annonce invalide dans le catalogue.');
        }
        return Listing.fromJson(Map<String, dynamic>.from(item));
      }).toList(),
      currentPage: currentPage.toInt(),
      hasMore: hasMore,
      totalResults: total.toInt(),
    );
  }
}
