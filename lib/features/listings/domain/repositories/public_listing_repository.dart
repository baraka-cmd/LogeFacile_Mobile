import '../entities/listing_page.dart';

abstract interface class PublicListingRepository {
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
  });
}
