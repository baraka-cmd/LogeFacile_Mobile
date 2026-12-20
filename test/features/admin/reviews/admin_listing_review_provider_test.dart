import 'package:flutter_test/flutter_test.dart';

import 'package:logefacile/features/admin/reviews/data/models/admin_listing_review_model.dart';
import 'package:logefacile/features/admin/reviews/data/sources/admin_listing_review_api.dart';
import 'package:logefacile/features/admin/reviews/presentation/providers/admin_listing_review_provider.dart';

class FakeAdminListingReviewApi extends AdminListingReviewApi {
  Map<String, String>? reviewFilters;
  Map<String, String>? reportFilters;
  String? moderatedAction;
  String? reportDecision;
  bool fail = false;

  @override
  Future<Map<String, dynamic>> listReviews(Map<String, String> filters) async {
    if (fail) throw Exception('Erreur de test');
    reviewFilters = filters;
    return {
      'data': [
        {
          'id': 9, 'listing_id': 4, 'rating': 2,
          'content': 'Logement bruyant.', 'publication_status': 'published',
          'reports_count': 1, 'open_reports_count': 1,
          'tenant': {'id': 7, 'name': 'Locataire'},
          'owner': {'id': 2, 'name': 'Propriétaire'},
          'listing': {'title': 'Maison Himbi', 'neighborhood': 'Himbi'},
        },
      ],
      'statistics': {'total_reviews': 1, 'reported_reviews': 1},
      'pagination': {'current_page': 1, 'last_page': 1},
    };
  }

  @override
  Future<Map<String, dynamic>> listReports(Map<String, String> filters) async {
    reportFilters = filters;
    return {
      'data': [
        {
          'id': 12, 'reason': 'insulting_content', 'status': 'open',
          'review': {
            'id': 9, 'rating': 2, 'content_excerpt': 'Logement bruyant.',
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
      'id': reviewId, 'listing_id': 4, 'rating': 2,
      'content': 'Logement bruyant.', 'publication_status': 'published',
      'reports_count': 1, 'open_reports_count': 1,
      'tenant': {'id': 7, 'name': 'Locataire'},
      'owner': {'id': 2, 'name': 'Propriétaire'},
      'listing': {'title': 'Maison Himbi', 'neighborhood': 'Himbi'},
    },
  };

  @override
  Future<List<Map<String, dynamic>>> history(int reviewId) async => [
    {
      'id': 1, 'action': 'published', 'old_status': null,
      'new_status': 'published', 'actor': {'id': 7, 'name': 'Locataire'},
    },
  ];

  @override
  Future<void> moderate(int reviewId, {
    required String action, required String reasonCode, required String adminNote,
  }) async {
    moderatedAction = action;
  }

  @override
  Future<void> resolveReport(int reportId, {
    required String decision, required String reasonCode, required String adminNote,
  }) async {
    reportDecision = decision;
  }
}

void main() {
  group('AdminListingReviewModel', () {
    test('maps review, housing, owner, media and nullable response safely', () {
      final model = AdminListingReviewModel.fromJson({
        'id': 9, 'listing_id': 4, 'rating': 2,
        'content': 'Critique légitime.', 'publication_status': 'published',
        'reports_count': 2, 'open_reports_count': 1,
        'tenant': {'id': 7, 'name': 'Locataire'},
        'owner': {'id': 2, 'name': 'Propriétaire'},
        'listing': {
          'title': 'Maison Himbi', 'neighborhood': 'Himbi',
          'property_type': 'house', 'monthly_rent': 250,
          'currency': 'USD', 'bedrooms': 3,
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
        'id': 12, 'reason': 'spam', 'status': 'under_review',
        'review': {
          'id': 9, 'rating': 1, 'publication_status': 'published',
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
      );

      expect(api.reviewFilters?['search'], 'Himbi');
      expect(api.reviewFilters?['publication_status'], 'published');
      expect(api.reviewFilters?['rating_bucket'], 'negative');
      expect(api.reviewFilters?['reported'], '1');
      expect(provider.reviews.single.listingTitle, 'Maison Himbi');
      expect(provider.statistics['reported_reviews'], 1);
      expect(provider.lastPage, 1);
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

    test('preserves API errors instead of fabricating successful data', () async {
      final api = FakeAdminListingReviewApi()..fail = true;
      final provider = AdminListingReviewProvider(api: api);

      await provider.loadReviews();

      expect(provider.reviews, isEmpty);
      expect(provider.error, contains('Erreur de test'));
      expect(provider.loading, isFalse);
    });
  });
}
