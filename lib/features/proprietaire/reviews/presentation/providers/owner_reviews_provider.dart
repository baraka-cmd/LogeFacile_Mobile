import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../../shared/reviews/data/listing_reviews_api.dart';
import '../../../../shared/reviews/domain/entities/listing_review.dart';

class OwnerReviewsProvider extends ChangeNotifier {
  OwnerReviewsProvider({ListingReviewsApi? api})
    : _api = api ?? ListingReviewsApi();

  final ListingReviewsApi _api;
  OwnerReviewSummary? _summary;
  List<OwnerListingReviewSummary> _listings = [];
  List<ListingReviewEntry> _reviews = [];
  int? _selectedListingId;
  int? _ratingFilter;
  int? _minRatingFilter;
  int? _maxRatingFilter;
  bool? _hasResponseFilter;
  bool _withPhotosFilter = false;
  int _currentPage = 1;
  int _lastPage = 1;
  bool _loading = false;
  bool _loadingMore = false;
  bool _loadingMoreListings = false;
  int _listingsPage = 1;
  int _listingsLastPage = 1;
  bool _responding = false;
  String? _error;
  String? _responseError;
  ListingReviewEntry? _selectedReview;
  bool _detailLoading = false;
  bool _reporting = false;
  String? _detailError;
  String? _searchQuery;
  int? _ownerId;
  Timer? _searchDebounce;
  int _requestGeneration = 0;
  int _listingsGeneration = 0;
  int _detailGeneration = 0;

  OwnerReviewSummary? get summary => _summary;
  List<OwnerListingReviewSummary> get listings => List.unmodifiable(_listings);
  List<ListingReviewEntry> get reviews => List.unmodifiable(_reviews);
  int? get selectedListingId => _selectedListingId;
  int? get ratingFilter => _ratingFilter;
  int? get minRatingFilter => _minRatingFilter;
  int? get maxRatingFilter => _maxRatingFilter;
  bool? get hasResponseFilter => _hasResponseFilter;
  bool get withPhotosFilter => _withPhotosFilter;
  bool get loading => _loading;
  bool get loadingMore => _loadingMore;
  bool get loadingMoreListings => _loadingMoreListings;
  bool get hasMoreListings => _listingsPage < _listingsLastPage;
  bool get responding => _responding;
  bool get hasMore => _currentPage < _lastPage;
  String? get error => _error;
  String? get responseError => _responseError;
  ListingReviewEntry? get selectedReview => _selectedReview;
  bool get detailLoading => _detailLoading;
  bool get reporting => _reporting;
  String? get detailError => _detailError;
  String? get searchQuery => _searchQuery;

  Future<void> load({int? listingId}) async {
    _searchDebounce?.cancel();
    _searchDebounce = null;
    final generation = ++_requestGeneration;
    _listingsGeneration++;
    _selectedListingId = listingId;
    _loading = true;
    _loadingMore = false;
    _loadingMoreListings = false;
    _error = null;
    _summary = null;
    _listings = [];
    _selectedReview = null;
    _reviews = [];
    _currentPage = 1;
    _lastPage = 1;
    notifyListeners();
    try {
      final responses = await Future.wait([
        _api.ownerSummary(),
        _api.ownerListings(page: 1),
        _api.ownerReviews(
          listingId: listingId,
          rating: _ratingFilter,
          minRating: _minRatingFilter,
          maxRating: _maxRatingFilter,
          hasResponse: _hasResponseFilter,
          withPhotos: _withPhotosFilter,
          search: _searchQuery,
        ),
      ]);
      if (generation != _requestGeneration || listingId != _selectedListingId) return;

      _summary = OwnerReviewSummary.fromJson(
        Map<String, dynamic>.from(responses[0]['data'] as Map),
      );
      _listingsPage = 1;
      final listingsPagination = Map<String, dynamic>.from(responses[1]['pagination'] as Map? ?? const {});
      _listingsLastPage = (listingsPagination['last_page'] as num?)?.toInt() ?? 1;
      _listings = (responses[1]['data'] as List? ?? const [])
          .whereType<Map>()
          .map(
            (item) => OwnerListingReviewSummary.fromJson(
              Map<String, dynamic>.from(item),
            ),
          )
          .toList(growable: false);
      _applyReviewsResponse(responses[2]);
    } catch (error) {
      if (generation == _requestGeneration && listingId == _selectedListingId) {
        _error = error.toString().replaceFirst('HttpException: ', '');
      }
    } finally {
      if (generation == _requestGeneration && listingId == _selectedListingId) {
        _loading = false;
        notifyListeners();
      }
    }
  }

  void onAuthenticationChanged({
    required bool authenticated,
    required bool isOwner,
    int? userId,
  }) {
    final nextOwnerId = authenticated && isOwner ? userId : null;
    if (_ownerId == nextOwnerId) return;
    clearForSessionChange(notify: false);
    _ownerId = nextOwnerId;
  }

  void clearForSessionChange({bool notify = true}) {
    _searchDebounce?.cancel();
    _searchDebounce = null;
    _ownerId = null;
    _requestGeneration++;
    _listingsGeneration++;
    _detailGeneration++;
    _summary = null;
    _listings = [];
    _reviews = [];
    _selectedReview = null;
    _selectedListingId = null;
    _ratingFilter = null;
    _minRatingFilter = null;
    _maxRatingFilter = null;
    _hasResponseFilter = null;
    _withPhotosFilter = false;
    _searchQuery = null;
    _currentPage = 1;
    _lastPage = 1;
    _listingsPage = 1;
    _listingsLastPage = 1;
    _loading = false;
    _loadingMore = false;
    _loadingMoreListings = false;
    _detailLoading = false;
    _responding = false;
    _reporting = false;
    _error = null;
    _detailError = null;
    _responseError = null;
    if (notify) notifyListeners();
  }

  Future<void> loadMoreListings() async {
    if (!hasMoreListings || _loadingMoreListings) return;
    final generation = _listingsGeneration;
    final nextPage = _listingsPage + 1;
    _loadingMoreListings = true;
    notifyListeners();
    try {
      final response = await _api.ownerListings(page: nextPage);
      if (generation != _listingsGeneration) return;
      final items = (response['data'] as List? ?? const [])
          .whereType<Map>()
          .map((item) => OwnerListingReviewSummary.fromJson(
                Map<String, dynamic>.from(item),
              ));
      _listings = [..._listings, ...items];
      final pagination = Map<String, dynamic>.from(
        response['pagination'] as Map? ?? const {},
      );
      _listingsPage = (pagination['current_page'] as num?)?.toInt() ?? nextPage;
      _listingsLastPage = (pagination['last_page'] as num?)?.toInt() ?? _listingsLastPage;
    } catch (error) {
      _error = error.toString().replaceFirst('HttpException: ', '');
    } finally {
      if (generation == _listingsGeneration) {
        _loadingMoreListings = false;
        notifyListeners();
      }
    }
  }

  Future<void> loadMore() async {
    if (!hasMore || _loadingMore) return;
    final generation = _requestGeneration;
    final listingId = _selectedListingId;
    final nextPage = _currentPage + 1;
    _loadingMore = true;
    _error = null;
    notifyListeners();
    try {
      final response = await _api.ownerReviews(
        listingId: listingId,
        page: nextPage,
        rating: _ratingFilter,
        minRating: _minRatingFilter,
        maxRating: _maxRatingFilter,
        hasResponse: _hasResponseFilter,
        withPhotos: _withPhotosFilter,
        search: _searchQuery,
      );
      if (generation != _requestGeneration || listingId != _selectedListingId) return;
      _appendReviewsResponse(response);
    } catch (error) {
      if (generation == _requestGeneration && listingId == _selectedListingId) {
        _error = error.toString().replaceFirst('HttpException: ', '');
      }
    } finally {
      if (generation == _requestGeneration && listingId == _selectedListingId) {
        _loadingMore = false;
        notifyListeners();
      }
    }
  }

  void setSearch(String value) {
    _searchQuery = value;
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 350), () {
      _loadReviewsOnly();
    });
  }

  Future<void> setFilters({
    int? rating,
    bool resetRating = false,
    int? minRating,
    int? maxRating,
    bool resetRatingRange = false,
    bool? hasResponse,
    bool resetHasResponse = false,
    bool? withPhotos,
    String? search,
  }) async {
    _searchDebounce?.cancel();
    _searchDebounce = null;
    if (rating != null) {
      _ratingFilter = rating;
      _minRatingFilter = null;
      _maxRatingFilter = null;
    } else if (resetRating) {
      _ratingFilter = null;
      _minRatingFilter = null;
      _maxRatingFilter = null;
    }
    if (minRating != null || maxRating != null || resetRatingRange) {
      _minRatingFilter = minRating;
      _maxRatingFilter = maxRating;
      _ratingFilter = null;
    }
    if (hasResponse != null || resetHasResponse) {
      _hasResponseFilter = hasResponse;
    }
    if (withPhotos != null) _withPhotosFilter = withPhotos;
    if (search != null) _searchQuery = search;
    await _loadReviewsOnly();
  }

  Future<void> _loadReviewsOnly() async {
    final generation = ++_requestGeneration;
    final listingId = _selectedListingId;
    _loading = true;
    _loadingMore = false;
    _error = null;
    _reviews = [];
    _currentPage = 1;
    _lastPage = 1;
    notifyListeners();
    try {
      final response = await _api.ownerReviews(
        listingId: listingId,
        rating: _ratingFilter,
        minRating: _minRatingFilter,
        maxRating: _maxRatingFilter,
        hasResponse: _hasResponseFilter,
        withPhotos: _withPhotosFilter,
        search: _searchQuery,
      );
      if (generation != _requestGeneration || listingId != _selectedListingId) return;
      _applyReviewsResponse(response);
    } catch (error) {
      if (generation == _requestGeneration && listingId == _selectedListingId) {
        _error = error.toString().replaceFirst('HttpException: ', '');
      }
    } finally {
      if (generation == _requestGeneration && listingId == _selectedListingId) {
        _loading = false;
        notifyListeners();
      }
    }
  }

  Future<void> loadDetail(int reviewId) async {
    final generation = ++_detailGeneration;
    _detailLoading = true;
    _detailError = null;
    _selectedReview = null;
    notifyListeners();
    try {
      final response = await _api.ownerReviewDetail(reviewId);
      final data = response['data'];
      if (generation != _detailGeneration) return;
      if (data is! Map) throw const FormatException('Détail d’avis invalide.');
      _selectedReview = ListingReviewEntry.fromJson(
        Map<String, dynamic>.from(data),
      );
    } catch (error) {
      if (generation == _detailGeneration) {
        _detailError = error.toString().replaceFirst('HttpException: ', '');
      }
    } finally {
      if (generation == _detailGeneration) {
        _detailLoading = false;
        notifyListeners();
      }
    }
  }

  Future<bool> reportReview(
    int reviewId, {
    required String reason,
    String? details,
  }) async {
    _reporting = true;
    notifyListeners();
    try {
      await _api.reportOwnerReview(reviewId, reason: reason, details: details);
      return true;
    } catch (error) {
      _detailError = error.toString().replaceFirst('HttpException: ', '');
      return false;
    } finally {
      _reporting = false;
      notifyListeners();
    }
  }

  Future<bool> respond(int reviewId, String content) async {
    _responding = true;
    _responseError = null;
    notifyListeners();
    try {
      await _api.respond(reviewId, content);
      await _loadReviewsOnly();
      return true;
    } catch (error) {
      _responseError = error.toString().replaceFirst('HttpException: ', '');
      return false;
    } finally {
      _responding = false;
      notifyListeners();
    }
  }

  void _applyReviewsResponse(Map<String, dynamic> response) {
    _reviews = [];
    _appendReviewsResponse(response);
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    super.dispose();
  }

  void _appendReviewsResponse(Map<String, dynamic> response) {
    final data = response['data'] as List? ?? const [];
    final existingIds = _reviews.map((review) => review.id).toSet();
    final nextReviews = data
        .whereType<Map>()
        .map(
          (item) => ListingReviewEntry.fromJson(Map<String, dynamic>.from(item)),
        )
        .where((review) => existingIds.add(review.id));
    _reviews = [..._reviews, ...nextReviews];
    final pagination = Map<String, dynamic>.from(
      response['pagination'] as Map? ?? const {},
    );
    _currentPage = (pagination['current_page'] as num?)?.toInt() ?? 1;
    _lastPage = (pagination['last_page'] as num?)?.toInt() ?? 1;
  }
}
