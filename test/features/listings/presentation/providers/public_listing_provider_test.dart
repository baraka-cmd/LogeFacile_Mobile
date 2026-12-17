import 'package:flutter_test/flutter_test.dart';
import 'package:logefacile/features/listings/data/listing_api.dart';
import 'package:logefacile/features/listings/presentation/providers/public_listing_provider.dart';

void main() {
  test('public listing provider applies filters and pagination', () async {
    final api = _FakeListingApi();
    final provider = PublicListingProvider(api: api);

    await provider.search(
      query: 'Himbi',
      maxRent: 200,
      currency: 'USD',
      bedrooms: 3,
      bedroomsMode: 'minimum',
      propertyType: 'villa',
      sort: 'popular',
    );

    expect(provider.listings, hasLength(1));
    expect(provider.listings.first.title, 'Maison Himbi');
    expect(provider.hasMore, isTrue);
    expect(api.lastQuery, 'Himbi');
    expect(api.lastNeighborhood, isNull);
    expect(api.lastMaxRent, 200);
    expect(api.lastCurrency, 'USD');
    expect(api.lastBedrooms, 3);
    expect(api.lastBedroomsMode, 'minimum');
    expect(api.lastPropertyType, 'villa');
    expect(api.lastSort, 'popular');

    await provider.loadMore();

    expect(provider.listings, hasLength(2));
    expect(api.lastPage, 2);
    expect(api.lastQuery, 'Himbi');
    expect(api.lastMaxRent, 200);
    expect(api.lastCurrency, 'USD');
    expect(api.lastBedrooms, 3);
    expect(api.lastBedroomsMode, 'minimum');
    expect(api.lastPropertyType, 'villa');
    expect(api.lastSort, 'popular');

    await provider.search();

    expect(api.lastPage, 1);
    expect(api.lastQuery, isNull);
    expect(api.lastNeighborhood, isNull);
    expect(api.lastMaxRent, isNull);
    expect(api.lastCurrency, isNull);
    expect(api.lastBedrooms, isNull);
    expect(api.lastPropertyType, isNull);
    expect(provider.hasActiveFilters, isFalse);
  });
}

class _FakeListingApi extends ListingApi {
  int lastPage = 1;
  String? lastQuery;
  String? lastNeighborhood;
  double? lastMaxRent;
  String? lastCurrency;
  int? lastBedrooms;
  String lastBedroomsMode = 'exact';
  String? lastPropertyType;
  String lastSort = 'recent';

  @override
  Future<Map<String, dynamic>> publicList({
    int page = 1,
    String? query,
    String? neighborhood,
    double? minRent,
    String? currency,
    int? bedroomsMin,
    String bedroomsMode = 'exact',
    double? maxRent,
    int? bedrooms,
    String? propertyType,
    String sort = 'recent',
  }) async {
    lastPage = page;
    lastQuery = query;
    lastNeighborhood = neighborhood;
    lastMaxRent = maxRent;
    lastCurrency = currency;
    lastBedrooms = bedrooms;
    lastBedroomsMode = bedroomsMode;
    lastPropertyType = propertyType;
    lastSort = sort;

    return {
      'success': true,
      'data': [
        if (page == 1)
          _listingJson(1, 'Maison Himbi')
        else ...[
          _listingJson(1, 'Maison Himbi'),
          _listingJson(2, 'Maison suivante'),
        ],
      ],
      'pagination': {'current_page': page, 'has_more': page == 1, 'total': 2, 'per_page': 15, 'last_page': 2},
    };
  }
}

Map<String, dynamic> _listingJson(int id, String title) => {
  'id': id,
  'title': title,
  'neighborhood': 'Himbi',
  'monthly_rent': 180,
  'currency': 'USD',
  'bedrooms': 3,
  'description': 'Maison disponible.',
  'status': 'published',
  'availability_status': 'available',
};
