import 'package:flutter/foundation.dart';

import '../../domain/entities/listing.dart';
import '../../domain/repositories/public_listing_repository.dart';
import '../../data/repositories/public_listing_repository_impl.dart';
import '../../data/listing_api.dart';

class PublicListingProvider extends ChangeNotifier {
  PublicListingProvider({PublicListingRepository? repository, ListingApi? api})
    : _repository =
          repository ?? PublicListingRepositoryImpl(api: api ?? ListingApi());

  final PublicListingRepository _repository;
  List<Listing> _listings = [];
  Map<String, int> _categoryCounts = const {};
  bool _categoriesLoading = false;
  String? _categoriesError;
  bool _loading = false;
  bool _loadingMore = false;
  bool _hasMore = false;
  int _totalResults = 0;
  int _currentPage = 1;
  int _searchRevision = 0;
  String? _error;
  String? _queryText;
  String? _neighborhood;
  double? _minRent;
  double? _maxRent;
  String? _currency;
  int? _bedrooms;
  String? _propertyType;
  String _sort = 'recent';

  List<Listing> get listings => List.unmodifiable(_listings);
  bool get loading => _loading;
  bool get loadingMore => _loadingMore;
  bool get hasMore => _hasMore;
  int get totalResults => _totalResults;
  String? get error => _error;
  Map<String, int> get categoryCounts => Map.unmodifiable(_categoryCounts);
  int get totalAvailableListings => _categoryCounts['__total__'] ?? 0;
  bool get categoriesLoading => _categoriesLoading;
  String? get categoriesError => _categoriesError;
  bool get hasActiveFilters =>
      (_queryText?.isNotEmpty ?? false) ||
      (_neighborhood?.isNotEmpty ?? false) ||
      _minRent != null ||
      _maxRent != null ||
      _currency != null ||
      _bedrooms != null ||
      _propertyType != null;

  Future<void> refresh() => search(
    queryText: _queryText,
    neighborhood: _neighborhood,
    minRent: _minRent,
    maxRent: _maxRent,
    currency: _currency,
    bedrooms: _bedrooms,
    propertyType: _propertyType,
    sort: _sort,
  );

  Future<void> loadCategoryCounts() async {
    _categoriesLoading = true;
    _categoriesError = null;
    notifyListeners();
    try {
      _categoryCounts = await _repository.fetchCategoryCounts();
    } catch (error) {
      _categoriesError = error.toString();
    } finally {
      _categoriesLoading = false;
      notifyListeners();
    }
  }

  Future<void> search({
    String? queryText,
    String? neighborhood,
    double? minRent,
    double? maxRent,
    String? currency,
    int? bedrooms,
    String? propertyType,
    String sort = 'recent',
  }) async {
    final normalizedNeighborhood = neighborhood?.trim();
    final normalizedQuery = queryText?.trim();
    _queryText = normalizedQuery == null || normalizedQuery.isEmpty
        ? null
        : normalizedQuery;
    _neighborhood =
        normalizedNeighborhood == null || normalizedNeighborhood.isEmpty
        ? null
        : normalizedNeighborhood;
    _minRent = minRent;
    _maxRent = maxRent;
    _currency = currency;
    _bedrooms = bedrooms;
    final normalizedPropertyType = propertyType?.trim();
    _propertyType =
        normalizedPropertyType == null || normalizedPropertyType.isEmpty
        ? null
        : normalizedPropertyType;
    _sort = sort;
    final revision = ++_searchRevision;
    _listings = [];
    _loading = true;
    _loadingMore = false;
    _hasMore = false;
    _totalResults = 0;
    _currentPage = 1;
    _error = null;
    notifyListeners();

    try {
      final result = await _repository.fetchPage(
        queryText: _queryText,
        neighborhood: _neighborhood,
        minRent: _minRent,
        maxRent: _maxRent,
        currency: _currency,
        bedrooms: _bedrooms,
        propertyType: _propertyType,
        sort: _sort,
      );
      if (revision != _searchRevision) return;
      _listings = result.listings;
      _currentPage = result.currentPage;
      _hasMore = result.hasMore;
      _totalResults = result.totalResults;
    } catch (error) {
      if (revision != _searchRevision) return;
      _error = error.toString();
    } finally {
      if (revision == _searchRevision) {
        _loading = false;
        notifyListeners();
      }
    }
  }

  Future<void> loadMore() async {
    if (_loading || _loadingMore || !_hasMore) return;
    final revision = _searchRevision;

    _loadingMore = true;
    _error = null;
    notifyListeners();

    try {
      final result = await _repository.fetchPage(
        page: _currentPage + 1,
        queryText: _queryText,
        neighborhood: _neighborhood,
        minRent: _minRent,
        maxRent: _maxRent,
        currency: _currency,
        bedrooms: _bedrooms,
        propertyType: _propertyType,
        sort: _sort,
      );
      if (revision != _searchRevision) return;
      final listingIds = _listings.map((listing) => listing.id).toSet();
      _listings = [
        ..._listings,
        ...result.listings.where((listing) => listingIds.add(listing.id)),
      ];
      _currentPage = result.currentPage;
      _hasMore = result.hasMore;
    } catch (error) {
      if (revision != _searchRevision) return;
      _error = error.toString();
    } finally {
      if (revision == _searchRevision) {
        _loadingMore = false;
        notifyListeners();
      }
    }
  }
}
