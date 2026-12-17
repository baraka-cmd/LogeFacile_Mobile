import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:logefacile/features/listings/data/listing_api.dart';
import 'package:logefacile/features/listings/domain/entities/listing.dart';
import 'package:logefacile/features/listings/presentation/providers/listing_favorite_provider.dart';

void main() {
  test('favorites provider shares one server-confirmed state', () async {
    final api = _FakeListingApi();
    final provider = ListingFavoriteProvider(api: api);

    await provider.loadFavorites();
    expect(provider.isFavorite(7), isTrue);

    expect(await provider.addFavorite(7), isTrue);
    expect(api.addCalls, 0);

    expect(await provider.removeFavorite(7), isTrue);
    expect(api.removeCalls, 1);
    expect(provider.isFavorite(7), isFalse);

    await provider.loadFavorites();
    provider.clear();
    expect(provider.isFavorite(7), isFalse);
    expect(provider.favorites, isEmpty);
  });

  test('adding a favorite updates shared state after server confirmation', () async {
    final api = _FakeListingApi();
    final provider = ListingFavoriteProvider(api: api);

    expect(await provider.addFavorite(8), isTrue);
    expect(api.addCalls, 1);
    expect(provider.isFavorite(8), isTrue);
    expect(provider.favorites.map((listing) => listing.id), contains(8));
  });

  test('clear favorites uses one atomic API request', () async {
    final api = _FakeListingApi();
    final provider = ListingFavoriteProvider(api: api);
    await provider.loadFavorites();

    expect(await provider.clearFavorites(), isTrue);
    expect(api.clearCalls, 1);
    expect(api.removeCalls, 0);
    expect(provider.favorites, isEmpty);
    expect(provider.isFavorite(7), isFalse);
    expect(provider.updating, isFalse);
  });

  test('changing authenticated account clears previous favorites', () async {
    final api = _FakeListingApi();
    final provider = ListingFavoriteProvider(api: api);

    provider.bindToUser(10);
    await provider.loadFavorites();
    expect(provider.isFavorite(7), isTrue);

    provider.bindToUser(20);
    expect(provider.favorites, isEmpty);
    expect(provider.isFavorite(7), isFalse);
  });

  test('a late favorites response cannot restore data after logout', () async {
    final api = _FakeListingApi();
    final pending = Completer<List<Listing>>();
    api.pendingFavorites = pending;
    final provider = ListingFavoriteProvider(api: api);

    final load = provider.loadFavorites();
    provider.clear();
    pending.complete([_listing(99)]);

    expect(await load, isFalse);
    expect(provider.favorites, isEmpty);
    expect(provider.isFavorite(99), isFalse);
    expect(provider.loading, isFalse);
  });

  test('failed clear preserves the local favorite list', () async {
    final api = _FakeListingApi()..failClear = true;
    final provider = ListingFavoriteProvider(api: api);
    await provider.loadFavorites();

    expect(await provider.clearFavorites(), isFalse);
    expect(provider.favorites.map((listing) => listing.id), contains(7));
    expect(provider.isFavorite(7), isTrue);
    expect(provider.error, isNotNull);
    expect(provider.updating, isFalse);
  });
}

class _FakeListingApi extends ListingApi {
  final List<Listing> storedFavorites = [_listing(7)];
  int addCalls = 0;
  int removeCalls = 0;
  int clearCalls = 0;
  bool failClear = false;
  Completer<List<Listing>>? pendingFavorites;

  @override
  Future<List<Listing>> favorites() async => pendingFavorites != null
      ? pendingFavorites!.future
      : List<Listing>.of(storedFavorites);

  @override
  Future<void> addFavorite(int listingId) async {
    addCalls++;
    if (!storedFavorites.any((listing) => listing.id == listingId)) {
      storedFavorites.add(_listing(listingId));
    }
  }

  @override
  Future<void> removeFavorite(int listingId) async {
    removeCalls++;
    storedFavorites.removeWhere((listing) => listing.id == listingId);
  }

  @override
  Future<void> clearFavorites() async {
    clearCalls++;
    if (failClear) throw Exception('Erreur réseau');
    storedFavorites.clear();
  }
}

Listing _listing(int id) => Listing(
  id: id,
  ownerId: 3,
  title: 'Appartement $id',
  neighborhood: 'Katindo',
  monthlyRent: 180,
  currency: 'USD',
  bedrooms: 2,
  description: 'Appartement disponible.',
  status: 'published',
  availabilityStatus: 'available',
);
