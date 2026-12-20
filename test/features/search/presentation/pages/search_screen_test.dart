import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logefacile/features/auth/presentation/providers/auth_provider.dart';
import 'package:logefacile/features/listings/data/listing_api.dart';
import 'package:logefacile/features/listings/presentation/providers/listing_favorite_provider.dart';
import 'package:logefacile/features/listings/presentation/providers/public_listing_provider.dart';
import 'package:logefacile/features/search/presentation/pages/search_screen.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets('general search displays real housing listings', (tester) async {
    final api = _FakeListingApi();

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => AuthProvider()),
          ChangeNotifierProvider(
            create: (_) => PublicListingProvider(api: api),
          ),
          ChangeNotifierProvider(
            create: (_) => ListingFavoriteProvider(api: api),
          ),
        ],
        child: const MaterialApp(home: SearchScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Maison de location à Himbi'), findsOneWidget);
    expect(find.text('Produit test'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}

class _FakeListingApi extends ListingApi {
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
  }) async => {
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
    'pagination': {'current_page': page, 'has_more': false},
  };
}
