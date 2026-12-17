import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_test/flutter_test.dart';
import 'package:logefacile/features/listings/data/listing_api.dart';
import 'package:logefacile/features/listings/domain/entities/listing.dart';
import 'package:logefacile/features/listings/presentation/providers/listing_favorite_provider.dart';
import 'package:logefacile/features/owners/data/public_owner_api.dart';
import 'package:logefacile/features/owners/domain/entities/public_owner.dart';
import 'package:logefacile/features/owners/presentation/pages/owner_detail_screen.dart';
import 'package:logefacile/features/owners/presentation/providers/public_owner_provider.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets('owner preview hides tenant favorite controls', (tester) async {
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
        child: const MaterialApp(
          home: OwnerDetailScreen(ownerId: 7, isOwnerPreview: true),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byTooltip('Ajouter aux favoris'), findsNothing);
    expect(find.byTooltip('Retirer des favoris'), findsNothing);
    expect(tester.takeException(), isNull);
  });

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
  _FakePublicOwnerApi() : super(client: http.Client());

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
  Future<List<Listing>> favorites() async => [];
}
