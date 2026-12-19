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
  bool _reporting = false;
  String? _error;
  String? _eligibilityError;
  String? _submitError;
  String? _reportError;
  int? _ratingFilter;
  bool _withPhotosFilter = false;
  String _sortBy = 'recent';
  int _requestGeneration = 0;
  bool _authenticated = false;
  int? _activeUserId;

  List<ListingReviewEntry> get reviews => List.unmodifiable(_reviews);
  ListingReviewSummary get summary => _summary;
  ReviewEligibility? get eligibility => _eligibility;
  bool get loading => _loading;
  bool get loadingMore => _loadingMore;
  bool get submitting => _submitting;
  bool get reporting => _reporting;
  bool get hasMore => _currentPage < _lastPage;
  String? get error => _error;
  String? get eligibilityError => _eligibilityError;
  String? get submitError => _submitError;
  String? get reportError => _reportError;
  int? get ratingFilter => _ratingFilter;
  bool get withPhotosFilter => _withPhotosFilter;
  String get sortBy => _sortBy;


  void onAuthenticationChanged({required bool authenticated, int? userId}) {
    final nextUserId = authenticated ? userId : null;
    if (_authenticated == authenticated && _activeUserId == nextUserId) return;
    _authenticated = authenticated;
    _activeUserId = nextUserId;
    clearSessionState(notify: false);
  }

  void clearSessionState({bool notify = true}) {
    _requestGeneration++;
    _reviews = [];
    _summary = const ListingReviewSummary();
    _eligibility = null;
    _listingId = null;
    _currentPage = 1;
    _lastPage = 1;
    _loading = false;
    _loadingMore = false;
    _submitting = false;
    _reporting = false;
    _error = null;
    _eligibilityError = null;
    _submitError = null;
    _reportError = null;
    _ratingFilter = null;
    _withPhotosFilter = false;
    _sortBy = 'recent';
    if (notify) notifyListeners();
  }

  Future<void> loadListing(int listingId, {bool authenticated = false}) async {
    final generation = ++_requestGeneration;
    _authenticated = authenticated;
    _loadingMore = false;
    if (_listingId != listingId) {
      _listingId = listingId;
      _reviews = [];
      _summary = const ListingReviewSummary();
      _currentPage = 1;
      _lastPage = 1;
      _error = null;
    }

    _eligibility = null;
    _eligibilityError = null;
    _loading = true;
    _error = null;
    notifyListeners();

    try {
      final response = await _api.getListingReviews(
        listingId,
        rating: _ratingFilter,
        withPhotos: _withPhotosFilter,
        sortBy: _sortBy,
      );
      if (generation != _requestGeneration || _listingId != listingId) return;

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

      if (authenticated) {
        try {
          final eligibilityResponse = await _api.eligibility(listingId);
          if (generation != _requestGeneration || _listingId != listingId) return;
          _eligibility = ReviewEligibility.fromJson(
            Map<String, dynamic>.from(
              eligibilityResponse['data'] as Map? ?? const {},
            ),
          );
        } catch (error) {
          if (generation != _requestGeneration || _listingId != listingId) return;
          _eligibilityError = error.toString().replaceFirst('HttpException: ', '');
        }
      }
    } catch (error) {
      if (generation == _requestGeneration && _listingId == listingId) {
        _error = error.toString().replaceFirst('HttpException: ', '');
      }
    } finally {
      if (generation == _requestGeneration && _listingId == listingId) {
        _loading = false;
        notifyListeners();
      }
    }
  }

  Future<void> loadMore() async {
    final listingId = _listingId;
    if (listingId == null || !hasMore || _loadingMore) return;
    final generation = _requestGeneration;
    final nextPage = _currentPage + 1;
    _loadingMore = true;
    notifyListeners();
    try {
      final response = await _api.getListingReviews(
        listingId,
        page: nextPage,
        rating: _ratingFilter,
        withPhotos: _withPhotosFilter,
        sortBy: _sortBy,
      );
      if (generation != _requestGeneration || listingId != _listingId) return;
      final data = response['data'] as List? ?? const [];
      final existingIds = _reviews.map((review) => review.id).toSet();
      final nextReviews = data
          .whereType<Map>()
          .map(
            (item) =>
                ListingReviewEntry.fromJson(Map<String, dynamic>.from(item)),
          )
          .where((review) => existingIds.add(review.id));
      _reviews = [..._reviews, ...nextReviews];
      final pagination = Map<String, dynamic>.from(
        response['pagination'] as Map? ?? const {},
      );
      _currentPage = (pagination['current_page'] as num?)?.toInt() ?? nextPage;
      _lastPage = (pagination['last_page'] as num?)?.toInt() ?? nextPage;
      _error = null;
    } catch (error) {
      if (generation == _requestGeneration && listingId == _listingId) {
        _error = error.toString().replaceFirst('HttpException: ', '');
      }
    } finally {
      if (generation == _requestGeneration && listingId == _listingId) {
        _loadingMore = false;
        notifyListeners();
      }
    }
  }

  Future<void> setFilters({
    int? rating,
    bool? withPhotos,
    String? sortBy,
    bool resetRating = false,
  }) async {
    if (rating != null || resetRating) _ratingFilter = rating;
    _withPhotosFilter = withPhotos ?? _withPhotosFilter;
    _sortBy = sortBy ?? _sortBy;
    final listingId = _listingId;
    if (listingId != null) {
      await loadListing(listingId, authenticated: _authenticated);
    }
  }

  Future<bool> reportReview(
    int reviewId, {
    required String reason,
    String? details,
  }) async {
    final listingId = _listingId;
    if (listingId == null || _reporting) return false;
    _reporting = true;
    _reportError = null;
    notifyListeners();
    try {
      await _api.reportReview(reviewId, reason: reason, details: details);
      await loadListing(listingId, authenticated: _authenticated);
      return true;
    } catch (error) {
      _reportError = error.toString().replaceFirst('HttpException: ', '');
      return false;
    } finally {
      _reporting = false;
      notifyListeners();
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
