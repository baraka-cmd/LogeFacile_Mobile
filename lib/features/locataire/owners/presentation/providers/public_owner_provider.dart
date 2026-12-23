import 'package:flutter/foundation.dart';

import '../../data/sources/public_owner_api.dart';
import '../../data/repositories/public_owner_repository_impl.dart';
import '../../domain/entities/public_owner.dart';
import '../../domain/repositories/public_owner_repository.dart';
import '../../../../shared/listings/domain/entities/listing.dart';

class PublicOwnerProvider extends ChangeNotifier {
  PublicOwnerProvider({PublicOwnerRepository? repository, PublicOwnerApi? api})
    : _repository =
          repository ?? PublicOwnerRepositoryImpl(api: api ?? PublicOwnerApi());

  final PublicOwnerRepository _repository;
  List<PublicOwner> _owners = [];
  List<Listing> _ownerListings = [];
  PublicOwner? _selectedOwner;
  bool _loading = false;
  bool _loadingMore = false;
  bool _hasMore = false;
  int _currentPage = 1;
  int _requestRevision = 0;
  String? _error;
  String? _query;

  List<PublicOwner> get owners => List.unmodifiable(_owners);
  List<Listing> get ownerListings => List.unmodifiable(_ownerListings);
  PublicOwner? get selectedOwner => _selectedOwner;
  bool get loading => _loading;
  bool get loadingMore => _loadingMore;
  bool get hasMore => _hasMore;
  String? get error => _error;

  Future<void> loadOwners({String? query, bool refresh = false}) async {
    final trimmedQuery = query?.trim();
    final normalizedQuery = trimmedQuery == null || trimmedQuery.isEmpty
        ? null
        : trimmedQuery;
    final queryChanged = normalizedQuery != _query;
    if (queryChanged) {
      _query = normalizedQuery;
      _owners = [];
      _currentPage = 1;
      _hasMore = false;
    } else if (!refresh &&
        (_loading || _loadingMore || (!_hasMore && _owners.isNotEmpty))) {
      return;
    }
    final revision = ++_requestRevision;
    final page = refresh || _owners.isEmpty ? 1 : _currentPage + 1;
    _loading = page == 1;
    _loadingMore = page > 1;
    _error = null;
    notifyListeners();
    try {
      final result = await _repository.list(page: page, query: _query);
      if (revision != _requestRevision) return;
      if (page == 1) {
        _owners = result.owners;
      } else {
        final ids = _owners.map((owner) => owner.id).toSet();
        _owners = [
          ..._owners,
          ...result.owners.where((owner) => ids.add(owner.id)),
        ];
      }
      _currentPage = result.currentPage;
      _hasMore = result.hasMore;
    } catch (error) {
      if (revision == _requestRevision) _error = error.toString();
    } finally {
      if (revision == _requestRevision) {
        _loading = false;
        _loadingMore = false;
        notifyListeners();
      }
    }
  }

  Future<void> loadOwnerDetails(int ownerId, {bool refresh = false}) async {
    if (!refresh && _selectedOwner?.id == ownerId && _loading) return;
    final revision = ++_requestRevision;
    _loading = true;
    _loadingMore = false;
    _error = null;
    if (refresh || _selectedOwner?.id != ownerId) {
      _selectedOwner = null;
      _ownerListings = [];
      _currentPage = 1;
      _hasMore = false;
    }
    notifyListeners();
    try {
      final result = await _repository.getById(ownerId);
      if (revision != _requestRevision) return;
      _selectedOwner = result.owner;
      _ownerListings = result.listings;
      _currentPage = result.currentPage;
      _hasMore = result.hasMore;
    } catch (error) {
      if (revision == _requestRevision) _error = error.toString();
    } finally {
      if (revision == _requestRevision) {
        _loading = false;
        notifyListeners();
      }
    }
  }

  Future<void> loadMoreOwnerListings() async {
    final owner = _selectedOwner;
    if (owner == null || _loading || _loadingMore || !_hasMore) return;
    final revision = ++_requestRevision;
    _loadingMore = true;
    _error = null;
    notifyListeners();
    try {
      final result = await _repository.getById(
        owner.id,
        page: _currentPage + 1,
      );
      if (revision != _requestRevision) return;
      final ids = _ownerListings.map((listing) => listing.id).toSet();
      _ownerListings = [
        ..._ownerListings,
        ...result.listings.where((listing) => ids.add(listing.id)),
      ];
      _currentPage = result.currentPage;
      _hasMore = result.hasMore;
    } catch (error) {
      if (revision == _requestRevision) _error = error.toString();
    } finally {
      if (revision == _requestRevision) {
        _loadingMore = false;
        notifyListeners();
      }
    }
  }
}
