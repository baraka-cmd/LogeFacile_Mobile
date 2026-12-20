import '../../domain/entities/listing.dart';
import '../../domain/entities/listing_page.dart';
import '../../domain/repositories/public_listing_repository.dart';
import '../listing_api.dart';

class PublicListingRepositoryImpl implements PublicListingRepository {
  PublicListingRepositoryImpl({ListingApi? api}) : _api = api ?? ListingApi();

  final ListingApi _api;

  @override
  Future<ListingPage> fetchPage({
    int page = 1,
    int perPage = 15,
    String? query,
    String? neighborhood,
    String? province,
    String? city,
    String? territory,
    String? commune,
    double? minRent,
    double? maxRent,
    String? currency,
    int? bedrooms,
    String? propertyType,
    String sort = 'recent',
  }) async {
    final response = await _api.publicList(
      page: page,
      perPage: perPage,
      query: query,
      neighborhood: neighborhood,
      province: province,
      city: city,
      territory: territory,
      commune: commune,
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
    final responsePerPage = pagination['per_page'];
    final lastPage = pagination['last_page'];
    if (currentPage is! num || hasMore is! bool) {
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
      total: total is num ? total.toInt() : data.length,
      perPage: responsePerPage is num ? responsePerPage.toInt() : 15,
      lastPage: lastPage is num ? lastPage.toInt() : currentPage.toInt(),
    );
  }

  @override
  Future<List<Map<String, dynamic>>> fetchCategories() => _api.publicCategories();
}
