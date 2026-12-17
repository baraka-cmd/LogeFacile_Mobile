import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logefacile/features/home/presentation/widgets/home_appbar.dart';
import 'package:logefacile/features/listings/data/listing_api.dart';
import 'package:logefacile/features/listings/domain/entities/listing.dart';
import 'package:logefacile/features/listings/presentation/providers/listing_favorite_provider.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets('tenant home app bar shows housing search, favorites and notifications', (
    tester,
  ) async {
    final favorites = ListingFavoriteProvider(api: _FakeListingApi());

    await tester.pumpWidget(
      ChangeNotifierProvider<ListingFavoriteProvider>.value(
        value: favorites,
        child: const MaterialApp(home: HomeAppBar(isTenant: true)),
      ),
    );

    expect(find.text('Toute la RDC · Ville, quartier ou logement...'), findsOneWidget);
    expect(find.byTooltip('Mes favoris'), findsOneWidget);
    expect(find.byTooltip('Panier'), findsNothing);
    expect(find.byTooltip('Notifications'), findsOneWidget);
  });
}

class _FakeListingApi extends ListingApi {
  @override
  Future<List<Listing>> favorites() async => [];
}
