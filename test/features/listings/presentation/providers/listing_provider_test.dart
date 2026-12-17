import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:logefacile/features/listings/data/listing_api.dart';
import 'package:logefacile/features/listings/domain/entities/listing.dart';
import 'package:logefacile/features/listings/presentation/providers/listing_provider.dart';

void main() {
  test('availability update replaces the server-confirmed listing', () async {
    final api = _FakeListingApi();
    final provider = ListingProvider(api: api);

    await provider.load();
    expect(provider.listings.single.isAvailable, isTrue);

    expect(await provider.updateAvailability(7, 'rented'), isTrue);
    expect(provider.listings.single.isRented, isTrue);
    expect(api.lastAvailabilityStatus, 'rented');
  });

  test('listing search and pagination keep the same server filters', () async {
    final api = _FakeListingApi();
    final provider = ListingProvider(api: api);

    await provider.load(
      filter: 'available',
      search: 'Himbi',
      propertyType: 'house',
      sort: 'visits',
    );
    expect(api.lastFilter, 'available');
    expect(api.lastSearch, 'Himbi');
    expect(api.lastPropertyType, 'house');
    expect(api.lastSort, 'visits');
    expect(provider.hasMore, isTrue);

    await provider.loadMore();
    expect(api.lastPage, 2);
    expect(api.lastFilter, 'available');
    expect(provider.listings, hasLength(2));
    expect(provider.hasMore, isFalse);
  });

  test('a slow previous search cannot overwrite the latest result', () async {
    final api = _RaceListingApi();
    final provider = ListingProvider(api: api);

    final oldRequest = provider.load(search: 'old');
    await provider.load(search: 'new');
    api.oldResponse.complete({
      'data': [_listingJson(id: 1, title: 'Ancien résultat')],
      'pagination': {'has_more': false},
    });
    await oldRequest;

    expect(provider.listings.single.title, 'Résultat actuel');
    expect(provider.loading, isFalse);
  });
}

class _FakeListingApi extends ListingApi {
  String? lastAvailabilityStatus;
  String? lastFilter;
  String? lastSearch;
  String? lastPropertyType;
  String? lastSort;
  int lastPage = 0;

  @override
  Future<Map<String, dynamic>> list({
    int page = 1,
    String? status,
    String? availabilityStatus,
    String? filter,
    String? search,
    String? propertyType,
    String sort = 'recent',
    int perPage = 15,
  }) async {
    lastPage = page;
    lastFilter = filter;
    lastSearch = search;
    lastPropertyType = propertyType;
    lastSort = sort;
    return {
      'data': [
        _listingJson(
          id: page == 1 ? 7 : 8,
          title: 'Appartement',
          availabilityStatus: 'available',
        ),
      ],
      'pagination': {'has_more': page == 1},
    };
  }

  @override
  Future<Listing> updateAvailability(
    int listingId,
    String availabilityStatus,
  ) async {
    lastAvailabilityStatus = availabilityStatus;
    return Listing.fromJson(
      _listingJson(
        id: listingId,
        title: 'Appartement',
        availabilityStatus: availabilityStatus,
      ),
    );
  }
}

class _RaceListingApi extends ListingApi {
  final oldResponse = Completer<Map<String, dynamic>>();

  @override
  Future<Map<String, dynamic>> list({
    int page = 1,
    String? status,
    String? availabilityStatus,
    String? filter,
    String? search,
    String? propertyType,
    String sort = 'recent',
    int perPage = 15,
  }) {
    if (search == 'old') return oldResponse.future;
    return Future.value({
      'data': [_listingJson(id: 2, title: 'Résultat actuel')],
      'pagination': {'has_more': false},
    });
  }
}

Map<String, dynamic> _listingJson({
  required int id,
  required String title,
  String availabilityStatus = 'available',
}) => {
  'id': id,
  'owner_id': 3,
  'title': title,
  'neighborhood': 'Himbi',
  'monthly_rent': 180,
  'currency': 'USD',
  'bedrooms': 2,
  'description': 'Appartement disponible.',
  'status': 'published',
  'availability_status': availabilityStatus,
};
