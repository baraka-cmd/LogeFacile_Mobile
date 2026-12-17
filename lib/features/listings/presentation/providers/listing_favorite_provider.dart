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
  int _sessionGeneration = 0;
  int _loadGeneration = 0;
  int? _boundUserId;
  bool _hasBoundUser = false;

  List<Listing> get favorites => List.unmodifiable(_favorites);
  bool get loading => _loading;
  bool get updating => _updating;
  String? get error => _error;
  bool isFavorite(int listingId) => _listingIds.contains(listingId);

  /// Prevents one authenticated account from seeing another account's cache.
  void bindToUser(int? userId) {
    if (_hasBoundUser && _boundUserId == userId) return;
    _hasBoundUser = true;
    _boundUserId = userId;
    clear();
  }

  void clear() {
    _sessionGeneration++;
    _loadGeneration++;
    _listingIds.clear();
    _favorites = [];
    _loading = false;
    _updating = false;
    _error = null;
    notifyListeners();
  }

  Future<bool> loadFavorites() async {
    final session = _sessionGeneration;
    final request = ++_loadGeneration;

    _loading = true;
    _error = null;
    notifyListeners();

    try {
      final favorites = await _api.favorites();
      if (session != _sessionGeneration || request != _loadGeneration) {
        return false;
      }

      _favorites = favorites;
      _listingIds
        ..clear()
        ..addAll(favorites.map((listing) => listing.id));
      return true;
    } catch (error) {
      if (session == _sessionGeneration && request == _loadGeneration) {
        _error = error.toString();
      }
      return false;
    } finally {
      if (session == _sessionGeneration && request == _loadGeneration) {
        _loading = false;
        notifyListeners();
      }
    }
  }

  Future<bool> addFavorite(int listingId) async {
    if (_listingIds.contains(listingId)) return true;
    if (_updating) return false;

    final session = _sessionGeneration;
    _updating = true;
    _error = null;
    notifyListeners();

    try {
      await _api.addFavorite(listingId);
      if (session != _sessionGeneration) return false;

      // The API confirms the write; update the shared heart state immediately.
      _listingIds.add(listingId);
      notifyListeners();

      // Refresh the collection so the favorites screen has the full server view.
      final loaded = await loadFavorites();
      if (!loaded) {
        _error ??= 'Favori enregistré, mais la liste n’a pas pu être actualisée.';
      }
      return _listingIds.contains(listingId);
    } catch (error) {
      if (session == _sessionGeneration) {
        _error = error.toString();
      }
      return false;
    } finally {
      if (session == _sessionGeneration) {
        _updating = false;
        notifyListeners();
      }
    }
  }

  Future<bool> removeFavorite(int listingId) async {
    if (!_listingIds.contains(listingId)) return true;
    if (_updating) return false;

    final session = _sessionGeneration;
    _updating = true;
    _error = null;
    notifyListeners();

    try {
      await _api.removeFavorite(listingId);
      if (session != _sessionGeneration) return false;

      _loadGeneration++;
      _listingIds.remove(listingId);
      _favorites.removeWhere((listing) => listing.id == listingId);
      notifyListeners();
      return true;
    } catch (error) {
      if (session == _sessionGeneration) {
        _error = error.toString();
      }
      return false;
    } finally {
      if (session == _sessionGeneration) {
        _updating = false;
        notifyListeners();
      }
    }
  }

  Future<bool> clearFavorites() async {
    if (_updating) return false;
    if (_favorites.isEmpty && _listingIds.isEmpty) return true;

    final session = _sessionGeneration;
    _updating = true;
    _error = null;
    notifyListeners();

    try {
      // A single server-side DELETE prevents partial clearing after a network
      // failure halfway through a sequence of per-listing requests.
      await _api.clearFavorites();
      if (session != _sessionGeneration) return false;

      _loadGeneration++;
      _listingIds.clear();
      _favorites = [];
      notifyListeners();
      return true;
    } catch (error) {
      if (session == _sessionGeneration) {
        _error = error.toString();
      }
      return false;
    } finally {
      if (session == _sessionGeneration) {
        _updating = false;
        notifyListeners();
      }
    }
  }
}
