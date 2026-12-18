import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../../core/constants/api_constants.dart';
import '../../../../core/network/api_client.dart';
import '../../domain/entities/app_about.dart';

class AppAboutApi {
  AppAboutApi({ApiClient? apiClient})
    : _apiClient = apiClient ?? ApiClient();

  final ApiClient _apiClient;

  Future<AppAbout> fetch() async {
    final response = await _apiClient.sendAuthenticatedHttp(
      method: 'GET',
      uri: Uri.parse('${ApiConstants.baseUrl}/app/about'),
    );
    if (response.statusCode != 200) {
      throw const FormatException(
        'Les informations publiques de LogeFacile sont indisponibles.',
      );
    }

    final envelope = jsonDecode(response.body);
    if (envelope is! Map ||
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
