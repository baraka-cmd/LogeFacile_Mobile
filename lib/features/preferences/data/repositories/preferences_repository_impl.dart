import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/entities/user_preferences.dart';
import '../../domain/repositories/preferences_repository.dart';
import '../sources/preferences_api.dart';

class PreferencesRepositoryImpl implements PreferencesRepository {
  PreferencesRepositoryImpl({PreferencesApi? api})
    : _api = api ?? PreferencesApi();

  static const _deviceThemeKey = 'logefacile_device_theme';
  static const _accountCachePrefix = 'logefacile_user_preferences_';

  final PreferencesApi _api;

  String _accountCacheKey(int userId) => '$_accountCachePrefix$userId';

  @override
  Future<UserPreferences> loadLocal({int? userId}) async {
    final storage = await SharedPreferences.getInstance();

    if (userId == null) {
      final deviceTheme = storage.getString(_deviceThemeKey) ?? 'system';
      return UserPreferences(themeMode: deviceTheme);
    }

    final value = storage.getString(_accountCacheKey(userId));
    if (value == null) return const UserPreferences();

    final decoded = jsonDecode(value);
    if (decoded is! Map) {
      throw const FormatException('Préférences locales invalides.');
    }

    return UserPreferences.fromJson(Map<String, dynamic>.from(decoded));
  }

  @override
  Future<void> saveLocal(
    UserPreferences userPreferences, {
    int? userId,
  }) async {
    final storage = await SharedPreferences.getInstance();

    if (userId == null) {
      await storage.setString(_deviceThemeKey, userPreferences.themeMode);
      return;
    }

    await storage.setString(
      _accountCacheKey(userId),
      jsonEncode(userPreferences.toJson()),
    );
  }

  @override
  Future<UserPreferences> loadRemote() => _api.getPreferences();

  @override
  Future<UserPreferences> saveRemote(Map<String, dynamic> payload) async {
    try {
      return await _api.updatePreferences(payload);
    } on PreferencesApiException catch (error) {
      if (error.statusCode >= 400 && error.statusCode < 500) {
        throw PreferencesRejectedException(error.message);
      }
      rethrow;
    }
  }

  void close() => _api.close();
}
