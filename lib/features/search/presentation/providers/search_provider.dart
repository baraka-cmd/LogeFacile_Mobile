import 'package:flutter/foundation.dart';

import '../../data/search_history_store.dart';

enum SearchStatus { initial, searching, results, suggestions, error, empty }

/// State for the search experience only. Listing data and pagination remain
/// owned by PublicListingProvider.
class SearchProvider extends ChangeNotifier {
  SearchStatus _status = SearchStatus.initial;
  String _query = '';
  List<String> _history = [];

  SearchStatus get status => _status;
  String get query => _query;
  List<String> get history => List.unmodifiable(_history);

  Future<void> loadHistory() async {
    _history = await SearchHistoryStore.load();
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
    await SearchHistoryStore.add(normalized);
    _history = await SearchHistoryStore.load();
    _status = SearchStatus.results;
    notifyListeners();
  }

  Future<void> removeHistoryEntry(String value) async {
    _history = await SearchHistoryStore.remove(value);
    notifyListeners();
  }

  Future<void> clearHistory() async {
    await SearchHistoryStore.clear();
    _history = [];
    notifyListeners();
  }

  void reset() {
    _query = '';
    _status = SearchStatus.initial;
    notifyListeners();
  }
}
