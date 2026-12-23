import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logefacile/features/shared/auth/presentation/providers/auth_provider.dart';
import 'package:logefacile/features/shared/auth/domain/entities/user.dart';
import 'package:logefacile/features/shared/listings/data/listing_api.dart';
import 'package:logefacile/features/shared/listings/domain/entities/listing.dart';
import 'package:logefacile/features/locataire/listings/presentation/pages/listing_detail_screen.dart';
import 'package:logefacile/features/locataire/listings/presentation/providers/listing_favorite_provider.dart';
import 'package:logefacile/features/locataire/listings/presentation/providers/public_listing_provider.dart';
import 'package:logefacile/features/shared/reviews/data/listing_reviews_api.dart';
import 'package:logefacile/features/locataire/reviews/presentation/providers/listing_reviews_provider.dart';
import 'package:logefacile/features/shared/visits/domain/repositories/visit_repository.dart';
import 'package:logefacile/features/shared/visits/presentation/providers/visit_provider.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets('listing details show owner contact and availability', (
    tester,
  ) async {
    final api = _FakeListingApi();
    final favoriteProvider = ListingFavoriteProvider(api: api);
    final listingProvider = PublicListingProvider(api: api);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<ListingFavoriteProvider>.value(
            value: favoriteProvider,
          ),
          ChangeNotifierProvider<PublicListingProvider>.value(
            value: listingProvider,
          ),
          ChangeNotifierProvider<AuthProvider>.value(
            value: _AuthenticatedTenantProvider(),
          ),
          ChangeNotifierProvider<ListingReviewsProvider>(
            create: (_) =>
                ListingReviewsProvider(api: _FakeListingReviewsApi()),
          ),
          ChangeNotifierProvider<VisitProvider>(
            create: (_) => VisitProvider(repository: _UnusedVisitRepository()),
          ),
        ],
        child: MaterialApp(home: ListingDetailScreen(listingId: 7, api: api)),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('Appartement moderne'), findsWidgets);
    expect(find.textContaining('Katindo'), findsWidgets);
    expect(find.text('Disponible'), findsOneWidget);

    await tester.drag(find.byType(CustomScrollView), const Offset(0, -700));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('Jean Kambale'), findsOneWidget);
    expect(find.text('Appeler'), findsOneWidget);
    expect(find.text('WhatsApp'), findsOneWidget);

    await tester.ensureVisible(find.text('Demander une visite'));
    await tester.tap(find.text('Demander une visite'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('Envoyer la demande'), findsOneWidget);
    expect(
      find.textContaining('La demande ne réserve pas le logement'),
      findsOneWidget,
    );
  });

  testWidgets('rented listing does not offer visits or owner contact actions', (
    tester,
  ) async {
    final api = _FakeListingApi(availabilityStatus: 'rented');
    final favoriteProvider = ListingFavoriteProvider(api: api);
    final listingProvider = PublicListingProvider(api: api);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<ListingFavoriteProvider>.value(
            value: favoriteProvider,
          ),
          ChangeNotifierProvider<PublicListingProvider>.value(
            value: listingProvider,
          ),
          ChangeNotifierProvider<AuthProvider>.value(
            value: _AuthenticatedTenantProvider(),
          ),
          ChangeNotifierProvider<ListingReviewsProvider>(
            create: (_) =>
                ListingReviewsProvider(api: _FakeListingReviewsApi()),
          ),
          ChangeNotifierProvider<VisitProvider>(
            create: (_) => VisitProvider(repository: _UnusedVisitRepository()),
          ),
        ],
        child: MaterialApp(home: ListingDetailScreen(listingId: 7, api: api)),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('Loué'), findsWidgets);
    expect(find.text('Demander une visite'), findsNothing);

    await tester.drag(find.byType(CustomScrollView), const Offset(0, -700));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('Appeler'), findsNothing);
    expect(find.text('WhatsApp'), findsNothing);
  });
}

class _AuthenticatedTenantProvider extends AuthProvider {
  @override
  bool get isAuthenticated => true;

  @override
  bool get isTenant => true;

  @override
  User? get user => const User(
    id: 4,
    name: 'Locataire',
    email: 'tenant@example.test',
    roles: ['tenant'],
  );
}

class _UnusedVisitRepository implements VisitRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeListingReviewsApi extends ListingReviewsApi {
  @override
  Future<Map<String, dynamic>> eligibility(int listingId) async => {
    'data': {'can_review': false, 'review_status': 'not_eligible'},
  };

  @override
  Future<Map<String, dynamic>> getListingReviews(
    int listingId, {
    int page = 1,
    int? rating,
    String sortBy = 'recent',
    bool withPhotos = false,
  }) async => {
    'data': [],
    'stats': {
      'average_rating': 0,
      'total_reviews': 0,
      'rating_distribution': {},
    },
    'pagination': {'current_page': 1, 'last_page': 1},
  };
}

class _FakeListingApi extends ListingApi {
  _FakeListingApi({this.availabilityStatus = 'available'});

  final String availabilityStatus;

  @override
  Future<Listing> publicGetById(int id) async => Listing(
    id: 7,
    ownerId: null,
    title: 'Appartement moderne',
    neighborhood: 'Katindo',
    monthlyRent: 180,
    currency: 'USD',
    bedrooms: 3,
    description: 'Appartement disponible.',
    status: 'published',
    availabilityStatus: availabilityStatus,
    ownerName: 'Jean Kambale',
    ownerPhone: '+243810000000',
  );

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
