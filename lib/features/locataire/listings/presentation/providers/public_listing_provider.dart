import 'package:flutter/foundation.dart';

import '../../../../shared/listings/domain/entities/listing.dart';
import '../../../../shared/listings/domain/repositories/public_listing_repository.dart';
import '../../../../shared/listings/data/repositories/public_listing_repository_impl.dart';
import '../../../../shared/listings/data/listing_api.dart';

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
  int _totalResults = 0;
  final Map<String, int> _categoryCounts = {};
  int _totalAvailableListings = 0;
  int _searchRevision = 0;
  int _categoryRevision = 0;
  final Map<String, int> _sectionRevisions = {
    'recent': 0,
    'popular': 0,
    'rent_asc': 0,
  };
  String? _error;

  List<Listing> _recentListings = [];
  List<Listing> _popularListings = [];
  List<Listing> _affordableListings = [];
  List<Map<String, dynamic>> _categories = [];
  bool _recentLoading = false;
  bool _popularLoading = false;
  bool _affordableLoading = false;
  bool _categoriesLoading = false;
  String? _recentError;
  String? _popularError;
  String? _affordableError;
  String? _categoriesError;
  String? _query;
  String? _neighborhood;
  String? _province;
  String? _city;
  String? _territory;
  String? _commune;
  double? _minRent;
  double? _maxRent;
  String? _currency;
  int? _bedrooms;
  String _bedroomsMode = 'exact';
  String? _propertyType;
  String _sort = 'recent';

  List<Listing> get listings => List.unmodifiable(_listings);
  bool get loading => _loading;
  bool get loadingMore => _loadingMore;
  bool get hasMore => _hasMore;
  int get totalResults => _totalResults;
  Map<String, int> get categoryCounts => Map.unmodifiable(_categoryCounts);
  int get totalAvailableListings => _totalAvailableListings;
  String? get categoriesError => _categoriesError;
  String? get error => _error;
  List<Listing> get recentListings => List.unmodifiable(_recentListings);
  List<Listing> get popularListings => List.unmodifiable(_popularListings);
  List<Listing> get affordableListings =>
      List.unmodifiable(_affordableListings);
  List<Map<String, dynamic>> get categories => List.unmodifiable(_categories);
  bool get recentLoading => _recentLoading;
  bool get popularLoading => _popularLoading;
  bool get affordableLoading => _affordableLoading;
  bool get categoriesLoading => _categoriesLoading;
  String? get recentError => _recentError;
  String? get popularError => _popularError;
  String? get affordableError => _affordableError;

  /// Charge les blocs de l'accueil séparément : une erreur sur un bloc
  /// ne doit pas masquer les données déjà obtenues par les autres.

  Future<void> loadCategoryCounts() async {
    await loadHomeCategories();
  }

  Future<void> loadHomeSections() async {
    await Future.wait([
      loadHomeCategories(),
      loadHomeSection('recent'),
      loadHomeSection('popular'),
      loadHomeSection('rent_asc'),
    ]);
  }

  /// Recharge uniquement le référentiel des catégories.
  Future<void> loadHomeCategories() async {
    final revision = ++_categoryRevision;
    _categoriesLoading = true;
    _categoriesError = null;
    notifyListeners();

    try {
      final result = await _repository.fetchCategories();
      if (revision == _categoryRevision) {
        _categories = result;
        _applyCategoryCounts(result);
      }
    } catch (error) {
      if (revision == _categoryRevision) {
        _categoriesError = error.toString();
      }
    } finally {
      if (revision == _categoryRevision) {
        _categoriesLoading = false;
        notifyListeners();
      }
    }
  }

  void _applyCategoryCounts(List<Map<String, dynamic>> categories) {
    _categoryCounts.clear();
    _totalAvailableListings = 0;
    for (final category in categories) {
      final slug = category['slug']?.toString();
      final rawCount = category['listings_count'];
      final count = rawCount is num
          ? rawCount.toInt()
          : int.tryParse(rawCount?.toString() ?? '') ?? 0;
      if (slug == 'all') {
        _totalAvailableListings = count;
      } else if (slug != null && slug.isNotEmpty) {
        _categoryCounts[slug] = count;
      }
    }
  }

  /// Recharge un seul bloc de l'accueil sans invalider les autres blocs.
  Future<void> loadHomeSection(String sort) {
    return _loadHomeSection(
      sort: sort,
      currency: sort == 'rent_asc' ? 'USD' : null,
    );
  }

  Future<void> _loadHomeSection({
    required String sort,
    String? currency,
  }) async {
    final revision = (_sectionRevisions[sort] ?? 0) + 1;
    _sectionRevisions[sort] = revision;

    void setLoading(bool value) {
      if (sort == 'recent') _recentLoading = value;
      if (sort == 'popular') _popularLoading = value;
      if (sort == 'rent_asc') _affordableLoading = value;
    }

    void setError(String? value) {
      if (sort == 'recent') _recentError = value;
      if (sort == 'popular') _popularError = value;
      if (sort == 'rent_asc') _affordableError = value;
    }

    setLoading(true);
    setError(null);
    notifyListeners();

    try {
      final result = await _repository.fetchPage(
        page: 1,
        perPage: 6,
        sort: sort,
        currency: currency,
      );
      if (revision != _sectionRevisions[sort]) return;
      if (sort == 'recent') _recentListings = result.listings;
      if (sort == 'popular') _popularListings = result.listings;
      if (sort == 'rent_asc') _affordableListings = result.listings;
    } catch (error) {
      if (revision != _sectionRevisions[sort]) return;
      setError(error.toString());
    } finally {
      if (revision == _sectionRevisions[sort]) {
        setLoading(false);
        notifyListeners();
      }
    }
  }

  bool get hasActiveFilters =>
      (_query?.isNotEmpty ?? false) ||
      (_neighborhood?.isNotEmpty ?? false) ||
      (_province?.isNotEmpty ?? false) ||
      (_city?.isNotEmpty ?? false) ||
      (_territory?.isNotEmpty ?? false) ||
      (_commune?.isNotEmpty ?? false) ||
      _minRent != null ||
      _maxRent != null ||
      _currency != null ||
      _bedrooms != null ||
      _propertyType != null;

  Future<void> refresh() => search(
    preserveResults: true,
    query: _query,
    neighborhood: _neighborhood,
    province: _province,
    city: _city,
    territory: _territory,
    commune: _commune,
    minRent: _minRent,
    maxRent: _maxRent,
    currency: _currency,
    bedrooms: _bedrooms,
    bedroomsMode: _bedroomsMode,
    propertyType: _propertyType,
    sort: _sort,
  );

  Future<void> search({
    bool preserveResults = false,
    String? query,
    String? neighborhood,
    String? province,
    String? city,
    String? territory,
    String? commune,
    double? minRent,
    double? maxRent,
    String? currency,
    int? bedrooms,
    String bedroomsMode = 'exact',
    String? propertyType,
    String sort = 'recent',
  }) async {
    final normalizedQuery = query?.trim();
    _query = normalizedQuery == null || normalizedQuery.isEmpty
        ? null
        : normalizedQuery;
    final normalizedNeighborhood = neighborhood?.trim();
    _neighborhood =
        normalizedNeighborhood == null || normalizedNeighborhood.isEmpty
        ? null
        : normalizedNeighborhood;
    _province = province?.trim().isEmpty == true ? null : province?.trim();
    _city = city?.trim().isEmpty == true ? null : city?.trim();
    _territory = territory?.trim().isEmpty == true ? null : territory?.trim();
    _commune = commune?.trim().isEmpty == true ? null : commune?.trim();
    _minRent = minRent;
    _maxRent = maxRent;
    _currency =
        currency ??
        ((minRent != null ||
                maxRent != null ||
                sort == 'rent_asc' ||
                sort == 'rent_desc')
            ? 'USD'
            : null);
    _bedrooms = bedrooms;
    _bedroomsMode = bedroomsMode;
    final normalizedPropertyType = propertyType?.trim();
    _propertyType =
        normalizedPropertyType == null || normalizedPropertyType.isEmpty
        ? null
        : normalizedPropertyType;
    _sort = sort;
    final revision = ++_searchRevision;
    if (!preserveResults) _listings = [];
    _loading = true;
    _loadingMore = false;
    _hasMore = false;
    _currentPage = 1;
    _totalResults = 0;
    _error = null;
    notifyListeners();

    try {
      final result = await _repository.fetchPage(
        query: _query,
        neighborhood: _neighborhood,
        province: _province,
        city: _city,
        territory: _territory,
        commune: _commune,
        minRent: _minRent,
        maxRent: _maxRent,
        currency: _currency,
        bedrooms: _bedrooms,
        bedroomsMode: _bedroomsMode,
        propertyType: _propertyType,
        sort: _sort,
      );
      if (revision != _searchRevision) return;
      _listings = result.listings;
      _currentPage = result.currentPage;
      _totalResults = result.totalResults;
      _hasMore = result.hasMore;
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
        query: _query,
        neighborhood: _neighborhood,
        province: _province,
        city: _city,
        territory: _territory,
        commune: _commune,
        minRent: _minRent,
        maxRent: _maxRent,
        currency: _currency,
        bedrooms: _bedrooms,
        bedroomsMode: _bedroomsMode,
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
