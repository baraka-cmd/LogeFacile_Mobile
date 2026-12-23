import 'package:flutter/foundation.dart';

import '../../../../shared/listings/data/listing_api.dart';
import '../../../../shared/listings/domain/entities/listing.dart';

class ListingFavoriteProvider extends ChangeNotifier {
  ListingFavoriteProvider({ListingApi? api}) : _api = api ?? ListingApi();

  final ListingApi _api;
  final Set<int> _listingIds = {};
  final Set<int> _pendingListingIds = {};
  final List<Listing> _favorites = [];

  bool _loading = false;
  bool _refreshing = false;
  bool _loadingMore = false;
  bool _clearing = false;
  bool _hasMore = true;
  bool _hasLoaded = false;
  int _currentPage = 0;
  int _totalCount = 0;
  int _availableCount = 0;
  int _rentedCount = 0;
  int _allCount = 0;
  String _sort = 'recent';
  String? _availabilityStatus;
  int? _authenticatedUserId;
  bool _wasAuthenticated = false;
  int _sessionVersion = 0;
  int _queryVersion = 0;
  String? _error;

  List<Listing> get favorites => List.unmodifiable(_favorites);
  Set<int> get pendingListingIds => Set.unmodifiable(_pendingListingIds);
  bool get loading => _loading;
  bool get refreshing => _refreshing;
  bool get loadingMore => _loadingMore;
  bool get hasMore => _hasMore;
  bool get hasLoaded => _hasLoaded;
  int get currentPage => _currentPage;
  int get totalCount => _totalCount;
  int get availableCount => _availableCount;
  int get rentedCount => _rentedCount;
  int get allCount => _allCount;
  String get sort => _sort;
  String? get availabilityStatus => _availabilityStatus;
  bool get updating => _clearing || _pendingListingIds.isNotEmpty;
  bool get clearing => _clearing;
  String? get error => _error;

  bool isFavorite(int listingId) => _listingIds.contains(listingId);
  bool isUpdating(int listingId) => _pendingListingIds.contains(listingId);

  void onAuthenticationChanged({
    required bool authenticated,
    int? userId,
  }) {
    if (!authenticated) {
      if (_wasAuthenticated || _authenticatedUserId != null || _hasLoaded) {
        _resetState();
        notifyListeners();
      }
      _wasAuthenticated = false;
      _authenticatedUserId = null;
      return;
    }

    if (!_wasAuthenticated || _authenticatedUserId != userId) {
      _resetState();
      _wasAuthenticated = true;
      _authenticatedUserId = userId;
      loadFavorites();
    }
  }

  void _resetState() {
    _sessionVersion++;
    _queryVersion++;
    _listingIds.clear();
    _pendingListingIds.clear();
    _favorites.clear();
    _loading = false;
    _refreshing = false;
    _loadingMore = false;
    _clearing = false;
    _hasMore = true;
    _hasLoaded = false;
    _currentPage = 0;
    _totalCount = 0;
    _availableCount = 0;
    _rentedCount = 0;
    _allCount = 0;
    _sort = 'recent';
    _availabilityStatus = null;
    _error = null;
  }

  void clear() {
    _resetState();
    _wasAuthenticated = false;
    _authenticatedUserId = null;
    notifyListeners();
  }

  Future<bool> loadFavorites({
    String? sort,
    String? availabilityStatus,
    bool clearAvailabilityStatus = false,
  }) async {
    if (_clearing) return false;
    if (sort != null) _sort = sort;
    if (clearAvailabilityStatus) {
      _availabilityStatus = null;
    } else if (availabilityStatus != null) {
      _availabilityStatus = availabilityStatus;
    }
    final requestVersion = _sessionVersion;
    final queryVersion = ++_queryVersion;
    _loadingMore = false;
    _refreshing = _favorites.isNotEmpty;
    _loading = _favorites.isEmpty;
    _error = null;
    notifyListeners();

    try {
      final page = await _api.favorites(
        page: 1,
        sort: _sort,
        availabilityStatus: _availabilityStatus,
      );
      if (requestVersion != _sessionVersion || queryVersion != _queryVersion) return false;
      _favorites
        ..clear()
        ..addAll(page.items);
      _listingIds
        ..clear()
        ..addAll(page.favoriteIds);
      _currentPage = page.currentPage;
      _totalCount = page.total;
      _availableCount = page.availableCount;
      _rentedCount = page.rentedCount;
      _allCount = page.allCount;
      _hasMore = page.hasMore;
      _hasLoaded = true;
      return true;
    } catch (error) {
      if (requestVersion == _sessionVersion && queryVersion == _queryVersion) {
        _error = error.toString();
      }
      return false;
    } finally {
      if (requestVersion == _sessionVersion && queryVersion == _queryVersion) {
        _loading = false;
        _refreshing = false;
        notifyListeners();
      }
    }
  }

  Future<bool> loadMore() async {
    if (_clearing || _loading || _refreshing || _loadingMore || !_hasMore) return true;
    final requestVersion = _sessionVersion;
    final queryVersion = _queryVersion;
    _loadingMore = true;
    _error = null;
    notifyListeners();

    try {
      final page = await _api.favorites(
        page: _currentPage + 1,
        sort: _sort,
        availabilityStatus: _availabilityStatus,
      );
      if (requestVersion != _sessionVersion || queryVersion != _queryVersion) return false;
      // _listingIds contains every favorite ID from the server, including
      // items on later pages. Deduplicate loaded cards against the current
      // page collection, not the global heart-state set.
      final loadedIds = _favorites.map((listing) => listing.id).toSet();
      for (final listing in page.items) {
        if (loadedIds.add(listing.id)) {
          _favorites.add(listing);
        }
      }
      _currentPage = page.currentPage;
      _totalCount = page.total;
      _availableCount = page.availableCount;
      _rentedCount = page.rentedCount;
      _allCount = page.allCount;
      _hasMore = page.hasMore;
      return true;
    } catch (error) {
      if (requestVersion == _sessionVersion && queryVersion == _queryVersion) {
        _error = error.toString();
      }
      return false;
    } finally {
      if (requestVersion == _sessionVersion && queryVersion == _queryVersion) {
        _loadingMore = false;
        notifyListeners();
      }
    }
  }

  Future<bool> addFavorite(int listingId) async {
    if (_clearing) return false;
    if (_listingIds.contains(listingId)) return true;
    if (!_pendingListingIds.add(listingId)) return false;
    final requestVersion = _sessionVersion;
    _error = null;
    notifyListeners();

    try {
      final created = await _api.addFavorite(listingId);
      if (requestVersion != _sessionVersion) return false;
      final hadInFlightQuery = _loading || _refreshing || _loadingMore;
      _queryVersion++;
      _loading = false;
      _refreshing = false;
      _loadingMore = false;
      _listingIds.add(listingId);
      if (created) {
        _allCount++;
        _availableCount++;
        if (_availabilityStatus == null || _availabilityStatus == 'available') {
          _totalCount++;
        }
      }
      _hasLoaded = false;
      if (hadInFlightQuery) await loadFavorites();
      return true;
    } catch (error) {
      if (requestVersion == _sessionVersion) _error = error.toString();
      return false;
    } finally {
      if (requestVersion == _sessionVersion) {
        _pendingListingIds.remove(listingId);
        notifyListeners();
      }
    }
  }

  Future<bool> removeFavorite(int listingId) async {
    if (_clearing) return false;
    final isLoadedFavorite = _favorites.any((listing) => listing.id == listingId);
    if (!_listingIds.contains(listingId) && !isLoadedFavorite) return true;
    if (!_pendingListingIds.add(listingId)) return false;
    final requestVersion = _sessionVersion;
    _error = null;
    notifyListeners();

    try {
      await _api.removeFavorite(listingId);
      if (requestVersion != _sessionVersion) return false;
      final hadInFlightQuery = _loading || _refreshing || _loadingMore;
      _queryVersion++;
      _loading = false;
      _refreshing = false;
      _loadingMore = false;
      _listingIds.remove(listingId);
      final favoriteIndex = _favorites.indexWhere(
        (listing) => listing.id == listingId,
      );
      if (favoriteIndex >= 0) {
        final removedListing = _favorites.removeAt(favoriteIndex);
        if (_allCount > 0) _allCount--;
        if (removedListing.isAvailable && _availableCount > 0) {
          _availableCount--;
        } else if (removedListing.isRented && _rentedCount > 0) {
          _rentedCount--;
        }
        if (_availabilityStatus == null ||
            _availabilityStatus == removedListing.availabilityStatus) {
          if (_totalCount > 0) _totalCount--;
        }
      }
      if (favoriteIndex < 0 || hadInFlightQuery) {
        await loadFavorites();
      }
      return true;
    } catch (error) {
      if (requestVersion == _sessionVersion) _error = error.toString();
      return false;
    } finally {
      if (requestVersion == _sessionVersion) {
        _pendingListingIds.remove(listingId);
        notifyListeners();
      }
    }
  }

  Future<bool> clearFavorites() async {
    if (_clearing || _pendingListingIds.isNotEmpty) return false;
    final requestVersion = _sessionVersion;
    final queryVersion = ++_queryVersion;
    _loading = false;
    _refreshing = false;
    _loadingMore = false;
    _clearing = true;
    _error = null;
    notifyListeners();

    try {
      await _api.clearFavorites();
      if (requestVersion != _sessionVersion || queryVersion != _queryVersion) return false;
      _listingIds.clear();
      _favorites.clear();
      _totalCount = 0;
      _availableCount = 0;
      _rentedCount = 0;
      _allCount = 0;
      _currentPage = 1;
      _hasMore = false;
      _hasLoaded = true;
      return true;
    } catch (error) {
      if (requestVersion == _sessionVersion && queryVersion == _queryVersion) {
        _error = error.toString();
      }
      return false;
    } finally {
      if (requestVersion == _sessionVersion && queryVersion == _queryVersion) {
        _clearing = false;
        notifyListeners();
      }
    }
  }
}
