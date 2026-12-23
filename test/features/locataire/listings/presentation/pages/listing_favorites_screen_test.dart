import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logefacile/features/shared/listings/data/listing_api.dart';
import 'package:logefacile/features/shared/listings/domain/entities/listing.dart';
import 'package:logefacile/features/locataire/listings/presentation/pages/listing_favorites_screen.dart';
import 'package:logefacile/features/locataire/listings/presentation/providers/listing_favorite_provider.dart';
import 'package:logefacile/routes/app_routes.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets('favorites filter by availability and open listing details', (
    tester,
  ) async {
    final provider = ListingFavoriteProvider(api: _FakeListingApi());

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: provider,
        child: MaterialApp(
          home: const ListingFavoritesScreen(),
          onGenerateRoute: (settings) => MaterialPageRoute<void>(
            settings: settings,
            builder: (_) => Scaffold(
              body: Text('Route ${settings.name} ${settings.arguments}'),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Favoris (2)'), findsOneWidget);
    expect(find.text('Appartement disponible'), findsOneWidget);
    expect(find.text('Maison louée'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('filter-available')));
    await tester.pumpAndSettle();

    expect(find.textContaining('sur 1 logement'), findsOneWidget);
    expect(find.text('Appartement disponible'), findsOneWidget);
    expect(find.text('Maison louée'), findsNothing);

    await tester.tap(find.byKey(const ValueKey('filter-all')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('favorites-sort')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Loyer croissant (par devise)'));
    await tester.pumpAndSettle();

    final cheaperListingY = tester.getTopLeft(find.text('Maison louée')).dy;
    final moreExpensiveListingY = tester
        .getTopLeft(find.text('Appartement disponible'))
        .dy;
    expect(cheaperListingY, lessThan(moreExpensiveListingY));

    await tester.tap(find.byKey(const ValueKey('favorite-1')));
    await tester.pumpAndSettle();

    expect(find.textContaining(AppRoutes.listingDetail), findsOneWidget);
    expect(find.textContaining('listingId: 1'), findsOneWidget);

    tester.state<NavigatorState>(find.byType(Navigator)).pop();
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('favorite-2')));
    await tester.pumpAndSettle();
    expect(find.text('Favoris (2)'), findsOneWidget);
  });
}

class _FakeListingApi extends ListingApi {
  @override
  Future<ListingFavoritesPage> favorites({
    int page = 1,
    int perPage = 20,
    String sort = 'recent',
    String? availabilityStatus,
  }) async {
    final items = [
      _listing(
        id: 1,
        title: 'Appartement disponible',
        status: 'available',
        rent: 400,
      ),
      _listing(id: 2, title: 'Maison louée', status: 'rented', rent: 180),
    ];

    if (availabilityStatus != null) {
      items.removeWhere(
        (listing) => listing.availabilityStatus != availabilityStatus,
      );
    }
    if (sort == 'rent_asc') {
      items.sort((a, b) => a.monthlyRent.compareTo(b.monthlyRent));
    } else if (sort == 'rent_desc') {
      items.sort((a, b) => b.monthlyRent.compareTo(a.monthlyRent));
    }

    return ListingFavoritesPage(
      items: items,
      currentPage: page,
      lastPage: page,
      total: items.length,
      hasMore: false,
      availableCount: 1,
      rentedCount: 1,
      allCount: 2,
      favoriteIds: {1, 2},
    );
  }
}

Listing _listing({
  required int id,
  required String title,
  required String status,
  required double rent,
}) {
  return Listing(
    id: id,
    title: title,
    propertyType: id == 1 ? 'apartment' : 'house',
    neighborhood: 'Katindo',
    monthlyRent: rent,
    currency: 'USD',
    bedrooms: 2,
    description: 'Logement test',
    status: 'published',
    availabilityStatus: status,
  );
}
