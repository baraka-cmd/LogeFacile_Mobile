import 'package:shared_preferences/shared_preferences.dart';

/// Local search history partitioned by the authenticated account.
///
/// The scope must be the stable application user ID, never an email or token.
/// Guest history is intentionally isolated from every authenticated account.
class SearchHistoryStore {
  const SearchHistoryStore._();

  static const int maxEntries = 10;

  static String _key(String userScope) {
    final scope = userScope.trim().isEmpty ? 'guest' : userScope.trim();
    return 'search_history_$scope';
  }

  static Future<List<String>> load({String userScope = 'guest'}) async {
    final preferences = await SharedPreferences.getInstance();
    return List.unmodifiable(preferences.getStringList(_key(userScope)) ?? []);
  }

  static Future<void> add(
    String query, {
    String userScope = 'guest',
  }) async {
    final normalized = query.trim().replaceAll(RegExp(r'\\s+'), ' ');
    if (normalized.isEmpty) return;

    final preferences = await SharedPreferences.getInstance();
    final key = _key(userScope);
    final history = preferences.getStringList(key) ?? [];
    history.removeWhere(
      (item) => item.trim().toLowerCase() == normalized.toLowerCase(),
    );
    history.insert(0, normalized);
    if (history.length > maxEntries) {
      history.removeRange(maxEntries, history.length);
    }
    await preferences.setStringList(key, history);
  }

  static Future<List<String>> remove(
    String query, {
    String userScope = 'guest',
  }) async {
    final preferences = await SharedPreferences.getInstance();
    final key = _key(userScope);
    final history = preferences.getStringList(key) ?? [];
    history.removeWhere((item) => item == query);
    await preferences.setStringList(key, history);
    return List.unmodifiable(history);
  }

  static Future<void> clear({String userScope = 'guest'}) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.remove(_key(userScope));
  }
}
