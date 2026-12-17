import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/entities/user_preferences.dart';
import '../../domain/repositories/preferences_repository.dart';
import '../sources/preferences_api.dart';

class PreferencesRepositoryImpl implements PreferencesRepository {
  PreferencesRepositoryImpl({PreferencesApi? api})
    : _api = api ?? PreferencesApi();

  static const _cacheKey = 'logefacile_user_preferences';
  final PreferencesApi _api;

  @override
  Future<UserPreferences> loadLocal() async {
    final preferences = await SharedPreferences.getInstance();
    final value = preferences.getString(_cacheKey);
    if (value == null) return const UserPreferences();
    final decoded = jsonDecode(value);
    if (decoded is! Map) {
      throw const FormatException('Préférences locales invalides.');
    }
    return UserPreferences.fromJson(Map<String, dynamic>.from(decoded));
  }

  @override
  Future<void> saveLocal(UserPreferences userPreferences) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(
      _cacheKey,
      jsonEncode(userPreferences.toJson()),
    );
  }

  @override
  Future<UserPreferences> loadRemote() => _api.getPreferences();

  @override
  @override
  Future<UserPreferences> saveRemote(Map<String, dynamic> payload) async {
    try {
      final remote = await _api.updatePreferences(payload);
      final preferences = await SharedPreferences.getInstance();
      await preferences.setString(_cacheKey, jsonEncode(remote.toJson()));
      return remote;
    } on PreferencesApiException catch (error) {
      if (error.statusCode >= 400 && error.statusCode < 500) {
        throw PreferencesRejectedException(error.message);
      }
      rethrow;
    }
  }

  void close() => _api.close();
}
