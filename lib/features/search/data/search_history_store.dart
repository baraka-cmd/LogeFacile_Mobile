import 'package:shared_preferences/shared_preferences.dart';

class SearchHistoryStore {
  const SearchHistoryStore._();

  static const String _historyKey = 'search_history';

  static Future<List<String>> load() async {
    final preferences = await SharedPreferences.getInstance();
    return preferences.getStringList(_historyKey) ?? [];
  }

  static Future<void> add(String query) async {
    final normalized = query.trim();
    if (normalized.isEmpty) return;
    final preferences = await SharedPreferences.getInstance();
    final history = preferences.getStringList(_historyKey) ?? [];
    history.removeWhere(
      (item) => item.toLowerCase() == normalized.toLowerCase(),
    );
    history.insert(0, normalized);
    if (history.length > 10) history.removeRange(10, history.length);
    await preferences.setStringList(_historyKey, history);
  }

  static Future<List<String>> remove(String query) async {
    final preferences = await SharedPreferences.getInstance();
    final history = preferences.getStringList(_historyKey) ?? [];
    history.removeWhere((item) => item == query);
    await preferences.setStringList(_historyKey, history);
    return history;
  }

  static Future<void> clear() async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.remove(_historyKey);
  }
}
