import 'package:flutter/foundation.dart';

import '../../data/listing_reviews_api.dart';
import '../../domain/entities/listing_review.dart';

class OwnerReviewsProvider extends ChangeNotifier {
  OwnerReviewsProvider({ListingReviewsApi? api})
    : _api = api ?? ListingReviewsApi();

  final ListingReviewsApi _api;
  OwnerReviewSummary? _summary;
  List<OwnerListingReviewSummary> _listings = [];
  List<ListingReviewEntry> _reviews = [];
  int? _selectedListingId;
  int? _ratingFilter;
  bool? _hasResponseFilter;
  bool _withPhotosFilter = false;
  int _currentPage = 1;
  int _lastPage = 1;
  bool _loading = false;
  bool _loadingMore = false;
  bool _responding = false;
  String? _error;
  String? _responseError;

  OwnerReviewSummary? get summary => _summary;
  List<OwnerListingReviewSummary> get listings => List.unmodifiable(_listings);
  List<ListingReviewEntry> get reviews => List.unmodifiable(_reviews);
  int? get selectedListingId => _selectedListingId;
  int? get ratingFilter => _ratingFilter;
  bool? get hasResponseFilter => _hasResponseFilter;
  bool get withPhotosFilter => _withPhotosFilter;
  bool get loading => _loading;
  bool get loadingMore => _loadingMore;
  bool get responding => _responding;
  bool get hasMore => _currentPage < _lastPage;
  String? get error => _error;
  String? get responseError => _responseError;

  Future<void> load({int? listingId}) async {
    _selectedListingId = listingId;
    _loading = true;
    _error = null;
    _reviews = [];
    _currentPage = 1;
    notifyListeners();
    try {
      final summaryResponse = await _api.ownerSummary();
      final listingsResponse = await _api.ownerListings();
      final reviewsResponse = await _api.ownerReviews(
        listingId: listingId,
        rating: _ratingFilter,
        hasResponse: _hasResponseFilter,
        withPhotos: _withPhotosFilter,
      );
      _summary = OwnerReviewSummary.fromJson(
        Map<String, dynamic>.from(summaryResponse['data'] as Map),
      );
      _listings = (listingsResponse['data'] as List? ?? const [])
          .whereType<Map>()
          .map(
            (item) => OwnerListingReviewSummary.fromJson(
              Map<String, dynamic>.from(item),
            ),
          )
          .toList(growable: false);
      _applyReviewsResponse(reviewsResponse);
    } catch (error) {
      _error = error.toString().replaceFirst('HttpException: ', '');
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<void> loadMore() async {
    if (!hasMore || _loadingMore) return;
    _loadingMore = true;
    notifyListeners();
    try {
      final response = await _api.ownerReviews(
        listingId: _selectedListingId,
        page: _currentPage + 1,
        rating: _ratingFilter,
        hasResponse: _hasResponseFilter,
        withPhotos: _withPhotosFilter,
      );
      _appendReviewsResponse(response);
    } catch (error) {
      _error = error.toString().replaceFirst('HttpException: ', '');
    } finally {
      _loadingMore = false;
      notifyListeners();
    }
  }

  Future<void> setFilters({
    int? rating,
    bool? hasResponse,
    bool? withPhotos,
  }) async {
    _ratingFilter = rating;
    _hasResponseFilter = hasResponse;
    _withPhotosFilter = withPhotos ?? _withPhotosFilter;
    await load(listingId: _selectedListingId);
  }

  Future<bool> respond(int reviewId, String content) async {
    _responding = true;
    _responseError = null;
    notifyListeners();
    try {
      await _api.respond(reviewId, content);
      await load(listingId: _selectedListingId);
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

  void _appendReviewsResponse(Map<String, dynamic> response) {
    final data = response['data'] as List? ?? const [];
    _reviews = [
      ..._reviews,
      ...data.whereType<Map>().map(
        (item) => ListingReviewEntry.fromJson(Map<String, dynamic>.from(item)),
      ),
    ];
    final pagination = Map<String, dynamic>.from(
      response['pagination'] as Map? ?? const {},
    );
    _currentPage = (pagination['current_page'] as num?)?.toInt() ?? 1;
    _lastPage = (pagination['last_page'] as num?)?.toInt() ?? 1;
  }
}
