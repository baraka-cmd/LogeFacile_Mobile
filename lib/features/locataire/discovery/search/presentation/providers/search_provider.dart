import 'package:flutter/foundation.dart';

import '../../data/sources/search_history_store.dart';

enum SearchStatus { initial, searching, results, suggestions, error, empty }

/// State for the search experience only. Listing data and pagination remain
/// owned by PublicListingProvider.
class SearchProvider extends ChangeNotifier {
  SearchStatus _status = SearchStatus.initial;
  String _query = '';
  List<String> _history = [];
  String _userScope = 'guest';

  SearchStatus get status => _status;
  String get query => _query;
  List<String> get history => List.unmodifiable(_history);

  Future<void> loadHistory({String userScope = 'guest'}) async {
    _userScope = userScope;
    _history = await SearchHistoryStore.load(userScope: _userScope);
    notifyListeners();
  }

  void updateQuery(String value) {
    _query = value;
    _status = SearchStatus.initial;
    notifyListeners();
  }

  Future<void> commitQuery(String value) async {
    final normalized = value.trim();
    if (normalized.isEmpty) return;
    _query = normalized;
    _status = SearchStatus.searching;
    await SearchHistoryStore.add(normalized, userScope: _userScope);
    _history = await SearchHistoryStore.load(userScope: _userScope);
    _status = SearchStatus.results;
    notifyListeners();
  }

  Future<void> removeHistoryEntry(String value) async {
    _history = await SearchHistoryStore.remove(value, userScope: _userScope);
    notifyListeners();
  }

  Future<void> clearHistory() async {
    await SearchHistoryStore.clear(userScope: _userScope);
    _history = [];
    notifyListeners();
  }

  void reset() {
    _query = '';
    _status = SearchStatus.initial;
    notifyListeners();
  }
}
