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

  test('clear favorites removes each listing through the API', () async {
    final api = _FakeListingApi();
    final provider = ListingFavoriteProvider(api: api);
    await provider.loadFavorites();

    expect(await provider.clearFavorites(), isTrue);
    expect(api.removeCalls, 1);
    expect(provider.favorites, isEmpty);
    expect(provider.isFavorite(7), isFalse);
    expect(provider.updating, isFalse);
  });
}

class _FakeListingApi extends ListingApi {
  int addCalls = 0;
  int removeCalls = 0;

  @override
  Future<List<Listing>> favorites() async => [
    Listing(
      id: 7,
      ownerId: 3,
      title: 'Appartement',
      neighborhood: 'Katindo',
      monthlyRent: 180,
      currency: 'USD',
      bedrooms: 2,
      description: 'Appartement disponible.',
      status: 'published',
      availabilityStatus: 'available',
    ),
  ];

  @override
  Future<void> addFavorite(int listingId) async {
    addCalls++;
  }

  @override
  Future<void> removeFavorite(int listingId) async {
    removeCalls++;
  }
}
