import '../entities/listing_page.dart';

abstract interface class PublicListingRepository {
  Future<Map<String, int>> fetchCategoryCounts();

  Future<ListingPage> fetchPage({
    int page = 1,
    String? queryText,
    String? neighborhood,
    double? minRent,
    double? maxRent,
    int? bedrooms,
    String? propertyType,
    String sort = 'recent',
  });
}
