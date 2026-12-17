import '../entities/user_preferences.dart';

abstract interface class PreferencesRepository {
  Future<UserPreferences> loadLocal();
  Future<void> saveLocal(UserPreferences preferences);
  Future<UserPreferences> loadRemote();
  Future<UserPreferences> saveRemote(Map<String, dynamic> payload);
}


class PreferencesRejectedException implements Exception {
  const PreferencesRejectedException(this.message);

  final String message;

  @override
  String toString() => message;
}
