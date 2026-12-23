import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:logefacile/features/shared/listings/data/listing_api.dart';
import 'package:logefacile/features/locataire/listings/presentation/providers/listing_favorite_provider.dart';
import 'package:logefacile/features/locataire/listings/presentation/providers/public_listing_provider.dart';
import 'package:logefacile/features/locataire/discovery/search/presentation/pages/search_screen.dart';
import 'package:provider/provider.dart';
import 'package:logefacile/features/locataire/discovery/search/presentation/providers/search_provider.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('general search displays real housing listings', (tester) async {
    final api = _FakeListingApi();

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => SearchProvider()),
          ChangeNotifierProvider(
            create: (_) => PublicListingProvider(api: api),
          ),
          ChangeNotifierProvider(
            create: (_) => ListingFavoriteProvider(api: api),
          ),
        ],
        child: MaterialApp(home: SearchScreen(api: api)),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Maison de location à Himbi'), findsOneWidget);
    expect(find.text('Produit test'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('search screen displays live catalogue-based popular searches', (
    tester,
  ) async {
    final api = _FakeListingApi();
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => SearchProvider()),
          ChangeNotifierProvider(
            create: (_) => PublicListingProvider(api: api),
          ),
          ChangeNotifierProvider(
            create: (_) => ListingFavoriteProvider(api: api),
          ),
        ],
        child: MaterialApp(home: SearchScreen(api: api)),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('SUGGESTIONS DU CATALOGUE'), findsOneWidget);
    await tester.tap(find.text('Logements à Himbi · 2 annonces'));
    await tester.pumpAndSettle();
    expect(api.lastQuery, 'Himbi');
  });

  testWidgets('search entry point forwards the initial query to the listing API', (
    tester,
  ) async {
    final api = _FakeListingApi();

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => SearchProvider()),
          ChangeNotifierProvider(
            create: (_) => PublicListingProvider(api: api),
          ),
          ChangeNotifierProvider(
            create: (_) => ListingFavoriteProvider(api: api),
          ),
        ],
        child: MaterialApp(home: SearchScreen(initialQuery: 'Himbi', api: api)),
      ),
    );
    await tester.pumpAndSettle();

    expect(api.lastQuery, 'Himbi');
    expect(
      tester.widget<TextField>(find.byType(TextField).first).controller?.text,
      'Himbi',
    );
    expect(tester.takeException(), isNull);
  });
}

class _FakeListingApi extends ListingApi {
  String? lastQuery;
  @override
  Future<Map<String, dynamic>> publicSuggestions(String query) async => const {
    'neighborhoods': [],
    'property_types': [],
    'listings': [],
    'popular_searches': [
      {
        'label': 'Logements à Himbi',
        'query': 'Himbi',
        'count': 2,
        'type': 'neighborhood',
      },
    ],
  };

  @override
  Future<Map<String, dynamic>> publicList({
    int page = 1,
    int perPage = 15,
    String? query,
    String? province,
    String? city,
    String? territory,
    String? commune,
    String? neighborhood,
    double? minRent,
    double? maxRent,
    String? currency,
    int? bedroomsMin,
    String bedroomsMode = 'exact',
    int? bedrooms,
    String? propertyType,
    String sort = 'recent',
  }) async {
    lastQuery = query;
    return {
    'success': true,
    'data': [
      {
        'id': 1,
        'title': 'Maison de location à Himbi',
        'property_type': 'house',
        'neighborhood': 'Himbi',
        'monthly_rent': 180,
        'currency': 'USD',
        'bedrooms': 3,
        'description': 'Logement disponible dans un quartier calme.',
        'status': 'published',
        'availability_status': 'available',
      },
    ],
    'pagination': {'current_page': page, 'has_more': false, 'total': 1, 'per_page': 15, 'last_page': 1},
    };
  }
}
