import 'dart:io';

import 'package:flutter/foundation.dart';

import '../../data/listing_api.dart';
import '../../domain/entities/listing.dart';

class ListingProvider extends ChangeNotifier {
  final ListingApi _api;

  ListingProvider({ListingApi? api}) : _api = api ?? ListingApi();

  List<Listing> _listings = [];
  bool _loading = false;
  bool _loadingMore = false;
  bool _saving = false;
  bool _hasMore = false;
  int _page = 1;
  int _queryGeneration = 0;
  String? _error;
  Map<String, String> _fieldErrors = {};
  String? _filter;
  String? _search;
  String? _propertyType;
  String? _status;
  String? _availabilityStatus;
  String _sort = 'recent';

  List<Listing> get listings => List.unmodifiable(_listings);
  bool get loading => _loading;
  bool get loadingMore => _loadingMore;
  bool get saving => _saving;
  bool get hasMore => _hasMore;
  String? get error => _error;
  Map<String, String> get fieldErrors => Map.unmodifiable(_fieldErrors);

  Future<Listing?> getById(int id) async {
    try {
      return await _api.getById(id);
    } catch (error) {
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
    notifyListeners();
    try {
      final response = await _api.list(
        page: _page,
        status: status,
        availabilityStatus: availabilityStatus,
        filter: filter,
        search: search,
        propertyType: propertyType,
        sort: sort,
      );
      if (generation != _queryGeneration) return;
      final data = response['data'] as List<dynamic>;
      _listings = data
          .map(
            (item) => Listing.fromJson(Map<String, dynamic>.from(item as Map)),
          )
          .toList();
      final pagination = response['pagination'];
      _hasMore = pagination is Map ? pagination['has_more'] == true : false;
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
    _saving = true;
    _error = null;
    notifyListeners();
    try {
      final listing = await _api.uploadPhoto(id, photo, onProgress: onProgress);
      _replaceListing(listing);
      return listing;
    } catch (error) {
      _error = error.toString();
      _setFieldErrors(error);
      return null;
    } finally {
      _saving = false;
      notifyListeners();
    }
  }

  Future<Listing?> deletePhoto(int id, int photoId) async {
    _saving = true;
    _error = null;
    notifyListeners();
    try {
      final listing = await _api.deleteListingPhoto(id, photoId);
      _replaceListing(listing);
      return listing;
    } catch (error) {
      _error = error.toString();
      _setFieldErrors(error);
      return null;
    } finally {
      _saving = false;
      notifyListeners();
    }
  }

  Future<Listing?> reorderPhotos(int id, List<int> photoIds) async {
    _saving = true;
    _error = null;
    notifyListeners();
    try {
      final listing = await _api.reorderPhotos(id, photoIds);
      _replaceListing(listing);
      return listing;
    } catch (error) {
      _error = error.toString();
      _setFieldErrors(error);
      return null;
    } finally {
      _saving = false;
      notifyListeners();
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
        sort: _sort,
      );
      if (generation != _queryGeneration) return;
      final items = (response['data'] as List<dynamic>).map(
        (item) => Listing.fromJson(Map<String, dynamic>.from(item as Map)),
      );
      _listings = [..._listings, ...items];
      _page++;
      final pagination = response['pagination'];
      _hasMore = pagination is Map && pagination['has_more'] == true;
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
    _saving = true;
    _error = null;
    _fieldErrors = {};
    notifyListeners();
    try {
      final listing = await _api.create(payload);
      _listings.insert(0, listing);
      notifyListeners();
      return listing;
    } catch (error) {
      _error = error.toString();
      _setFieldErrors(error);
      notifyListeners();
      return null;
    } finally {
      _saving = false;
      notifyListeners();
    }
  }

  Future<Listing?> update(int id, Map<String, dynamic> payload) async {
    _saving = true;
    _error = null;
    _fieldErrors = {};
    notifyListeners();
    try {
      final listing = await _api.update(id, payload);
      final index = _listings.indexWhere((item) => item.id == id);
      if (index >= 0) _listings[index] = listing;
      notifyListeners();
      return listing;
    } catch (error) {
      _error = error.toString();
      _setFieldErrors(error);
      notifyListeners();
      return null;
    } finally {
      _saving = false;
      notifyListeners();
    }
  }

  Future<bool> delete(int id) async {
    _saving = true;
    _error = null;
    _fieldErrors = {};
    notifyListeners();
    try {
      await _api.delete(id);
      _listings.removeWhere((item) => item.id == id);
      notifyListeners();
      return true;
    } catch (error) {
      _error = error.toString();
      notifyListeners();
      return false;
    } finally {
      _saving = false;
      notifyListeners();
    }
  }

  Future<bool> restore(int id) async {
    _saving = true;
    _error = null;
    notifyListeners();
    try {
      final listing = await _api.restore(id);
      _replaceListing(listing);
      return true;
    } catch (error) {
      _error = error.toString();
      notifyListeners();
      return false;
    } finally {
      _saving = false;
      notifyListeners();
    }
  }

  Future<bool> publish(int id) async {
    return _changePublicationStatus(id, publish: true);
  }

  Future<bool> unpublish(int id) async {
    return _changePublicationStatus(id, publish: false);
  }

  Future<bool> _changePublicationStatus(int id, {required bool publish}) async {
    _saving = true;
    _error = null;
    _fieldErrors = {};
    notifyListeners();
    try {
      final listing = publish
          ? await _api.publish(id)
          : await _api.unpublish(id);
      final index = _listings.indexWhere((item) => item.id == id);
      if (index >= 0) _listings[index] = listing;
      notifyListeners();
      return true;
    } catch (error) {
      _error = error.toString();
      _setFieldErrors(error);
      notifyListeners();
      return false;
    } finally {
      _saving = false;
      notifyListeners();
    }
  }

  Future<bool> updateAvailability(int id, String availabilityStatus) async {
    _saving = true;
    _error = null;
    _fieldErrors = {};
    notifyListeners();
    try {
      final listing = await _api.updateAvailability(id, availabilityStatus);
      final index = _listings.indexWhere((item) => item.id == id);
      if (index >= 0) _listings[index] = listing;
      notifyListeners();
      return true;
    } catch (error) {
      _error = error.toString();
      _setFieldErrors(error);
      notifyListeners();
      return false;
    } finally {
      _saving = false;
      notifyListeners();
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
