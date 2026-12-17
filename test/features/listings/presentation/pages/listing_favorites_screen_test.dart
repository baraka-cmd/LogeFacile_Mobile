import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logefacile/features/listings/data/listing_api.dart';
import 'package:logefacile/features/listings/domain/entities/listing.dart';
import 'package:logefacile/features/listings/presentation/pages/listing_favorites_screen.dart';
import 'package:logefacile/features/listings/presentation/providers/listing_favorite_provider.dart';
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

    await tester.enterText(find.byKey(const ValueKey('favorites-search')), 'Maison');
    await tester.pumpAndSettle();
    expect(find.text('Maison louée'), findsOneWidget);
    expect(find.text('Appartement disponible'), findsNothing);
    await tester.tap(find.byTooltip('Effacer la recherche'));
    await tester.pumpAndSettle();
    expect(find.text('Appartement disponible'), findsOneWidget);
    expect(find.text('Maison louée'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('filter-available')));
    await tester.pumpAndSettle();

    expect(find.text('1 logement'), findsOneWidget);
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

    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('favorite-2')));
    await tester.pump();
    expect(
      find.text('Ce logement n’est plus disponible à la location.'),
      findsOneWidget,
    );
  });
}

class _FakeListingApi extends ListingApi {
  @override
  Future<List<Listing>> favorites() async => [
    _listing(
      id: 1,
      title: 'Appartement disponible',
      status: 'available',
      rent: 400,
    ),
    _listing(id: 2, title: 'Maison louée', status: 'rented', rent: 180),
  ];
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
