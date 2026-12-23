import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logefacile/features/shared/listings/data/listing_api.dart';
import 'package:logefacile/features/shared/listings/domain/entities/listing.dart';
import 'package:logefacile/features/locataire/listings/presentation/providers/listing_favorite_provider.dart';
import 'package:logefacile/features/locataire/owners/data/sources/public_owner_api.dart';
import 'package:logefacile/features/locataire/owners/domain/entities/public_owner_page.dart';
import 'package:logefacile/features/locataire/owners/domain/entities/public_owner.dart';
import 'package:logefacile/features/locataire/owners/presentation/pages/owner_detail_screen.dart';
import 'package:logefacile/features/locataire/owners/presentation/providers/public_owner_provider.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets(
    'owner profile lays out its information and homes without overflow',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(360, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider(
              create: (_) => PublicOwnerProvider(api: _FakePublicOwnerApi()),
            ),
            ChangeNotifierProvider(
              create: (_) => ListingFavoriteProvider(api: _FakeListingApi()),
            ),
          ],
          child: const MaterialApp(home: OwnerDetailScreen(ownerId: 7)),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Aline Banza'), findsWidgets);
      expect(find.text('Logements de Aline Banza'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}

class _FakePublicOwnerApi extends PublicOwnerApi {
  _FakePublicOwnerApi() : super();

  @override
  Future<PublicOwnerDetails> getById(int ownerId, {int page = 1}) async =>
      PublicOwnerDetails(
        owner: const PublicOwner(
          id: 7,
          name: 'Aline Banza',
          city: 'Goma',
          country: 'RDC',
          listingsCount: 2,
        ),
        listings: List.generate(
          2,
          (index) => Listing(
            id: index + 1,
            ownerId: ownerId,
            title: 'Appartement familial lumineux',
            neighborhood: 'Katindo',
            monthlyRent: 180,
            currency: 'USD',
            bedrooms: 3,
            description: 'Logement disponible.',
            status: 'published',
            availabilityStatus: 'available',
          ),
        ),
        currentPage: page,
        hasMore: false,
      );
}

class _FakeListingApi extends ListingApi {
  @override
  Future<ListingFavoritesPage> favorites({
    int page = 1,
    int perPage = 20,
    String sort = 'recent',
    String? availabilityStatus,
  }) async => ListingFavoritesPage(
    items: const [],
    currentPage: page,
    lastPage: page,
    total: 0,
    hasMore: false,
  );
}
