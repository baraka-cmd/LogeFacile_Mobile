import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logefacile/features/home/presentation/widgets/home_appbar.dart';
import 'package:logefacile/features/auth/domain/entities/user.dart';
import 'package:logefacile/features/auth/presentation/providers/auth_provider.dart';
import 'package:logefacile/features/notifications/presentation/providers/notification_provider.dart';
import 'package:logefacile/features/listings/data/listing_api.dart';
import 'package:logefacile/features/listings/presentation/providers/listing_favorite_provider.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets('tenant home app bar shows housing search and favorites only', (
    tester,
  ) async {
    final favorites = ListingFavoriteProvider(api: _FakeListingApi());

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<ListingFavoriteProvider>.value(
            value: favorites,
          ),
          ChangeNotifierProvider<AuthProvider>.value(
            value: _AuthenticatedTenantProvider(),
          ),
          ChangeNotifierProvider<NotificationProvider>(
            create: (_) => NotificationProvider(),
          ),
        ],
        child: const MaterialApp(
          home: Scaffold(
            drawer: Drawer(),
            body: HomeAppBar(
              isTenant: true,
              isAuthenticated: true,
              isHousingCatalog: true,
            ),
          ),
        ),
      ),
    );

    expect(find.text('Toute la RDC · Ville, quartier ou logement...'), findsOneWidget);
    expect(find.byTooltip('Mes favoris'), findsOneWidget);
    expect(find.byTooltip('Panier'), findsNothing);
    expect(find.byTooltip('Notifications'), findsOneWidget);
    expect(find.byTooltip('Menu du compte'), findsOneWidget);
    await tester.tap(find.byTooltip('Menu du compte'));
    await tester.pumpAndSettle();
    expect(find.text('Mon profil'), findsOneWidget);
    expect(find.text('Paramètres'), findsOneWidget);
    expect(find.text('Aide et assistance'), findsOneWidget);
    expect(find.text('Déconnexion'), findsOneWidget);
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

class _AuthenticatedTenantProvider extends AuthProvider {
  @override
  bool get isAuthenticated => true;

  @override
  User? get user => const User(
    id: 1,
    name: 'Locataire Test',
    email: 'tenant@example.test',
    roles: ['tenant'],
  );
}
