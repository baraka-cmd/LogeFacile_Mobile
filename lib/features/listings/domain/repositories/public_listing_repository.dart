import '../entities/listing_page.dart';

abstract interface class PublicListingRepository {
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
    String bedroomsMode = 'exact',
    String? propertyType,
    String sort = 'recent',
  });

  Future<List<Map<String, dynamic>>> fetchCategories();
}
