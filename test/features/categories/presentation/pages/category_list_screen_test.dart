import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logefacile/features/auth/presentation/providers/auth_provider.dart';
import 'package:logefacile/features/categories/presentation/pages/category_list_screen.dart';
import 'package:logefacile/routes/app_routes.dart';
import 'package:logefacile/features/listings/data/listing_api.dart';
import 'package:logefacile/features/listings/presentation/providers/public_listing_provider.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets('Explorer shows LogeFacile housing categories for tenants', (
    tester,
  ) async {
    final provider = PublicListingProvider(api: _FakeListingApi());

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<AuthProvider>(
            create: (_) => _TenantAuthProvider(),
          ),
          ChangeNotifierProvider<PublicListingProvider>.value(value: provider),
        ],
        child: MaterialApp(
          home: const CategoryListScreen(),
          routes: {
            AppRoutes.listingList: (_) => const Scaffold(
              body: Center(child: Text('Catalogue national')),
            ),
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Explorer'), findsOneWidget);
    expect(find.text('Types de logements'), findsOneWidget);
    expect(find.text('Appartement'), findsWidgets);
    expect(find.text('Villa'), findsWidgets);
    expect(find.text('Électronique'), findsNothing);

    await tester.tap(find.byType(TextField));
    await tester.pumpAndSettle();
    expect(find.text('Catalogue national'), findsOneWidget);
  });
}

class _TenantAuthProvider extends AuthProvider {
  @override
  bool get isTenant => true;
}

class _FakeListingApi extends ListingApi {
  @override
  Future<Map<String, dynamic>> publicCategories() async => {
    'success': true,
    'data': [
      {'type': 'apartment', 'available_listings_count': 25, 'is_featured': false},
      {'type': 'house', 'available_listings_count': 18, 'is_featured': false},
      {'type': 'studio', 'available_listings_count': 7, 'is_featured': false},
      {'type': 'villa', 'available_listings_count': 4, 'is_featured': false},
    ],
    'meta': {'total_available_listings_count': 54},
  };

  @override
  Future<Map<String, dynamic>> publicList({
    int page = 1,
    String? queryText,
    String? neighborhood,
    double? minRent,
    double? maxRent,
    String? currency,
    int? bedrooms,
    String? propertyType,
    String sort = 'recent',
  }) async {
    return {
      'success': true,
      'data': [
        _listing(1, 'apartment', 'Appartement Himbi'),
        _listing(2, 'villa', 'Villa Katindo'),
      ],
      'pagination': {'total': 1, 'current_page': page, 'has_more': false},
    };
  }

  Map<String, dynamic> _listing(int id, String type, String title) => {
    'id': id,
    'title': title,
    'property_type': type,
    'neighborhood': 'Himbi',
    'monthly_rent': 180,
    'currency': 'USD',
    'bedrooms': 2,
    'description': 'Logement de démonstration.',
    'status': 'published',
    'availability_status': 'available',
  };
}
