import '../entities/user_preferences.dart';

abstract interface class PreferencesRepository {
  Future<UserPreferences> loadLocal({int? userId});
  Future<void> saveLocal(UserPreferences preferences, {int? userId});
  Future<Map<String, dynamic>?> loadPendingChanges({required int userId});
  Future<void> savePendingChanges({
    required int userId,
    required Map<String, dynamic> payload,
  });
  Future<void> clearPendingChanges({required int userId});
  Future<UserPreferences> loadRemote();
  Future<UserPreferences> saveRemote(Map<String, dynamic> payload);
}

class PreferencesRejectedException implements Exception {
  const PreferencesRejectedException(this.message);

  final String message;

  @override
  String toString() => message;
}
