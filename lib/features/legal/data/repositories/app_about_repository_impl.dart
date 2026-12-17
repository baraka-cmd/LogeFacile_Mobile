import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/entities/app_about.dart';
import '../sources/app_about_api.dart';

class AppAboutRepositoryImpl {
  AppAboutRepositoryImpl({AppAboutApi? api}) : _api = api ?? AppAboutApi();

  static const _cacheKey = 'logefacile_public_about';
  final AppAboutApi _api;

  Future<AppAbout> getAbout() async {
    final preferences = await SharedPreferences.getInstance();

    try {
      final fresh = (await _api.fetch()).copyWith(
        cachedAt: DateTime.now(),
        isStale: false,
      );
      await preferences.setString(_cacheKey, jsonEncode(fresh.toJson()));
      return fresh;
    } catch (_) {
      final cachedValue = preferences.getString(_cacheKey);
      if (cachedValue == null) rethrow;

      final decoded = jsonDecode(cachedValue);
      if (decoded is! Map) rethrow;

      return AppAbout.fromJson(
        Map<String, dynamic>.from(decoded),
        isStale: true,
      );
    }
  }
}
