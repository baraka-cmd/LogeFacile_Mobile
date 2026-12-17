import 'package:flutter_test/flutter_test.dart';
import 'package:logefacile/features/listings/data/listing_api.dart';
import 'package:logefacile/features/listings/presentation/providers/public_listing_provider.dart';

void main() {
  test('public listing provider applies filters and pagination', () async {
    final api = _FakeListingApi();
    final provider = PublicListingProvider(api: api);

    await provider.search(
      queryText: 'maison à Goma',
      neighborhood: 'Himbi',
      minRent: 100,
      maxRent: 200,
      currency: 'USD',
      bedrooms: 3,
      propertyType: 'villa',
      sort: 'popular',
    );

    expect(provider.listings, hasLength(1));
    expect(provider.listings.first.title, 'Maison Himbi');
    expect(provider.hasMore, isTrue);
    expect(api.lastQueryText, 'maison à Goma');
    expect(api.lastNeighborhood, 'Himbi');
    expect(api.lastMinRent, 100);
    expect(api.lastMaxRent, 200);
    expect(api.lastCurrency, 'USD');
    expect(api.lastBedrooms, 3);
    expect(api.lastPropertyType, 'villa');
    expect(api.lastSort, 'popular');

    await provider.loadMore();

    expect(provider.listings, hasLength(2));
    expect(api.lastPage, 2);
    expect(api.lastNeighborhood, 'Himbi');
    expect(api.lastMaxRent, 200);
    expect(api.lastCurrency, 'USD');
    expect(api.lastBedrooms, 3);
    expect(api.lastPropertyType, 'villa');
    expect(api.lastSort, 'popular');

    await provider.search();

    expect(api.lastPage, 1);
    expect(api.lastQueryText, isNull);
    expect(api.lastNeighborhood, isNull);
    expect(api.lastMinRent, isNull);
    expect(api.lastMaxRent, isNull);
    expect(api.lastCurrency, isNull);
    expect(api.lastBedrooms, isNull);
    expect(api.lastPropertyType, isNull);
    expect(provider.hasActiveFilters, isFalse);
  });
}

class _FakeListingApi extends ListingApi {
  int lastPage = 1;
  String? lastQueryText;
  String? lastNeighborhood;
  double? lastMinRent;
  double? lastMaxRent;
  String? lastCurrency;
  int? lastBedrooms;
  String? lastPropertyType;
  String lastSort = 'recent';

  @override
  Future<Map<String, dynamic>> publicList({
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
    lastPage = page;
    lastQueryText = queryText;
    lastNeighborhood = neighborhood;
    lastMinRent = minRent;
    lastMaxRent = maxRent;
    lastCurrency = currency;
    lastBedrooms = bedrooms;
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
      'pagination': {'total': 2, 'current_page': page, 'has_more': page == 1},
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
