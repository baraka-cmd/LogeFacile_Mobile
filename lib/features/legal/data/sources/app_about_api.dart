import 'package:dio/dio.dart';

import '../../../../core/network/api_client.dart';
import '../../domain/entities/app_about.dart';

class AppAboutApi {
  AppAboutApi({Dio? dio}) : _dio = dio ?? ApiClient().dio;

  final Dio _dio;

  Future<AppAbout> fetch() async {
    final response = await _dio.get('/app/about');
    final envelope = response.data;
    if (response.statusCode != 200 ||
        envelope is! Map ||
        envelope['success'] != true ||
        envelope['data'] is! Map) {
      throw const FormatException(
        'Les informations publiques de LogeFacile sont indisponibles.',
      );
    }

    return AppAbout.fromJson(
      Map<String, dynamic>.from(envelope['data'] as Map),
    );
  }
}
