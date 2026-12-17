import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:logefacile/features/reviews/data/listing_reviews_api.dart';
import 'package:logefacile/features/reviews/presentation/providers/owner_reviews_provider.dart';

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
  bool? lastHasResponse;
  bool lastWithPhotos = false;

  @override
  Future<Map<String, dynamic>> ownerSummary() async => {
    'success': true,
    'data': {
      'total_reviews': 0,
      'average_rating': 0,
      'published_reviews': 0,
      'unanswered_reviews': 0,
    },
  };

  @override
  Future<Map<String, dynamic>> ownerListings() async => {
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
    lastHasResponse = hasResponse;
    lastWithPhotos = withPhotos;
    if (page == 1 && listingId != null && pendingByListing.containsKey(listingId)) {
      return pendingByListing[listingId]!.future;
    }
    return _reviewsResponse([
      _review((listingId ?? 0) * 10 + 1, listingId ?? 0),
    ]);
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
