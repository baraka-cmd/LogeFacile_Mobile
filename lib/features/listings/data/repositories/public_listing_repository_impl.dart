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
    String? query,
    String? neighborhood,
    double? minRent,
    double? maxRent,
    String? currency,
    int? bedrooms,
    int? bedroomsMin,
    String bedroomsMode = 'exact',
    String? propertyType,
    String sort = 'recent',
  }) async {
    final response = await _api.publicList(
      page: page,
      query: query,
      neighborhood: neighborhood,
      minRent: minRent,
      maxRent: maxRent,
      currency: currency,
      bedrooms: bedrooms,
      bedroomsMin: bedroomsMin,
      bedroomsMode: bedroomsMode,
      propertyType: propertyType,
      sort: sort,
    );
    final data = response['data'];
    final pagination = response['pagination'];

    if (data is! List || pagination is! Map) {
      throw const FormatException('Réponse catalogue invalide.');
    }

    int readInt(String key, int fallback) {
      final value = pagination[key];
      return value is num ? value.toInt() : fallback;
    }

    final currentPage = readInt('current_page', page);
    final hasMore = pagination['has_more'];
    if (hasMore is! bool || currentPage != page) {
      throw const FormatException('Pagination du catalogue invalide.');
    }

    return ListingPage(
      listings: data.map((item) {
        if (item is! Map) {
          throw const FormatException('Annonce invalide dans le catalogue.');
        }
        return Listing.fromJson(Map<String, dynamic>.from(item));
      }).toList(),
      currentPage: currentPage,
      hasMore: hasMore,
      total: readInt('total', 0),
      perPage: readInt('per_page', 15),
      lastPage: readInt('last_page', 1),
    );
  }
}
