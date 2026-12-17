import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logefacile/features/home/presentation/widgets/home_appbar.dart';
import 'package:logefacile/features/listings/data/listing_api.dart';
import 'package:logefacile/features/listings/presentation/providers/listing_favorite_provider.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets('tenant home app bar shows housing search and favorites only', (
    tester,
  ) async {
    final favorites = ListingFavoriteProvider(api: _FakeListingApi());

    await tester.pumpWidget(
      ChangeNotifierProvider<ListingFavoriteProvider>.value(
        value: favorites,
        child: const MaterialApp(home: HomeAppBar(isTenant: true, isAuthenticated: true)),
      ),
    );

    expect(find.text('Rechercher un logement...'), findsOneWidget);
    expect(find.byTooltip('Mes favoris'), findsOneWidget);
    expect(find.byTooltip('Panier'), findsNothing);
    expect(find.byTooltip('Notifications'), findsNothing);
  });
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
