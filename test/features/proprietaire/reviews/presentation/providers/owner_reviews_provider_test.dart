import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:logefacile/features/shared/reviews/data/listing_reviews_api.dart';
import 'package:logefacile/features/proprietaire/reviews/presentation/providers/owner_reviews_provider.dart';

void main() {
  group('OwnerReviewsProvider', () {
    test('a late response for another owner listing cannot replace current reviews', () async {
      final api = _FakeOwnerReviewsApi();
      final provider = OwnerReviewsProvider(api: api);
      final oldResponse = Completer<Map<String, dynamic>>();
      api.pendingByListing[10] = oldResponse;

      final oldLoad = provider.load(listingId: 10);
      await provider.load(listingId: 20);

      oldResponse.complete(_reviewsResponse([_review(101, 10)]));
      await oldLoad;

      expect(provider.reviews.map((review) => review.id), [201]);
      expect(provider.reviews.single.listingId, 20);
    });

    test('rating range and search are sent to the review query', () async {
      final api = _FakeOwnerReviewsApi();
      final provider = OwnerReviewsProvider(api: api);

      await provider.load();
      await provider.setFilters(minRating: 1, maxRating: 2, search: 'Himbi');

      expect(api.lastMinRating, 1);
      expect(api.lastMaxRating, 2);
      expect(api.lastSearch, 'Himbi');
      expect(api.summaryCalls, 1);
    });

    test('changing authenticated owner clears private review data', () async {
      final api = _FakeOwnerReviewsApi();
      final provider = OwnerReviewsProvider(api: api);

      provider.onAuthenticationChanged(authenticated: true, isOwner: true, userId: 10);
      await provider.load(listingId: 20);
      expect(provider.reviews, isNotEmpty);

      provider.onAuthenticationChanged(authenticated: true, isOwner: true, userId: 11);

      expect(provider.reviews, isEmpty);
      expect(provider.listings, isEmpty);
      expect(provider.summary, isNull);
      expect(provider.selectedReview, isNull);
    });

    test('detail data is decoded and reporting does not mutate the review', () async {
      final api = _FakeOwnerReviewsApi();
      final provider = OwnerReviewsProvider(api: api);

      await provider.loadDetail(501);

      expect(provider.selectedReview?.conditionRating, 3);
      expect(provider.selectedReview?.visitReference, 'VIS-501');
      expect(provider.selectedReview?.visitCompletedAt, isNotNull);

      final reported = await provider.reportReview(
        501,
        reason: 'unrelated_content',
        details: 'Contenu hors sujet',
      );

      expect(reported, isTrue);
      expect(api.reportedReviewId, 501);
      expect(provider.selectedReview?.rating, 5);
    });

    test('changing photo filter preserves rating and unanswered filter', () async {
      final api = _FakeOwnerReviewsApi();
      final provider = OwnerReviewsProvider(api: api);

      await provider.load(listingId: 20);
      await provider.setFilters(rating: 4, hasResponse: false);
      await provider.setFilters(withPhotos: true);

      expect(api.lastRating, 4);
      expect(api.lastHasResponse, false);
      expect(api.lastWithPhotos, isTrue);
    });
  });
}

class _FakeOwnerReviewsApi extends ListingReviewsApi {
  final Map<int, Completer<Map<String, dynamic>>> pendingByListing = {};
  int? lastRating;
  int? lastMinRating;
  int? lastMaxRating;
  String? lastSearch;
  int summaryCalls = 0;
  int? reportedReviewId;
  bool? lastHasResponse;
  bool lastWithPhotos = false;

  @override
  Future<Map<String, dynamic>> ownerSummary() async {
    summaryCalls++;
    return {
    'success': true,
    'data': {
      'total_reviews': 0,
      'average_rating': 0,
      'published_reviews': 0,
      'unanswered_reviews': 0,
    },
  };
  }

  @override
  Future<Map<String, dynamic>> ownerListings({int page = 1}) async => {
    'success': true,
    'data': [],
  };

  @override
  Future<Map<String, dynamic>> ownerReviews({
    int? listingId,
    int page = 1,
    int? rating,
    int? minRating,
    int? maxRating,
    bool? hasResponse,
    bool withPhotos = false,
    String? search,
  }) async {
    lastRating = rating;
    lastMinRating = minRating;
    lastMaxRating = maxRating;
    lastSearch = search;
    lastHasResponse = hasResponse;
    lastWithPhotos = withPhotos;
    if (page == 1 && listingId != null && pendingByListing.containsKey(listingId)) {
      return pendingByListing[listingId]!.future;
    }
    return _reviewsResponse([
      _review((listingId ?? 0) * 10 + 1, listingId ?? 0),
    ]);
  }

  @override
  Future<Map<String, dynamic>> ownerReviewDetail(int reviewId) async => {
    'success': true,
    'data': {
      ..._review(reviewId, 20),
      'condition_rating': 3,
      'visit': {
        'reference': 'VIS-$reviewId',
        'status': 'completed',
        'completed_at': '2026-12-15T10:00:00Z',
      },
    },
  };

  @override
  Future<Map<String, dynamic>> reportOwnerReview(
    int reviewId, {
    required String reason,
    String? details,
  }) async {
    reportedReviewId = reviewId;
    return {'success': true, 'data': {'status': 'open'}};
  }
}

Map<String, dynamic> _reviewsResponse(List<Map<String, dynamic>> reviews) => {
  'success': true,
  'data': reviews,
  'pagination': {
    'current_page': 1,
    'last_page': 1,
    'total': reviews.length,
    'has_more': false,
  },
};

Map<String, dynamic> _review(int id, int listingId) => {
  'id': id,
  'listing_id': listingId,
  'rating': 5,
  'content': 'Une très bonne expérience de visite.',
  'experience_type': 'visit',
  'status': 'published',
  'tenant': {'name': 'Locataire Test'},
  'listing': {'id': listingId, 'title': 'Maison test', 'neighborhood': 'Himbi'},
  'images': [],
  'created_at': '2026-12-17T10:00:00Z',
};
