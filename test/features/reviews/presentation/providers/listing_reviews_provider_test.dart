import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:logefacile/features/reviews/data/listing_reviews_api.dart';
import 'package:logefacile/features/reviews/presentation/providers/listing_reviews_provider.dart';

void main() {
  group('ListingReviewsProvider', () {
    test('a late response from another listing cannot replace current reviews', () async {
      final api = _FakeListingReviewsApi();
      final provider = ListingReviewsProvider(api: api);
      final oldResponse = Completer<Map<String, dynamic>>();
      api.pendingByListing[10] = oldResponse;

      final oldLoad = provider.loadListing(10);
      await provider.loadListing(20);

      oldResponse.complete(_response(
        listingId: 10,
        reviews: [_review(101, 10)],
      ));
      await oldLoad;

      expect(provider.reviews.map((review) => review.id), [201]);
      expect(provider.reviews.single.listingId, 20);
    });

    test('loadMore failure keeps already loaded reviews and can be retried', () async {
      final api = _FakeListingReviewsApi()
        ..firstPageResponse = _response(
          listingId: 30,
          reviews: [_review(301, 30)],
          currentPage: 1,
          lastPage: 2,
        )
        ..failNextPage = true;
      final provider = ListingReviewsProvider(api: api);

      await provider.loadListing(30);
      await provider.loadMore();

      expect(provider.reviews.map((review) => review.id), [301]);
      expect(provider.hasMore, isTrue);
      expect(provider.error, isNotNull);
      expect(provider.loadingMore, isFalse);
    });

    test('changing photo filter preserves selected rating and sort', () async {
      final api = _FakeListingReviewsApi();
      final provider = ListingReviewsProvider(api: api);

      await provider.loadListing(40);
      await provider.setFilters(rating: 4, sortBy: 'rating_desc');
      await provider.setFilters(withPhotos: true);

      expect(api.lastRating, 4);
      expect(api.lastSortBy, 'rating_desc');
      expect(api.lastWithPhotos, isTrue);
    });

    test('eligibility failure does not hide successfully loaded public reviews', () async {
      final api = _FakeListingReviewsApi()..failEligibility = true;
      final provider = ListingReviewsProvider(api: api);

      await provider.loadListing(50, authenticated: true);

      expect(provider.reviews.map((review) => review.id), [501]);
      expect(provider.error, isNull);
      expect(provider.eligibility, isNull);
      expect(provider.eligibilityError, isNotNull);
      expect(provider.loading, isFalse);
    });
  });
}

class _FakeListingReviewsApi extends ListingReviewsApi {
  final Map<int, Completer<Map<String, dynamic>>> pendingByListing = {};
  Map<String, dynamic>? firstPageResponse;
  bool failNextPage = false;
  bool failEligibility = false;
  int? lastRating;
  bool lastWithPhotos = false;
  String lastSortBy = 'recent';

  @override
  Future<Map<String, dynamic>> getListingReviews(
    int listingId, {
    int page = 1,
    int? rating,
    bool withPhotos = false,
    String sortBy = 'recent',
  }) async {
    lastRating = rating;
    lastWithPhotos = withPhotos;
    lastSortBy = sortBy;

    if (page == 1 && pendingByListing.containsKey(listingId)) {
      return pendingByListing[listingId]!.future;
    }
    if (page > 1 && failNextPage) {
      failNextPage = false;
      throw Exception('Erreur de pagination');
    }
    if (page == 1 && firstPageResponse != null) {
      return firstPageResponse!;
    }
    return _response(
      listingId: listingId,
      reviews: [_review(listingId * 10 + 1, listingId)],
    );
  }

  @override
  Future<Map<String, dynamic>> eligibility(int listingId) async {
    if (failEligibility) throw Exception('Éligibilité indisponible');
    return {
      'success': true,
      'data': {
        'can_review': false,
        'review_status': 'not_eligible',
      },
    };
  }
}

Map<String, dynamic> _response({
  required int listingId,
  required List<Map<String, dynamic>> reviews,
  int currentPage = 1,
  int lastPage = 1,
}) => {
  'success': true,
  'data': reviews,
  'stats': {
    'average_rating': 4.5,
    'total_reviews': reviews.length,
    'reviews_with_photos': 0,
    'rating_distribution': {'5': reviews.length, '4': 0, '3': 0, '2': 0, '1': 0},
  },
  'pagination': {
    'current_page': currentPage,
    'last_page': lastPage,
    'total': reviews.length,
    'has_more': currentPage < lastPage,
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
  'images': [],
  'created_at': '2026-12-17T10:00:00Z',
};
