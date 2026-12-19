import 'package:flutter_test/flutter_test.dart';

import 'package:logefacile/features/admin/reviews/data/sources/admin_listing_review_api.dart';
import 'package:logefacile/features/admin/reviews/presentation/providers/admin_listing_review_provider.dart';

class _FakeAdminListingReviewApi extends AdminListingReviewApi {
  int reviewListCalls = 0;
  int reportListCalls = 0;
  int detailCalls = 0;
  int historyCalls = 0;
  int moderateCalls = 0;
  int resolveCalls = 0;
  Map<String, String> lastReviewFilters = {};
  Map<String, String> lastReportFilters = {};

  @override
  Future<Map<String, dynamic>> listReviews(Map<String, String> filters) async {
    reviewListCalls++;
    lastReviewFilters = Map<String, String>.from(filters);
    return {
      'data': [
        {
          'id': 41,
          'listing_id': 8,
          'rating': 2,
          'content': 'Critique négative légitime.',
          'publication_status': 'published',
          'reports_count': 1,
          'open_reports_count': 1,
        },
      ],
      'statistics': {'total_reviews': 1, 'reported_reviews': 1},
      'pagination': {'current_page': 1, 'last_page': 1},
    };
  }

  @override
  Future<Map<String, dynamic>> listReports(Map<String, String> filters) async {
    reportListCalls++;
    lastReportFilters = Map<String, String>.from(filters);
    return {
      'data': [
        {
          'id': 12,
          'reason': 'insulting_content',
          'status': 'open',
          'review': {
            'id': 41,
            'rating': 2,
            'content_excerpt': 'Critique négative légitime.',
            'publication_status': 'published',
            'listing': {'title': 'Maison Himbi'},
          },
        },
      ],
      'pagination': {'current_page': 1, 'last_page': 1},
    };
  }

  @override
  Future<Map<String, dynamic>> detail(int reviewId) async {
    detailCalls++;
    return {
      'data': {
        'id': reviewId,
        'listing_id': 8,
        'rating': 2,
        'content': 'Critique négative légitime.',
        'publication_status': 'published',
        'reports_count': 1,
        'open_reports_count': 1,
      },
    };
  }

  @override
  Future<List<Map<String, dynamic>>> history(int reviewId) async {
    historyCalls++;
    return [];
  }

  @override
  Future<void> moderate(
    int reviewId, {
    required String action,
    required String reasonCode,
    required String adminNote,
  }) async {
    moderateCalls++;
  }

  @override
  Future<void> resolveReport(
    int reportId, {
    required String decision,
    required String reasonCode,
    required String adminNote,
  }) async {
    resolveCalls++;
  }
}

void main() {
  group('AdminListingReviewProvider refresh behavior', () {
    test('moderation refreshes detail, filtered review list, report queue and counters', () async {
      final api = _FakeAdminListingReviewApi();
      final provider = AdminListingReviewProvider(api: api);

      await provider.loadReviews(search: 'Himbi', publicationStatus: 'published');
      await provider.loadReports(status: 'open');

      final result = await provider.moderate(
        41,
        action: 'hide',
        reasonCode: 'insulting_content',
        adminNote: 'Violation confirmée après examen.',
      );

      expect(result, isTrue);
      expect(api.moderateCalls, 1);
      expect(api.detailCalls, 1);
      expect(api.historyCalls, 1);
      expect(api.reviewListCalls, 2);
      expect(api.reportListCalls, 2);
      expect(api.lastReviewFilters['search'], 'Himbi');
      expect(api.lastReviewFilters['publication_status'], 'published');
      expect(api.lastReportFilters['status'], 'open');
      expect(provider.statistics['total_reviews'], 1);
    });

    test('report resolution refreshes both queues and the selected review detail', () async {
      final api = _FakeAdminListingReviewApi();
      final provider = AdminListingReviewProvider(api: api);

      await provider.loadReviews(search: 'Himbi');
      await provider.loadReports(status: 'open');
      await provider.loadDetail(41);

      final result = await provider.resolveReport(
        12,
        decision: 'hide',
        reasonCode: 'insulting_content',
        adminNote: 'Violation confirmée après examen.',
      );

      expect(result, isTrue);
      expect(api.resolveCalls, 1);
      expect(api.reportListCalls, 2);
      expect(api.reviewListCalls, 2);
      expect(api.detailCalls, 2);
      expect(api.historyCalls, 2);
      expect(api.lastReviewFilters['search'], 'Himbi');
      expect(api.lastReportFilters['status'], 'open');
    });
  });
}
