import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:logefacile/features/shared/listings/data/listing_api.dart';
import 'package:logefacile/features/locataire/listings/presentation/pages/listing_search_screen.dart';
import 'package:logefacile/features/locataire/listings/presentation/providers/listing_favorite_provider.dart';
import 'package:logefacile/features/locataire/listings/presentation/providers/public_listing_provider.dart';
import 'package:provider/provider.dart';
import 'package:logefacile/features/locataire/discovery/search/presentation/providers/search_provider.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('section searches preserve their sort and category', (
    tester,
  ) async {
    final api = _FakeListingApi();
    final provider = PublicListingProvider(api: api);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => SearchProvider()),
          ChangeNotifierProvider.value(value: provider),
          ChangeNotifierProvider(
            create: (_) => ListingFavoriteProvider(api: api),
          ),
        ],
        child: MaterialApp(
          home: ListingSearchScreen(
            api: api,
            initialPropertyType: 'villa',
            initialSort: 'popular',
            sectionTitle: 'Les plus populaires',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(api.lastPropertyType, 'villa');
    expect(api.lastSort, 'popular');
    expect(find.text('Villa'), findsWidgets);
    expect(find.text('Les plus populaires'), findsNWidgets(2));
  });

  testWidgets('national location filters are sent to the public housing API', (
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
        child: MaterialApp(home: ListingSearchScreen(api: api)),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Filtres'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('filter-province')), 'Nord-Kivu');
    await tester.enterText(find.byKey(const ValueKey('filter-city')), 'Goma');
    await tester.enterText(find.byKey(const ValueKey('filter-territory')), 'Nyiragongo');
    await tester.enterText(find.byKey(const ValueKey('filter-commune')), 'Goma');
    await tester.enterText(find.byKey(const ValueKey('filter-neighborhood')), 'Himbi');
    await tester.ensureVisible(find.text('Appliquer'));
    await tester.tap(find.text('Appliquer'));
    await tester.pumpAndSettle();

    expect(api.lastProvince, 'Nord-Kivu');
    expect(api.lastCity, 'Goma');
    expect(api.lastTerritory, 'Nyiragongo');
    expect(api.lastCommune, 'Goma');
    expect(api.lastNeighborhood, 'Himbi');
    expect(tester.takeException(), isNull);
  });

  testWidgets('listing search displays API results', (tester) async {
    final api = _FakeListingApi();
    final provider = PublicListingProvider(api: api);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => SearchProvider()),
          ChangeNotifierProvider.value(value: provider),
          ChangeNotifierProvider(
            create: (_) => ListingFavoriteProvider(api: api),
          ),
        ],
        child: MaterialApp(home: ListingSearchScreen(api: api)),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Maison Himbi'), findsOneWidget);
    expect(find.text('Disponible'), findsOneWidget);
    expect(find.text('34 logements trouvés'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'Himbi');
    await tester.tap(find.byTooltip('Filtres'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(0), '100');
    await tester.enterText(find.byType(TextFormField).at(1), '200');
    await tester.enterText(find.byKey(const ValueKey('filter-bedrooms')), '3');
    await tester.tap(find.text('Toutes les devises'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('USD').last);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Appliquer'));
    await tester.tap(find.text('Appliquer'));
    await tester.pumpAndSettle();

    expect(api.lastQuery, 'Himbi');
    expect(api.lastMinRent, 100);
    expect(api.lastMaxRent, 200);
    expect(api.lastCurrency, 'USD');
    expect(api.lastBedrooms, 3);
    expect(api.lastBedroomsMode, 'exact');

    await tester.tap(find.byTooltip('Filtres'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Réinitialiser'));
    await tester.tap(find.text('Réinitialiser'));
    await tester.pumpAndSettle();

    expect(api.lastQuery, isNull);
    expect(api.lastMinRent, isNull);
    expect(api.lastMaxRent, isNull);
    expect(api.lastCurrency, isNull);
    expect(api.lastBedrooms, isNull);
    expect(
      find.text(
        'Aucun logement disponible pour le moment. Réessayez plus tard.',
      ),
      findsNothing,
    );
    expect(find.text('Maison Himbi'), findsOneWidget);
  });

  testWidgets('selecting a neighborhood suggestion applies a structured neighborhood filter', (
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
        child: MaterialApp(home: ListingSearchScreen(api: api)),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).first, 'Him');
    await tester.pump(const Duration(milliseconds: 450));
    await tester.pumpAndSettle();

    final neighborhoodSuggestion = find.widgetWithText(ListTile, 'Himbi').first;
    await tester.tap(neighborhoodSuggestion);
    await tester.pumpAndSettle();

    expect(api.lastQuery, 'Himbi');
    expect(api.lastNeighborhood, 'Himbi');
  });

  testWidgets('property suggestions render Listing models instead of product models', (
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
        child: MaterialApp(home: ListingSearchScreen(api: api)),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).first, 'Him');
    await tester.pump(const Duration(milliseconds: 450));
    await tester.pumpAndSettle();

    expect(find.text('Appartement moderne à Himbi'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('property type suggestion applies the Listing property type filter', (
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
        child: MaterialApp(home: ListingSearchScreen(api: api)),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).first, 'App');
    await tester.pump(const Duration(milliseconds: 450));
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(ListTile, 'Appartement'));
    await tester.pumpAndSettle();

    expect(api.lastPropertyType, 'apartment');
    expect(tester.takeException(), isNull);
  });

  testWidgets('minimum bedroom filter is sent as a minimum and keeps the search screen open', (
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
        child: MaterialApp(home: ListingSearchScreen(api: api)),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Filtres'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(2), '3');
    await tester.tap(find.text('Exactement ce nombre'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Au moins ce nombre').last);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Appliquer'));
    await tester.tap(find.text('Appliquer'));
    await tester.pumpAndSettle();

    expect(api.lastBedrooms, 3);
    expect(api.lastBedroomsMode, 'minimum');
    expect(find.text('Explorer les logements'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('empty catalog is distinct from an API error', (tester) async {
    final api = _FakeListingApi(empty: true);
    final provider = PublicListingProvider(api: api);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => SearchProvider()),
          ChangeNotifierProvider.value(value: provider),
          ChangeNotifierProvider(
            create: (_) => ListingFavoriteProvider(api: api),
          ),
        ],
        child: MaterialApp(home: ListingSearchScreen(api: api)),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Aucun logement trouvé'), findsOneWidget);
    expect(
      find.text(
        'Aucun logement disponible pour le moment. Réessayez plus tard.',
      ),
      findsOneWidget,
    );
    expect(find.text('Réessayer'), findsNothing);
  });

  testWidgets('catalog API errors offer a retry action', (tester) async {
    final api = _FakeListingApi(throwError: true);
    final provider = PublicListingProvider(api: api);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => SearchProvider()),
          ChangeNotifierProvider.value(value: provider),
          ChangeNotifierProvider(
            create: (_) => ListingFavoriteProvider(api: api),
          ),
        ],
        child: MaterialApp(home: ListingSearchScreen(api: api)),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('Erreur réseau simulée'), findsOneWidget);
    expect(find.text('Réessayer'), findsOneWidget);
  });
}

class _FakeListingApi extends ListingApi {
  _FakeListingApi({this.empty = false, this.throwError = false});

  final bool empty;
  final bool throwError;
  String? lastQuery;
  String? lastNeighborhood;
  String? lastProvince;
  String? lastCity;
  String? lastTerritory;
  String? lastCommune;
  double? lastMinRent;
  double? lastMaxRent;
  String? lastCurrency;
  int? lastBedrooms;
  String lastBedroomsMode = 'exact';
  String? lastPropertyType;
  String lastSort = 'recent';

  @override
  Future<Map<String, dynamic>> publicSuggestions(String query) async => {
    'neighborhoods': query.isEmpty
        ? <Map<String, dynamic>>[]
        : <Map<String, dynamic>>[
            {'label': 'Himbi', 'type': 'neighborhood'},
          ],
    'property_types': query.isEmpty
        ? <Map<String, dynamic>>[]
        : <Map<String, dynamic>>[
            {'label': 'Appartement', 'value': 'apartment', 'type': 'property_type'},
          ],
    'listings': query.isEmpty
        ? <Map<String, dynamic>>[]
        : <Map<String, dynamic>>[
            {
              'id': 2,
              'title': 'Appartement moderne à Himbi',
              'property_type': 'apartment',
              'neighborhood': 'Himbi',
              'monthly_rent': 250,
              'currency': 'USD',
              'bedrooms': 3,
              'photo': {'url': ''},
            },
          ],
    'popular_searches': <Map<String, dynamic>>[],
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
    String? currency,
    int? bedroomsMin,
    String bedroomsMode = 'exact',
    double? maxRent,
    int? bedrooms,
    String? propertyType,
    String sort = 'recent',
  }) async {
    lastQuery = query;
    lastNeighborhood = neighborhood;
    lastProvince = province;
    lastCity = city;
    lastTerritory = territory;
    lastCommune = commune;
    lastMinRent = minRent;
    lastMaxRent = maxRent;
    lastCurrency = currency;
    lastBedrooms = bedroomsMin ?? bedrooms;
    lastBedroomsMode = bedroomsMode;
    lastPropertyType = propertyType;
    lastSort = sort;
    if (throwError) throw Exception('Erreur réseau simulée');
    return {
      'success': true,
      'data': empty
          ? []
          : [
              {
                'id': 1,
                'title': 'Maison Himbi',
                'neighborhood': 'Himbi',
                'monthly_rent': 180,
                'currency': 'USD',
                'bedrooms': 3,
                'description': 'Maison disponible.',
                'status': 'published',
                'availability_status': 'available',
              },
            ],
      'pagination': {'current_page': page, 'has_more': !empty && page == 1, 'total': empty ? 0 : 34, 'per_page': 15, 'last_page': empty ? 1 : 3},
    };
  }
}
