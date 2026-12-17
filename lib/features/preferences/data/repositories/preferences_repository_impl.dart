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
  static const _pendingCacheSuffix = '_pending';

  final PreferencesApi _api;

  String _accountCacheKey(int userId) => '$_accountCachePrefix$userId';

  String _pendingCacheKey(int userId) =>
      '${_accountCacheKey(userId)}$_pendingCacheSuffix';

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
  Future<Map<String, dynamic>?> loadPendingChanges({
    required int userId,
  }) async {
    final storage = await SharedPreferences.getInstance();
    final value = storage.getString(_pendingCacheKey(userId));
    if (value == null) return null;

    final decoded = jsonDecode(value);
    if (decoded is! Map) {
      throw const FormatException('Modifications de préférences en attente invalides.');
    }

    return Map<String, dynamic>.from(decoded);
  }

  @override
  Future<void> savePendingChanges({
    required int userId,
    required Map<String, dynamic> payload,
  }) async {
    final storage = await SharedPreferences.getInstance();
    await storage.setString(
      _pendingCacheKey(userId),
      jsonEncode(payload),
    );
  }

  @override
  Future<void> clearPendingChanges({required int userId}) async {
    final storage = await SharedPreferences.getInstance();
    await storage.remove(_pendingCacheKey(userId));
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
