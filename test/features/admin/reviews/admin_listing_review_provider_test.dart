import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:logefacile/features/shared/auth/domain/entities/user.dart';
import 'package:logefacile/features/shared/auth/presentation/providers/auth_provider.dart';
import 'package:logefacile/features/admin/reviews/data/models/admin_listing_review_model.dart';
import 'package:logefacile/features/admin/reviews/data/sources/admin_listing_review_api.dart';
import 'package:logefacile/features/admin/reviews/presentation/providers/admin_listing_review_provider.dart';
import 'package:logefacile/features/admin/reviews/presentation/screens/admin_listing_review_detail_screen.dart';
import 'package:logefacile/features/admin/reviews/presentation/screens/admin_listing_reviews_screen.dart';

class FakeAdminListingReviewApi extends AdminListingReviewApi {
  Map<String, String>? reviewFilters;
  Map<String, String>? reportFilters;
  String? moderatedAction;
  String? reportDecision;
  bool fail = false;
  bool failReports = false;

  @override
  Future<Map<String, dynamic>> listReviews(Map<String, String> filters) async {
    if (fail) throw Exception('Erreur de test');
    reviewFilters = filters;
    return {
      'data': [
        {
          'id': 9,
          'listing_id': 4,
          'rating': 2,
          'content': 'Logement bruyant.',
          'publication_status': 'published',
          'reports_count': 1,
          'open_reports_count': 1,
          'tenant': {'id': 7, 'name': 'Locataire'},
          'owner': {'id': 2, 'name': 'Propriétaire'},
          'listing': {'title': 'Maison Himbi', 'neighborhood': 'Himbi'},
        },
      ],
      'statistics': {'total_reviews': 1, 'reported_reviews': 1},
      'pagination': {'current_page': 1, 'last_page': 1, 'total': 1},
    };
  }

  @override
  Future<Map<String, dynamic>> listReports(Map<String, String> filters) async {
    if (failReports) throw Exception('Erreur signalements');
    reportFilters = filters;
    return {
      'data': [
        {
          'id': 12,
          'reason': 'insulting_content',
          'status': 'open',
          'review': {
            'id': 9,
            'rating': 2,
            'content_excerpt': 'Logement bruyant.',
            'publication_status': 'published',
            'listing': {'title': 'Maison Himbi', 'neighborhood': 'Himbi'},
          },
          'reporter': {'id': 3, 'name': 'Rapporteur'},
        },
      ],
      'pagination': {'current_page': 1, 'last_page': 1},
    };
  }

  @override
  Future<Map<String, dynamic>> detail(int reviewId) async => {
    'data': {
      'id': reviewId,
      'listing_id': 4,
      'rating': 2,
      'content': 'Logement bruyant.',
      'publication_status': 'published',
      'reports_count': 1,
      'open_reports_count': 1,
      'tenant': {'id': 7, 'name': 'Locataire'},
      'owner': {'id': 2, 'name': 'Propriétaire'},
      'listing': {'title': 'Maison Himbi', 'neighborhood': 'Himbi'},
    },
  };

  @override
  Future<List<Map<String, dynamic>>> history(int reviewId) async => [
    {
      'id': 1,
      'action': 'published',
      'old_status': null,
      'new_status': 'published',
      'actor': {'id': 7, 'name': 'Locataire'},
    },
  ];

  @override
  Future<void> moderate(
    int reviewId, {
    required String action,
    required String reasonCode,
    required String adminNote,
  }) async {
    moderatedAction = action;
  }

  @override
  Future<void> resolveReport(
    int reportId, {
    required String decision,
    required String reasonCode,
    required String adminNote,
  }) async {
    reportDecision = decision;
  }
}

class _AdminAuthProvider extends AuthProvider {
  @override
  User? get user => const User(
    id: 1,
    name: 'Administrateur',
    email: 'admin@example.com',
    roles: ['admin'],
  );
}

void main() {
  group('AdminListingReviewModel', () {
    test('maps review, housing, owner, media and nullable response safely', () {
      final model = AdminListingReviewModel.fromJson({
        'id': 9,
        'listing_id': 4,
        'rating': 2,
        'content': 'Critique légitime.',
        'publication_status': 'published',
        'reports_count': 2,
        'open_reports_count': 1,
        'tenant': {'id': 7, 'name': 'Locataire'},
        'owner': {'id': 2, 'name': 'Propriétaire'},
        'listing': {
          'title': 'Maison Himbi',
          'neighborhood': 'Himbi',
          'property_type': 'house',
          'monthly_rent': 250,
          'currency': 'USD',
          'bedrooms': 3,
        },
        'images': [
          {'id': 1, 'position': 0, 'available': false, 'url': null},
        ],
        'owner_response': null,
      });

      expect(model.id, 9);
      expect(model.rating, 2);
      expect(model.listingTitle, 'Maison Himbi');
      expect(model.ownerId, 2);
      expect(model.reportsCount, 2);
      expect(model.images.single.available, isFalse);
      expect(model.ownerResponse, isNull);
    });

    test('maps a report independently from its review status', () {
      final report = AdminListingReviewReportModel.fromJson({
        'id': 12,
        'reason': 'spam',
        'status': 'under_review',
        'review': {
          'id': 9,
          'rating': 1,
          'publication_status': 'published',
          'content_excerpt': 'Commentaire à examiner.',
          'listing': {'title': 'Maison A'},
        },
        'reporter': {'name': 'Rapporteur'},
      });

      expect(report.status, 'under_review');
      expect(report.reviewStatus, 'published');
      expect(report.listingTitle, 'Maison A');
    });
  });

  group('AdminListingReviewProvider', () {
    test('loads backend-filtered reviews and pagination', () async {
      final api = FakeAdminListingReviewApi();
      final provider = AdminListingReviewProvider(api: api);

      await provider.loadReviews(
        search: 'Himbi',
        publicationStatus: 'published',
        ratingBucket: 'negative',
        reported: '1',
        sortBy: 'rating_asc',
      );

      expect(api.reviewFilters?['search'], 'Himbi');
      expect(api.reviewFilters?['publication_status'], 'published');
      expect(api.reviewFilters?['rating_bucket'], 'negative');
      expect(api.reviewFilters?['reported'], '1');
      expect(api.reviewFilters?['sort_by'], 'rating_asc');
      expect(provider.reviews.single.listingTitle, 'Maison Himbi');
      expect(provider.statistics['reported_reviews'], 1);
      expect(provider.lastPage, 1);
      expect(provider.totalReviews, 1);
      expect(provider.error, isNull);
    });

    test('loads report queue, detail and chronological history', () async {
      final api = FakeAdminListingReviewApi();
      final provider = AdminListingReviewProvider(api: api);

      await provider.loadReports(status: 'open');
      expect(provider.reports.single.reviewStatus, 'published');
      expect(api.reportFilters?['status'], 'open');

      final loaded = await provider.loadDetail(9);
      expect(loaded, isTrue);
      expect(provider.selectedReview?.id, 9);
      expect(provider.history.single.action, 'published');
    });

    test('sends exact rating and report date bounds to the API', () async {
      final api = FakeAdminListingReviewApi();
      final provider = AdminListingReviewProvider(api: api);

      await provider.loadReviews(rating: 4);
      expect(api.reviewFilters?['rating'], '4');

      await provider.loadReports(
        status: 'open',
        dateFrom: '2026-12-01',
        dateTo: '2026-12-20',
      );
      expect(api.reportFilters?['date_from'], '2026-12-01');
      expect(api.reportFilters?['date_to'], '2026-12-20');
    });

    test('refreshes detail only after server-confirmed moderation', () async {
      final api = FakeAdminListingReviewApi();
      final provider = AdminListingReviewProvider(api: api);

      final ok = await provider.moderate(
        9,
        action: 'hide',
        reasonCode: 'insulting_content',
        adminNote: 'Violation confirmée après examen.',
      );

      expect(ok, isTrue);
      expect(api.moderatedAction, 'hide');
      expect(provider.selectedReview?.id, 9);
    });

    test(
      'preserves API errors instead of fabricating successful data',
      () async {
        final api = FakeAdminListingReviewApi()..fail = true;
        final provider = AdminListingReviewProvider(api: api);

        await provider.loadReviews();

        expect(provider.reviews, isEmpty);
        expect(provider.reviewsError, contains('Erreur de test'));
        expect(provider.reviewsLoading, isFalse);
      },
    );

    test('keeps review and report list errors isolated', () async {
      final api = FakeAdminListingReviewApi()..fail = true;
      final provider = AdminListingReviewProvider(api: api);

      await provider.loadReviews();
      expect(provider.reviewsError, contains('Erreur de test'));
      expect(provider.reportsError, isNull);

      api
        ..fail = false
        ..failReports = true;
      await provider.loadReports();
      expect(provider.reportsError, contains('Erreur signalements'));
      expect(provider.reviewsError, contains('Erreur de test'));
    });
  });

  testWidgets('review and report tabs fit a narrow admin viewport', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final authProvider = _AdminAuthProvider();
    final reviewProvider = AdminListingReviewProvider(
      api: FakeAdminListingReviewApi(),
    );
    addTearDown(authProvider.dispose);
    addTearDown(reviewProvider.dispose);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<AuthProvider>.value(value: authProvider),
          ChangeNotifierProvider<AdminListingReviewProvider>.value(
            value: reviewProvider,
          ),
        ],
        child: MaterialApp(
          home: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: 360,
              child: const AdminListingReviewsScreen(),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(reviewProvider.reviews, isNotEmpty);
    expect(find.text('Filtrer les avis'), findsOneWidget);
    await tester.drag(
      find.byKey(const ValueKey('admin-property-reviews-list')),
      const Offset(0, -700),
    );
    await tester.pumpAndSettle();
    expect(find.text('Maison Himbi'), findsOneWidget);
    expect(find.text('2/5'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Signalements').first);
    await tester.pumpAndSettle();

    expect(find.text('Filtrer les signalements'), findsOneWidget);
    await tester.drag(
      find.byKey(const ValueKey('admin-property-review-reports-list')),
      const Offset(0, -700),
    );
    await tester.pumpAndSettle();
    expect(find.text('Propos insultants'), findsOneWidget);
    expect(find.text('Consulter l’avis'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('review detail remains readable at phone width', (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final authProvider = _AdminAuthProvider();
    final reviewProvider = AdminListingReviewProvider(
      api: FakeAdminListingReviewApi(),
    );
    addTearDown(authProvider.dispose);
    addTearDown(reviewProvider.dispose);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<AuthProvider>.value(value: authProvider),
          ChangeNotifierProvider<AdminListingReviewProvider>.value(
            value: reviewProvider,
          ),
        ],
        child: const MaterialApp(
          home: AdminListingReviewDetailScreen(reviewId: 9),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(reviewProvider.selectedReview?.id, 9);
    expect(find.text('Avis #9'), findsOneWidget);
    await tester.drag(
      find.byKey(const ValueKey('admin-review-detail-scroll')),
      const Offset(0, -1200),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Logement évalué'), findsOneWidget);
    expect(find.text('Signalements associés'), findsOneWidget);
    await tester.drag(
      find.byKey(const ValueKey('admin-review-detail-scroll')),
      const Offset(0, -1200),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Décision administrative'), findsOneWidget);
  });
}
