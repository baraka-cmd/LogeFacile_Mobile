import 'package:flutter/foundation.dart';

import '../../data/listing_api.dart';
import '../../domain/entities/listing.dart';

class ListingFavoriteProvider extends ChangeNotifier {
  ListingFavoriteProvider({ListingApi? api}) : _api = api ?? ListingApi();

  final ListingApi _api;
  final Set<int> _listingIds = {};
  List<Listing> _favorites = [];
  bool _loading = false;
  bool _updating = false;
  String? _error;
  int _requestRevision = 0;
  int? _activeUserId;
  bool _authenticated = false;

  List<Listing> get favorites => List.unmodifiable(_favorites);
  bool get loading => _loading;
  bool get updating => _updating;
  String? get error => _error;
  bool isFavorite(int listingId) => _listingIds.contains(listingId);

  void onAuthenticationChanged({required bool authenticated, int? userId}) {
    final nextUserId = authenticated ? userId : null;
    if (_authenticated == authenticated && _activeUserId == nextUserId) return;
    _authenticated = authenticated;
    _activeUserId = nextUserId;
    clear(notify: false);
  }

  void clear({bool notify = true}) {
    _requestRevision++;
    _listingIds.clear();
    _favorites = [];
    _loading = false;
    _updating = false;
    _error = null;
    if (notify) notifyListeners();
  }

  Future<bool> loadFavorites() async {
    final revision = ++_requestRevision;
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      final result = await _api.favorites();
      if (revision != _requestRevision) return false;
      _favorites = result;
      _listingIds
        ..clear()
        ..addAll(_favorites.map((listing) => listing.id));
      return true;
    } catch (error) {
      if (revision == _requestRevision) _error = error.toString();
      return false;
    } finally {
      if (revision == _requestRevision) {
        _loading = false;
        notifyListeners();
      }
    }
  }

  Future<bool> addFavorite(int listingId) async {
    if (_listingIds.contains(listingId)) return true;
    final revision = _requestRevision;
    _updating = true;
    _error = null;
    notifyListeners();
    try {
      await _api.addFavorite(listingId);
      if (revision != _requestRevision) return false;
      final loaded = await loadFavorites();
      if (!loaded) {
        _error ??= 'Impossible de synchroniser les favoris.';
        return false;
      }
      return _listingIds.contains(listingId);
    } catch (error) {
      if (revision == _requestRevision) {
        _error = error.toString();
        notifyListeners();
      }
      return false;
    } finally {
      _updating = false;
      notifyListeners();
    }
  }

  Future<bool> removeFavorite(int listingId) async {
    if (!_listingIds.contains(listingId)) return true;
    final revision = _requestRevision;
    _updating = true;
    _error = null;
    notifyListeners();
    try {
      await _api.removeFavorite(listingId);
      if (revision != _requestRevision) return false;
      _listingIds.remove(listingId);
      _favorites.removeWhere((listing) => listing.id == listingId);
      notifyListeners();
      return true;
    } catch (error) {
      if (revision == _requestRevision) {
        _error = error.toString();
        notifyListeners();
      }
      return false;
    } finally {
      _updating = false;
      notifyListeners();
    }
  }

  Future<bool> clearFavorites() async {
    if (_updating) return false;
    _updating = true;
    _error = null;
    notifyListeners();
    try {
      for (final listing in List<Listing>.of(_favorites)) {
        await _api.removeFavorite(listing.id);
        _listingIds.remove(listing.id);
        _favorites.removeWhere((favorite) => favorite.id == listing.id);
        notifyListeners();
      }
      return true;
    } catch (error) {
      _error = error.toString();
      return false;
    } finally {
      _updating = false;
      notifyListeners();
    }
  }
}
