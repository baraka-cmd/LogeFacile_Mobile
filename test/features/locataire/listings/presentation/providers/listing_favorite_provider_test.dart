import 'package:flutter_test/flutter_test.dart';
import 'package:logefacile/features/shared/listings/data/listing_api.dart';
import 'package:logefacile/features/shared/listings/domain/entities/listing.dart';
import 'package:logefacile/features/locataire/listings/presentation/providers/listing_favorite_provider.dart';

void main() {
  test('provider shares server-confirmed favorite state', () async {
    final api = _FakeListingApi();
    final provider = ListingFavoriteProvider(api: api);

    await provider.loadFavorites();
    expect(provider.isFavorite(7), isTrue);
    expect(provider.isFavorite(9), isTrue);
    expect(provider.totalCount, 2);

    expect(await provider.addFavorite(8), isTrue);
    expect(provider.isFavorite(8), isTrue);
    expect(api.addCalls, 1);

    expect(await provider.removeFavorite(7), isTrue);
    expect(api.removeCalls, 1);
    expect(provider.isFavorite(7), isFalse);

    provider.clear();
    expect(provider.isFavorite(8), isFalse);
    expect(provider.favorites, isEmpty);
  });

  test('clear favorites uses one atomic API operation', () async {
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

  test('pagination appends unique listings and exposes hasMore state', () async {
    final api = _FakeListingApi()
      ..pages[2] = ListingFavoritesPage(
        items: [_listing(9)],
        currentPage: 2,
        lastPage: 2,
        total: 2,
        hasMore: false,
      );
    final provider = ListingFavoriteProvider(api: api);

    await provider.loadFavorites();
    expect(provider.hasMore, isTrue);
    await provider.loadMore();

    expect(provider.favorites.map((item) => item.id), [7, 9]);
    expect(provider.currentPage, 2);
    expect(provider.hasMore, isFalse);
  });

  test('hidden favorite placeholder remains removable without a public id', () async {
    final api = _FakeListingApi()
      ..pages[1] = ListingFavoritesPage(
        items: [_listing(22, isUnavailable: true)],
        currentPage: 1,
        lastPage: 1,
        total: 1,
        hasMore: false,
        allCount: 1,
        favoriteIds: const {},
      );
    final provider = ListingFavoriteProvider(api: api);

    await provider.loadFavorites();

    expect(provider.isFavorite(22), isFalse);
    expect(provider.favorites.single.isUnavailable, isTrue);
    expect(await provider.removeFavorite(22), isTrue);
    expect(api.removeCalls, 1);
    expect(provider.favorites, isEmpty);
    expect(provider.allCount, 0);
  });

  test('account switch clears previous tenant favorites before loading', () async {
    final api = _FakeListingApi();
    final provider = ListingFavoriteProvider(api: api);

    provider.onAuthenticationChanged(authenticated: true, userId: 10);
    await Future<void>.delayed(Duration.zero);
    expect(provider.isFavorite(7), isTrue);

    provider.onAuthenticationChanged(authenticated: true, userId: 11);
    await Future<void>.delayed(Duration.zero);
    expect(provider.isFavorite(7), isTrue);
    expect(api.favoriteCalls, 2);
  });
}

Listing _listing(int id, {bool isUnavailable = false}) => Listing(
  id: id,
  title: 'Logement $id',
  neighborhood: 'Katindo',
  monthlyRent: 180,
  currency: 'USD',
  bedrooms: 2,
  description: 'Appartement disponible.',
  status: 'published',
  availabilityStatus: isUnavailable ? 'unavailable' : 'available',
  isUnavailable: isUnavailable,
);

class _FakeListingApi extends ListingApi {
  int addCalls = 0;
  int removeCalls = 0;
  int clearCalls = 0;
  int favoriteCalls = 0;
  final Map<int, ListingFavoritesPage> pages = {};

  @override
  Future<ListingFavoritesPage> favorites({
    int page = 1,
    int perPage = 20,
    String sort = 'recent',
    String? availabilityStatus,
  }) async {
    favoriteCalls++;
    return pages[page] ??
        ListingFavoritesPage(
          items: page == 1 ? [_listing(7)] : const [],
          currentPage: page,
          lastPage: page == 1 ? 2 : page,
          total: 2,
          hasMore: page == 1,
          favoriteIds: page == 1 ? {7, 9} : const {},
        );
  }

  @override
  Future<bool> addFavorite(int listingId) async {
    addCalls++;
    return true;
  }

  @override
  Future<void> removeFavorite(int listingId) async {
    removeCalls++;
  }

  @override
  Future<int> clearFavorites() async {
    clearCalls++;
    return 1;
  }
}
