import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logefacile/features/auth/presentation/providers/auth_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:logefacile/features/listings/data/listing_api.dart';
import 'package:logefacile/features/listings/presentation/pages/listing_search_screen.dart';
import 'package:logefacile/features/listings/presentation/providers/listing_favorite_provider.dart';
import 'package:logefacile/features/listings/presentation/providers/public_listing_provider.dart';
import 'package:provider/provider.dart';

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
          ChangeNotifierProvider(create: (_) => AuthProvider()),
          ChangeNotifierProvider.value(value: provider),
          ChangeNotifierProvider(
            create: (_) => ListingFavoriteProvider(api: api),
          ),
        ],
        child: const MaterialApp(
          home: ListingSearchScreen(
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
    expect(find.text('Villa'), findsOneWidget);
    expect(find.text('Les plus populaires'), findsNWidgets(2));
  });

  testWidgets('listing search displays API results', (tester) async {
    final api = _FakeListingApi();
    final provider = PublicListingProvider(api: api);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => AuthProvider()),
          ChangeNotifierProvider.value(value: provider),
          ChangeNotifierProvider(
            create: (_) => ListingFavoriteProvider(api: api),
          ),
        ],
        child: const MaterialApp(home: ListingSearchScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Maison Himbi'), findsOneWidget);
    expect(find.text('Disponible'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'Himbi');
    await tester.tap(find.byTooltip('Filtres'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(6), '200');
    await tester.enterText(find.byType(TextFormField).at(7), '3');
    await tester.tap(find.text('Appliquer'));
    await tester.pumpAndSettle();

    expect(api.lastQuery, 'Himbi');
    expect(api.lastNeighborhood, isNull);
    expect(api.lastMaxRent, 200);
    expect(api.lastBedrooms, 3);

    await tester.tap(find.byTooltip('Filtres'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Réinitialiser'));
    await tester.pumpAndSettle();

    expect(api.lastQuery, isNull);
    expect(api.lastNeighborhood, isNull);
    expect(api.lastMaxRent, isNull);
    expect(api.lastBedrooms, isNull);
    expect(
      find.text(
        'Aucun logement disponible pour le moment. Réessayez plus tard.',
      ),
      findsNothing,
    );
    expect(find.text('Maison Himbi'), findsOneWidget);
  });

  testWidgets('empty catalog is distinct from an API error', (tester) async {
    final provider = PublicListingProvider(api: _FakeListingApi(empty: true));

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => AuthProvider()),
          ChangeNotifierProvider.value(value: provider),
          ChangeNotifierProvider(
            create: (_) =>
                ListingFavoriteProvider(api: _FakeListingApi(empty: true)),
          ),
        ],
        child: const MaterialApp(home: ListingSearchScreen()),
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
    final provider = PublicListingProvider(
      api: _FakeListingApi(throwError: true),
    );

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => AuthProvider()),
          ChangeNotifierProvider.value(value: provider),
          ChangeNotifierProvider(
            create: (_) =>
                ListingFavoriteProvider(api: _FakeListingApi(throwError: true)),
          ),
        ],
        child: const MaterialApp(home: ListingSearchScreen()),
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
  double? lastMaxRent;
  int? lastBedrooms;
  String? lastPropertyType;
  String lastSort = 'recent';

  @override
  Future<Map<String, dynamic>> publicList({
    int page = 1,
    int perPage = 15,
    String? query,
    String? neighborhood,
    String? province,
    String? city,
    String? territory,
    String? commune,
    double? minRent,
    double? maxRent,
    String? currency,
    int? bedrooms,
    int? bedroomsMin,
    String bedroomsMode = 'exact',
    String? propertyType,
    String sort = 'recent',
  }) async {
    lastQuery = query;
    lastNeighborhood = neighborhood;
    lastMaxRent = maxRent;
    lastBedrooms = bedrooms;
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
      'pagination': {'current_page': page, 'has_more': false},
    };
  }
}
