import 'package:flutter_test/flutter_test.dart';
import 'package:logefacile/features/shared/listings/data/listing_api.dart';
import 'package:logefacile/features/locataire/listings/presentation/providers/public_listing_provider.dart';

void main() {
  test('public category counts use the housing catalogue contract', () async {
    final provider = PublicListingProvider(api: _FakeListingApi());

    await provider.loadCategoryCounts();

    expect(provider.categories, hasLength(3));
    expect(provider.totalAvailableListings, 19);
    expect(provider.categoryCounts, {'apartment': 12, 'house': 7});
    expect(provider.categoriesLoading, isFalse);
    expect(provider.categoriesError, isNull);
  });

  test(
    'public listing provider keeps cached results when refresh fails',
    () async {
      final api = _FakeListingApi();
      final provider = PublicListingProvider(api: api);

      await provider.search();
      expect(provider.listings, hasLength(1));

      api.failNextRequest = true;
      await provider.refresh();

      expect(provider.listings, hasLength(1));
      expect(provider.error, isNotNull);
      expect(provider.loading, isFalse);
    },
  );

  test(
    'home sections are loaded independently with server sort and categories',
    () async {
      final api = _FakeListingApi();
      final provider = PublicListingProvider(api: api);

      await provider.loadHomeSections();

      expect(provider.recentListings, hasLength(1));
      expect(provider.popularListings, hasLength(1));
      expect(provider.affordableListings, hasLength(1));
    expect(provider.categories, hasLength(3));
      expect(
        api.requestedSorts,
        containsAll(['recent', 'popular', 'rent_asc']),
      );
      expect(api.requestedPerPages, everyElement(6));
      expect(api.requestedCurrencies, contains('USD'));
      expect(provider.recentLoading, isFalse);
      expect(provider.popularLoading, isFalse);
      expect(provider.affordableLoading, isFalse);
      expect(provider.categoriesLoading, isFalse);
    },
  );

  test(
    'one failed home section can be retried without reloading the others',
    () async {
      final api = _FakeListingApi()..failSortOnce = 'popular';
      final provider = PublicListingProvider(api: api);

      await provider.loadHomeSections();

      expect(provider.recentListings, hasLength(1));
      expect(provider.popularListings, isEmpty);
      expect(provider.popularError, isNotNull);
      expect(provider.affordableListings, hasLength(1));

      await provider.loadHomeSection('popular');

      expect(provider.popularListings, hasLength(1));
      expect(provider.popularError, isNull);
    },
  );

  test('public listing provider applies filters and pagination', () async {
    final api = _FakeListingApi();
    final provider = PublicListingProvider(api: api);

    await provider.search(
      query: 'Goma',
      neighborhood: 'Himbi',
      province: 'Nord-Kivu',
      city: 'Goma',
      territory: 'Nyiragongo',
      commune: 'Goma',
      minRent: 80,
      maxRent: 200,
      currency: 'CDF',
      bedrooms: 3,
      propertyType: 'villa',
      sort: 'popular',
    );

    expect(provider.listings, hasLength(1));
    expect(provider.listings.first.title, 'Maison Himbi');
    expect(provider.hasMore, isTrue);
    expect(api.lastQuery, 'Goma');
    expect(api.lastNeighborhood, 'Himbi');
    expect(api.lastProvince, 'Nord-Kivu');
    expect(api.lastCity, 'Goma');
    expect(api.lastTerritory, 'Nyiragongo');
    expect(api.lastCommune, 'Goma');
    expect(api.lastMinRent, 80);
    expect(api.lastCurrency, 'CDF');
    expect(api.lastMaxRent, 200);
    expect(api.lastBedrooms, 3);
    expect(api.lastPropertyType, 'villa');
    expect(api.lastSort, 'popular');

    await provider.loadMore();

    expect(provider.listings, hasLength(2));
    expect(api.lastPage, 2);
    expect(api.lastNeighborhood, 'Himbi');
    expect(api.lastProvince, 'Nord-Kivu');
    expect(api.lastCity, 'Goma');
    expect(api.lastTerritory, 'Nyiragongo');
    expect(api.lastCommune, 'Goma');
    expect(api.lastMinRent, 80);
    expect(api.lastCurrency, 'CDF');
    expect(api.lastMaxRent, 200);
    expect(api.lastBedrooms, 3);
    expect(api.lastPropertyType, 'villa');
    expect(api.lastSort, 'popular');

    await provider.search();

    expect(api.lastPage, 1);
    expect(api.lastQuery, isNull);
    expect(api.lastNeighborhood, isNull);
    expect(api.lastProvince, isNull);
    expect(api.lastCity, isNull);
    expect(api.lastTerritory, isNull);
    expect(api.lastCommune, isNull);
    expect(api.lastMinRent, isNull);
    expect(api.lastCurrency, isNull);
    expect(api.lastMaxRent, isNull);
    expect(api.lastBedrooms, isNull);
    expect(api.lastPropertyType, isNull);
    expect(provider.hasActiveFilters, isFalse);
  });
}

class _FakeListingApi extends ListingApi {
  int lastPage = 1;
  String? lastQuery;
  String? lastNeighborhood;
  String? lastProvince;
  String? lastCity;
  String? lastTerritory;
  String? lastCommune;
  double? lastMinRent;
  String? lastCurrency;
  double? lastMaxRent;
  int? lastBedrooms;
  String? lastPropertyType;
  String lastSort = 'recent';
  bool failNextRequest = false;
  String? failSortOnce;
  final List<String> requestedSorts = [];
  final List<int> requestedPerPages = [];
  final List<String?> requestedCurrencies = [];

  @override
  Future<List<Map<String, dynamic>>> publicCategories() async => [
    {
      'id': 0,
      'slug': 'all',
      'name': 'Tous les logements',
      'icon': 'home_work',
      'listings_count': 19,
    },
    {
      'id': 1,
      'slug': 'apartment',
      'name': 'Appartement',
      'icon': 'apartment',
      'listings_count': 12,
    },
    {
      'id': 2,
      'slug': 'house',
      'name': 'Maison',
      'icon': 'home',
      'listings_count': 7,
    },
  ];

  @override
  Future<Map<String, dynamic>> publicList({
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
    int? bedroomsMin,
    String bedroomsMode = 'exact',
    String? propertyType,
    String sort = 'recent',
  }) async {
    if (failNextRequest) {
      failNextRequest = false;
      throw Exception('Erreur réseau simulée.');
    }
    if (sort == failSortOnce) {
      failSortOnce = null;
      throw Exception('Section indisponible.');
    }
    lastPage = page;
    requestedSorts.add(sort);
    requestedPerPages.add(perPage);
    requestedCurrencies.add(currency);
    lastQuery = query;
    lastNeighborhood = neighborhood;
    lastProvince = province;
    lastCity = city;
    lastTerritory = territory;
    lastCommune = commune;
    lastMinRent = minRent;
    lastCurrency = currency;
    lastMaxRent = maxRent;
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
      'pagination': {
        'current_page': page,
        'has_more': page == 1,
        'total': page == 1 ? 1 : 2,
      },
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
