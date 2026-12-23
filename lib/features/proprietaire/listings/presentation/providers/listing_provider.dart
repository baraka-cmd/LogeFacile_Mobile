import 'dart:io';

import 'package:flutter/foundation.dart';

import '../../../../shared/listings/data/listing_api.dart';
import '../../../../shared/listings/domain/entities/listing.dart';
import '../../../../shared/listings/data/models/owner_listings_page_model.dart';

class ListingProvider extends ChangeNotifier {
  final ListingApi _api;

  ListingProvider({ListingApi? api}) : _api = api ?? ListingApi();

  List<Listing> _listings = [];
  bool _loading = false;
  bool _loadingMore = false;
  bool _saving = false;
  bool _hasMore = false;
  int _page = 1;
  int _total = 0;
  int _lastPage = 1;
  int _perPage = 15;
  Map<String, int> _summary = const {};

  int _queryGeneration = 0;
  int _sessionVersion = 0;
  int? _activeUserId;
  bool _wasAuthenticated = false;
  String? _error;
  Map<String, String> _fieldErrors = {};
  String? _filter;
  String? _search;
  String? _propertyType;
  String? _status;
  String? _availabilityStatus;
  String _sort = 'recent';
  String? _currency;
  String? _createdFrom;
  String? _createdTo;

  List<Listing> get listings => List.unmodifiable(_listings);
  bool get loading => _loading;
  bool get loadingMore => _loadingMore;
  bool get saving => _saving;
  bool get hasMore => _hasMore;
  int get total => _total;
  int get currentPage => _page;
  int get lastPage => _lastPage;
  int get perPage => _perPage;
  Map<String, int> get summary => Map.unmodifiable(_summary);
  String? get error => _error;
  Map<String, String> get fieldErrors => Map.unmodifiable(_fieldErrors);

  void onAuthenticationChanged({required bool authenticated, int? userId}) {
    final nextUserId = authenticated ? userId : null;
    if (_wasAuthenticated == authenticated && _activeUserId == nextUserId) {
      return;
    }
    _wasAuthenticated = authenticated;
    _activeUserId = nextUserId;
    clearForSessionChange(notify: false);
  }

  void clearForSessionChange({bool notify = true}) {
    _sessionVersion++;
    _queryGeneration++;
    _listings = [];
    _loading = false;
    _loadingMore = false;
    _saving = false;
    _hasMore = false;
    _page = 1;
    _total = 0;
    _lastPage = 1;
    _perPage = 15;
    _summary = const {};
    _error = null;
    _fieldErrors = {};
    _filter = null;
    _search = null;
    _propertyType = null;
    _status = null;
    _availabilityStatus = null;
    _sort = 'recent';
    _currency = null;
    _createdFrom = null;
    _createdTo = null;
    if (notify) notifyListeners();
  }

  Future<Listing?> getById(int id) async {
    final session = _sessionVersion;
    try {
      final listing = await _api.getById(id);
      return session == _sessionVersion ? listing : null;
    } catch (error) {
      if (session != _sessionVersion) return null;
      _error = error.toString();
      notifyListeners();
      return null;
    }
  }

  Future<void> load({
    String? status,
    String? availabilityStatus,
    String? filter,
    String? search,
    String? propertyType,
    String? currency,
    String? createdFrom,
    String? createdTo,
    String sort = 'recent',
  }) async {
    final generation = ++_queryGeneration;
    _loading = true;
    _loadingMore = false;
    _error = null;
    _fieldErrors = {};
    _page = 1;
    _hasMore = false;
    _listings = [];
    _filter = filter;
    _search = search;
    _propertyType = propertyType;
    _status = status;
    _availabilityStatus = availabilityStatus;
    _sort = sort;
    _currency = currency;
    _createdFrom = createdFrom;
    _createdTo = createdTo;
    _total = 0;
    _lastPage = 1;
    _summary = const {};
    notifyListeners();
    try {
      final response = await _api.list(
        page: _page,
        status: status,
        availabilityStatus: availabilityStatus,
        filter: filter,
        search: search,
        propertyType: propertyType,
        currency: currency,
        createdFrom: createdFrom,
        createdTo: createdTo,
        sort: sort,
      );
      if (generation != _queryGeneration) return;
      final page = OwnerListingsPageModel.fromJson(response);
      _listings = List<Listing>.of(page.items);
      _page = page.currentPage;
      _total = page.total;
      _lastPage = page.lastPage;
      _perPage = page.perPage;
      _hasMore = page.hasMore;
      _summary = Map<String, int>.of(page.summary);
    } catch (error) {
      if (generation == _queryGeneration) _error = error.toString();
    } finally {
      if (generation == _queryGeneration) {
        _loading = false;
        notifyListeners();
      }
    }
  }

  Future<Listing?> uploadPhoto(
    int id,
    File photo, {
    void Function(double)? onProgress,
  }) async {
    final session = _sessionVersion;
    _saving = true;
    _error = null;
    notifyListeners();
    try {
      final listing = await _api.uploadPhoto(id, photo, onProgress: onProgress);
      if (session != _sessionVersion) return null;
      _replaceListing(listing);
      return listing;
    } catch (error) {
      if (session != _sessionVersion) return null;
      _error = error.toString();
      _setFieldErrors(error);
      return null;
    } finally {
      if (session == _sessionVersion) {
        _saving = false;
        notifyListeners();
      }
    }
  }

  Future<Listing?> deletePhoto(int id, int photoId) async {
    final session = _sessionVersion;
    _saving = true;
    _error = null;
    notifyListeners();
    try {
      final listing = await _api.deleteListingPhoto(id, photoId);
      if (session != _sessionVersion) return null;
      _replaceListing(listing);
      return listing;
    } catch (error) {
      if (session != _sessionVersion) return null;
      _error = error.toString();
      _setFieldErrors(error);
      return null;
    } finally {
      if (session == _sessionVersion) {
        _saving = false;
        notifyListeners();
      }
    }
  }

  Future<Listing?> reorderPhotos(int id, List<int> photoIds) async {
    final session = _sessionVersion;
    _saving = true;
    _error = null;
    notifyListeners();
    try {
      final listing = await _api.reorderPhotos(id, photoIds);
      if (session != _sessionVersion) return null;
      _replaceListing(listing);
      return listing;
    } catch (error) {
      if (session != _sessionVersion) return null;
      _error = error.toString();
      _setFieldErrors(error);
      return null;
    } finally {
      if (session == _sessionVersion) {
        _saving = false;
        notifyListeners();
      }
    }
  }

  Future<void> loadMore() async {
    if (_loading || _loadingMore || !_hasMore) return;
    final generation = _queryGeneration;
    _loadingMore = true;
    _error = null;
    notifyListeners();
    try {
      final response = await _api.list(
        page: _page + 1,
        status: _status,
        availabilityStatus: _availabilityStatus,
        filter: _filter,
        search: _search,
        propertyType: _propertyType,
        currency: _currency,
        createdFrom: _createdFrom,
        createdTo: _createdTo,
        sort: _sort,
      );
      if (generation != _queryGeneration) return;
      final page = OwnerListingsPageModel.fromJson(response);
      final knownIds = _listings.map((listing) => listing.id).toSet();
      _listings = [
        ..._listings,
        ...page.items.where((listing) => knownIds.add(listing.id)),
      ];
      _page = page.currentPage;
      _total = page.total;
      _lastPage = page.lastPage;
      _perPage = page.perPage;
      _hasMore = page.hasMore;
      if (page.summary.isNotEmpty) {
        _summary = Map<String, int>.of(page.summary);
      }
    } catch (error) {
      if (generation == _queryGeneration) _error = error.toString();
    } finally {
      if (generation == _queryGeneration) {
        _loadingMore = false;
        notifyListeners();
      }
    }
  }

  Future<Listing?> create(Map<String, dynamic> payload) async {
    final session = _sessionVersion;
    _saving = true;
    _error = null;
    _fieldErrors = {};
    notifyListeners();
    try {
      final listing = await _api.create(payload);
      if (session != _sessionVersion) return null;
      _listings.insert(0, listing);
      notifyListeners();
      return listing;
    } catch (error) {
      if (session != _sessionVersion) return null;
      _error = error.toString();
      _setFieldErrors(error);
      notifyListeners();
      return null;
    } finally {
      if (session == _sessionVersion) {
        _saving = false;
        notifyListeners();
      }
    }
  }

  Future<Listing?> update(int id, Map<String, dynamic> payload) async {
    final session = _sessionVersion;
    _saving = true;
    _error = null;
    _fieldErrors = {};
    notifyListeners();
    try {
      final listing = await _api.update(id, payload);
      if (session != _sessionVersion) return null;
      final index = _listings.indexWhere((item) => item.id == id);
      if (index >= 0) _listings[index] = listing;
      notifyListeners();
      return listing;
    } catch (error) {
      if (session != _sessionVersion) return null;
      _error = error.toString();
      _setFieldErrors(error);
      notifyListeners();
      return null;
    } finally {
      if (session == _sessionVersion) {
        _saving = false;
        notifyListeners();
      }
    }
  }

  Future<bool> delete(int id) async {
    final session = _sessionVersion;
    _saving = true;
    _error = null;
    _fieldErrors = {};
    notifyListeners();
    try {
      await _api.delete(id);
      if (session != _sessionVersion) return false;
      _listings.removeWhere((item) => item.id == id);
      notifyListeners();
      return true;
    } catch (error) {
      if (session != _sessionVersion) return false;
      _error = error.toString();
      notifyListeners();
      return false;
    } finally {
      if (session == _sessionVersion) {
        _saving = false;
        notifyListeners();
      }
    }
  }

  Future<bool> restore(int id) async {
    final session = _sessionVersion;
    _saving = true;
    _error = null;
    notifyListeners();
    try {
      final listing = await _api.restore(id);
      if (session != _sessionVersion) return false;
      _replaceListing(listing);
      return true;
    } catch (error) {
      if (session != _sessionVersion) return false;
      _error = error.toString();
      notifyListeners();
      return false;
    } finally {
      if (session == _sessionVersion) {
        _saving = false;
        notifyListeners();
      }
    }
  }

  Future<bool> publish(int id) async {
    return _changePublicationStatus(id, publish: true);
  }

  Future<bool> unpublish(int id) async {
    return _changePublicationStatus(id, publish: false);
  }

  Future<bool> _changePublicationStatus(int id, {required bool publish}) async {
    final session = _sessionVersion;
    _saving = true;
    _error = null;
    _fieldErrors = {};
    notifyListeners();
    try {
      final listing = publish
          ? await _api.publish(id)
          : await _api.unpublish(id);
      if (session != _sessionVersion) return false;
      final index = _listings.indexWhere((item) => item.id == id);
      if (index >= 0) _listings[index] = listing;
      notifyListeners();
      return true;
    } catch (error) {
      if (session != _sessionVersion) return false;
      _error = error.toString();
      _setFieldErrors(error);
      notifyListeners();
      return false;
    } finally {
      if (session == _sessionVersion) {
        _saving = false;
        notifyListeners();
      }
    }
  }

  Future<bool> updateAvailability(int id, String availabilityStatus) async {
    final session = _sessionVersion;
    _saving = true;
    _error = null;
    _fieldErrors = {};
    notifyListeners();
    try {
      final listing = await _api.updateAvailability(id, availabilityStatus);
      if (session != _sessionVersion) return false;
      final index = _listings.indexWhere((item) => item.id == id);
      if (index >= 0) _listings[index] = listing;
      notifyListeners();
      return true;
    } catch (error) {
      if (session != _sessionVersion) return false;
      _error = error.toString();
      _setFieldErrors(error);
      notifyListeners();
      return false;
    } finally {
      if (session == _sessionVersion) {
        _saving = false;
        notifyListeners();
      }
    }
  }

  void _setFieldErrors(Object error) {
    if (error is! ListingApiException || error.errors == null) return;

    _fieldErrors = {
      for (final entry in error.errors!.entries)
        if (entry.value is List && entry.value.isNotEmpty)
          entry.key: entry.value.first.toString(),
    };
  }

  void _replaceListing(Listing listing) {
    final index = _listings.indexWhere((item) => item.id == listing.id);
    if (index >= 0) _listings[index] = listing;
    notifyListeners();
  }
}
