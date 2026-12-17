import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logefacile/features/auth/domain/entities/user.dart';
import 'package:logefacile/features/auth/domain/repositories/auth_repository.dart';
import 'package:logefacile/features/auth/presentation/providers/auth_provider.dart';
import 'package:logefacile/features/listings/data/listing_api.dart';
import 'package:logefacile/features/listings/presentation/pages/my_listings_screen.dart';
import 'package:logefacile/features/listings/presentation/providers/listing_provider.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets('owner listings show a readable, actionable housing card', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final auth = AuthProvider(authRepository: _FakeAuthRepository());
    await auth.login(email: 'owner@example.test', password: 'password');
    final listingProvider = ListingProvider(api: _FakeListingApi());

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<AuthProvider>.value(value: auth),
          ChangeNotifierProvider<ListingProvider>.value(value: listingProvider),
        ],
        child: const MaterialApp(home: MyListingsScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Mes annonces'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Maison lumineuse à Himbi'),
      240,
      scrollable: find.descendant(
        of: find.byKey(const ValueKey('owner-listings-list')),
        matching: find.byType(Scrollable),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Maison lumineuse à Himbi'), findsOneWidget);
    expect(find.text('250 USD'), findsOneWidget);
    expect(find.text('Gérer l’annonce'), findsOneWidget);
    final exception = tester.takeException();
    if (exception != null) {
      debugPrint(exception.toString());
    }
    expect(exception, isNull);
  });
}

class _FakeAuthRepository implements AuthRepository {
  @override
  Future<User> login({
    required String email,
    required String password,
    bool rememberMe = false,
  }) async => User(id: 3, name: 'Jean', email: email, roles: const ['owner']);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeListingApi extends ListingApi {
  @override
  Future<Map<String, dynamic>> list({
    int page = 1,
    String? status,
    String? availabilityStatus,
    String? filter,
    String? search,
    String? propertyType,
    String sort = 'recent',
    int perPage = 15,
  }) async => {
    'data': [
      {
        'id': 7,
        'owner_id': 3,
        'title': 'Maison lumineuse à Himbi',
        'property_type': 'house',
        'neighborhood': 'Himbi',
        'monthly_rent': 250,
        'currency': 'USD',
        'bedrooms': 3,
        'description': 'Maison avec terrasse, proche des commodités.',
        'status': 'published',
        'availability_status': 'available',
        'favorites_count': 4,
        'visits_count': 2,
      },
    ],
    'pagination': {'has_more': false},
  };
}
