import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logefacile/routes/app_routes.dart';
import 'package:logefacile/routes/route_generator.dart';
import 'package:logefacile/features/shared/auth/presentation/providers/auth_provider.dart';
import 'package:logefacile/features/locataire/discovery/categories/presentation/pages/category_list_screen.dart';
import 'package:logefacile/features/shared/listings/data/listing_api.dart';
import 'package:logefacile/features/locataire/listings/presentation/providers/public_listing_provider.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets('the Explorer route opens the housing category screen', (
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
          onGenerateRoute: RouteGenerator.generate,
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () =>
                    Navigator.of(context).pushNamed(AppRoutes.explore),
                child: const Text('Open Explorer'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open Explorer'));
    await tester.pumpAndSettle();

    expect(find.text('Explorer les logements'), findsOneWidget);
    expect(find.text('Types de logements'), findsOneWidget);
    expect(find.text('Appartement'), findsWidgets);
  });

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
        child: const MaterialApp(home: CategoryListScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Explorer'), findsWidgets);
    expect(find.text('Types de logements'), findsOneWidget);
    expect(find.text('Appartement'), findsWidgets);
    expect(find.text('Villa'), findsWidgets);
    expect(find.text('Électronique'), findsNothing);
  });
}

class _TenantAuthProvider extends AuthProvider {
  @override
  bool get isTenant => true;
}

class _FakeListingApi extends ListingApi {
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
    int? bedrooms,
    int? bedroomsMin,
    String bedroomsMode = 'exact',
    String? propertyType,
    String sort = 'recent',
  }) async {
    return {
      'success': true,
      'data': [
        _listing(1, 'apartment', 'Appartement Himbi'),
        _listing(2, 'villa', 'Villa Katindo'),
      ],
      'pagination': {'current_page': page, 'has_more': false, 'total': 2},
    };
  }

  @override
  Future<List<Map<String, dynamic>>> publicCategories() async => [
    {'id': 0, 'slug': 'all', 'name': 'Tous', 'listings_count': 2},
    {'id': 1, 'slug': 'apartment', 'name': 'Appartement', 'listings_count': 1},
    {'id': 2, 'slug': 'villa', 'name': 'Villa', 'listings_count': 1},
  ];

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
