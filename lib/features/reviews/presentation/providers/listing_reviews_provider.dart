import 'package:flutter/foundation.dart';

import '../../data/listing_reviews_api.dart';
import '../../domain/entities/listing_review.dart';

class ListingReviewsProvider extends ChangeNotifier {
  ListingReviewsProvider({ListingReviewsApi? api})
    : _api = api ?? ListingReviewsApi();

  final ListingReviewsApi _api;
  List<ListingReviewEntry> _reviews = [];
  ListingReviewSummary _summary = const ListingReviewSummary();
  ReviewEligibility? _eligibility;
  int? _listingId;
  int _currentPage = 1;
  int _lastPage = 1;
  bool _loading = false;
  bool _loadingMore = false;
  bool _submitting = false;
  String? _error;
  String? _eligibilityError;
  String? _submitError;
  int? _ratingFilter;
  bool _withPhotosFilter = false;

  List<ListingReviewEntry> get reviews => List.unmodifiable(_reviews);
  ListingReviewSummary get summary => _summary;
  ReviewEligibility? get eligibility => _eligibility;
  bool get loading => _loading;
  bool get loadingMore => _loadingMore;
  bool get submitting => _submitting;
  bool get hasMore => _currentPage < _lastPage;
  String? get error => _error;
  String? get eligibilityError => _eligibilityError;
  String? get submitError => _submitError;
  int? get ratingFilter => _ratingFilter;
  bool get withPhotosFilter => _withPhotosFilter;

  Future<void> loadListing(int listingId, {bool authenticated = false}) async {
    if (_listingId != listingId) {
      _listingId = listingId;
      _reviews = [];
      _summary = const ListingReviewSummary();
      _eligibility = null;
      _currentPage = 1;
      _lastPage = 1;
      _error = null;
    }

    _loading = true;
    _error = null;
    notifyListeners();
    try {
      final results = await Future.wait([
        _api.getListingReviews(
          listingId,
          rating: _ratingFilter,
          withPhotos: _withPhotosFilter,
        ),
        if (authenticated) _api.eligibility(listingId),
      ]);
      final response = results.first;
      final data = response['data'] as List? ?? const [];
      _reviews = data
          .whereType<Map>()
          .map(
            (item) =>
                ListingReviewEntry.fromJson(Map<String, dynamic>.from(item)),
          )
          .toList(growable: false);
      _summary = ListingReviewSummary.fromJson(
        Map<String, dynamic>.from(response['stats'] as Map? ?? const {}),
      );
      final pagination = Map<String, dynamic>.from(
        response['pagination'] as Map? ?? const {},
      );
      _currentPage = (pagination['current_page'] as num?)?.toInt() ?? 1;
      _lastPage = (pagination['last_page'] as num?)?.toInt() ?? 1;
      if (authenticated && results.length > 1) {
        _eligibility = ReviewEligibility.fromJson(
          Map<String, dynamic>.from(results[1]['data'] as Map),
        );
        _eligibilityError = null;
      }
    } catch (error) {
      _error = error.toString().replaceFirst('HttpException: ', '');
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<void> loadMore() async {
    final listingId = _listingId;
    if (listingId == null || !hasMore || _loadingMore) return;
    _loadingMore = true;
    notifyListeners();
    try {
      final nextPage = _currentPage + 1;
      final response = await _api.getListingReviews(
        listingId,
        page: nextPage,
        rating: _ratingFilter,
        withPhotos: _withPhotosFilter,
      );
      final data = response['data'] as List? ?? const [];
      _reviews = [
        ..._reviews,
        ...data.whereType<Map>().map(
          (item) =>
              ListingReviewEntry.fromJson(Map<String, dynamic>.from(item)),
        ),
      ];
      final pagination = Map<String, dynamic>.from(
        response['pagination'] as Map? ?? const {},
      );
      _currentPage = (pagination['current_page'] as num?)?.toInt() ?? nextPage;
      _lastPage = (pagination['last_page'] as num?)?.toInt() ?? nextPage;
    } catch (error) {
      _error = error.toString().replaceFirst('HttpException: ', '');
    } finally {
      _loadingMore = false;
      notifyListeners();
    }
  }

  Future<void> setFilters({int? rating, bool? withPhotos}) async {
    _ratingFilter = rating;
    _withPhotosFilter = withPhotos ?? _withPhotosFilter;
    final listingId = _listingId;
    if (listingId != null) {
      await loadListing(listingId, authenticated: _eligibility != null);
    }
  }

  Future<bool> submit({
    required int rating,
    required String content,
    String? title,
    Map<String, int> optionalRatings = const {},
    List<String> imagePaths = const [],
  }) async {
    final listingId = _listingId;
    if (listingId == null) return false;
    _submitting = true;
    _submitError = null;
    notifyListeners();
    try {
      await _api.submitReview(
        listingId,
        rating: rating,
        content: content,
        title: title,
        optionalRatings: optionalRatings,
        imagePaths: imagePaths,
      );
      await loadListing(listingId, authenticated: true);
      return true;
    } catch (error) {
      _submitError = error.toString().replaceFirst('HttpException: ', '');
      return false;
    } finally {
      _submitting = false;
      notifyListeners();
    }
  }
}
