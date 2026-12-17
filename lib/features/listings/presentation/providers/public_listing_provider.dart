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
  bool _loading = false;
  bool _loadingMore = false;
  bool _hasMore = false;
  int _currentPage = 1;
  int _total = 0;
  int _searchRevision = 0;
  String? _error;
  String? _query;
  String? _neighborhood;
  double? _minRent;
  double? _maxRent;
  String? _currency;
  int? _bedrooms;
  int? _bedroomsMin;
  String _bedroomsMode = 'exact';
  String? _propertyType;
  String _sort = 'recent';

  List<Listing> get listings => List.unmodifiable(_listings);
  bool get loading => _loading;
  bool get loadingMore => _loadingMore;
  bool get hasMore => _hasMore;
  int get total => _total;
  String? get error => _error;
  bool get hasActiveFilters =>
      (_query?.isNotEmpty ?? false) ||
      (_neighborhood?.isNotEmpty ?? false) ||
      _minRent != null || _maxRent != null || _bedrooms != null ||
      _bedroomsMin != null || _propertyType != null || _currency != null;

  Future<void> refresh() => search(
    query: _query, neighborhood: _neighborhood, minRent: _minRent,
    maxRent: _maxRent, currency: _currency, bedrooms: _bedrooms,
    bedroomsMin: _bedroomsMin, bedroomsMode: _bedroomsMode,
    propertyType: _propertyType, sort: _sort,
  );

  Future<void> search({
    String? query,
    String? neighborhood,
    double? minRent,
    double? maxRent,
    String? currency,
    int? bedrooms,
    int? bedroomsMin,
    String bedroomsMode = 'exact',
    String? propertyType,
    String sort = 'recent',
  }) async {
    _query = query?.trim().isEmpty == true ? null : query?.trim();
    _neighborhood = neighborhood?.trim().isEmpty == true ? null : neighborhood?.trim();
    _minRent = minRent;
    _maxRent = maxRent;
    _currency = currency;
    _bedrooms = bedrooms;
    _bedroomsMin = bedroomsMin;
    _bedroomsMode = bedroomsMode;
    _propertyType = propertyType?.trim().isEmpty == true ? null : propertyType?.trim();
    _sort = sort;

    final revision = ++_searchRevision;
    _listings = [];
    _loading = true;
    _loadingMore = false;
    _hasMore = false;
    _currentPage = 1;
    _total = 0;
    _error = null;
    notifyListeners();

    try {
      final result = await _repository.fetchPage(
        query: _query, neighborhood: _neighborhood, minRent: _minRent,
        maxRent: _maxRent, currency: _currency, bedrooms: _bedrooms,
        bedroomsMin: _bedroomsMin, bedroomsMode: _bedroomsMode,
        propertyType: _propertyType, sort: _sort,
      );
      if (revision != _searchRevision) return;
      _listings = result.listings;
      _currentPage = result.currentPage;
      _hasMore = result.hasMore;
      _total = result.total;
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
        page: _currentPage + 1, query: _query, neighborhood: _neighborhood,
        minRent: _minRent, maxRent: _maxRent, currency: _currency,
        bedrooms: _bedrooms, bedroomsMin: _bedroomsMin,
        bedroomsMode: _bedroomsMode, propertyType: _propertyType, sort: _sort,
      );
      if (revision != _searchRevision) return;
      final ids = _listings.map((listing) => listing.id).toSet();
      _listings = [..._listings, ...result.listings.where((item) => ids.add(item.id))];
      _currentPage = result.currentPage;
      _hasMore = result.hasMore;
      _total = result.total;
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
