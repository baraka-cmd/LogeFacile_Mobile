import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:logefacile/features/shared/listings/data/listing_api.dart';
import 'package:logefacile/features/shared/listings/domain/entities/listing.dart';
import 'package:logefacile/features/proprietaire/listings/presentation/providers/listing_provider.dart';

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
      currency: 'USD',
      createdFrom: '2026-12-01',
      createdTo: '2026-12-17',
      sort: 'visits',
    );
    expect(api.lastFilter, 'available');
    expect(api.lastSearch, 'Himbi');
    expect(api.lastPropertyType, 'house');
    expect(api.lastCurrency, 'USD');
    expect(api.lastCreatedFrom, '2026-12-01');
    expect(api.lastCreatedTo, '2026-12-17');
    expect(api.lastSort, 'visits');
    expect(provider.total, 2);
    expect(provider.summary['total'], 2);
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
      'pagination': {
        'total': 1,
        'count': 1,
        'per_page': 15,
        'current_page': 1,
        'last_page': 1,
        'has_more': false,
      },
    });
    await oldRequest;

    expect(provider.listings.single.title, 'Résultat actuel');
    expect(provider.loading, isFalse);
  });

  test('owner listings are isolated between authentication sessions', () async {
    final provider = ListingProvider(api: _FakeListingApi());

    await provider.load();
    expect(provider.listings, hasLength(1));

    provider.onAuthenticationChanged(authenticated: true, userId: 10);
    expect(provider.listings, isEmpty);
    expect(provider.total, 0);

    await provider.load();
    expect(provider.listings, hasLength(1));

    provider.onAuthenticationChanged(authenticated: true, userId: 11);
    expect(provider.listings, isEmpty);
    expect(provider.error, isNull);
  });

  test('a late owner response cannot restore data after logout', () async {
    final api = _RaceListingApi();
    final provider = ListingProvider(api: api);
    final pendingRequest = provider.load(search: 'old');

    provider.onAuthenticationChanged(authenticated: true, userId: 10);
    provider.onAuthenticationChanged(authenticated: false);
    api.oldResponse.complete({
      'data': [_listingJson(id: 3, title: 'Ancienne annonce privée')],
      'pagination': {'has_more': false},
    });
    await pendingRequest;

    expect(provider.listings, isEmpty);
    expect(provider.loading, isFalse);
  });
}

class _FakeListingApi extends ListingApi {
  String? lastAvailabilityStatus;
  String? lastFilter;
  String? lastSearch;
  String? lastPropertyType;
  String? lastCurrency;
  String? lastCreatedFrom;
  String? lastCreatedTo;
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
    String? currency,
    String? createdFrom,
    String? createdTo,
    String sort = 'recent',
    int perPage = 15,
  }) async {
    lastPage = page;
    lastFilter = filter;
    lastSearch = search;
    lastPropertyType = propertyType;
    lastCurrency = currency;
    lastCreatedFrom = createdFrom;
    lastCreatedTo = createdTo;
    lastSort = sort;
    return {
      'data': [
        _listingJson(
          id: page == 1 ? 7 : 8,
          title: 'Appartement',
          availabilityStatus: 'available',
        ),
      ],
      'summary': {
        'total': 2,
        'published_available': 2,
        'drafts': 0,
        'rented': 0,
        'flagged': 0,
        'archived': 0,
      },
      'pagination': {
        'total': 2,
        'count': 1,
        'per_page': 1,
        'current_page': page,
        'last_page': 2,
        'has_more': page == 1,
      },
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
    String? currency,
    String? createdFrom,
    String? createdTo,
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
