import '../entities/user_preferences.dart';

abstract interface class PreferencesRepository {
  Future<UserPreferences> loadLocal({int? userId});
  Future<void> saveLocal(UserPreferences preferences, {int? userId});
  Future<UserPreferences> loadRemote();
  Future<UserPreferences> saveRemote(Map<String, dynamic> payload);
}

class PreferencesRejectedException implements Exception {
  const PreferencesRejectedException(this.message);

  final String message;

  @override
  String toString() => message;
}
