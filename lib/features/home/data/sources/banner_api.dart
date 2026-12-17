import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:http/http.dart' as http;

import '../../../../core/constants/api_constants.dart';
import '../../../../core/services/token_service.dart';
import '../models/banner_model.dart';

class BannerApi {
  BannerApi({Dio? dio});

  final TokenService _tokens = TokenService();

  Future<List<BannerModel>> getBanners({String? position}) async {
    final query = position == null
        ? null
        : <String, String>{'position': position};
    final uri = Uri.parse(
      '${ApiConstants.baseUrl}/banners',
    ).replace(queryParameters: query);
    final response = await http.get(uri, headers: await _headers());
    final decoded = _decode(response);
    final data = decoded['data'] as List<dynamic>? ?? [];
    return data
        .whereType<Map>()
        .map((json) => BannerModel.fromJson(Map<String, dynamic>.from(json)))
        .where((banner) => banner.isValid)
        .toList();
  }

  Future<List<BannerModel>> getBannersByPosition(String position) async {
    return getBanners(position: position);
  }

  Future<List<BannerModel>> getAdminBanners() async {
    final response = await http.get(
      Uri.parse('${ApiConstants.baseUrl}/admin/banners'),
      headers: await _headers(),
    );
    final decoded = _decode(response);
    final data = decoded['data'] as List<dynamic>? ?? [];
    return data
        .whereType<Map>()
        .map((json) => BannerModel.fromJson(Map<String, dynamic>.from(json)))
        .toList();
  }

  Future<BannerModel?> getBannerById(int id) async {
    final response = await http.get(
      Uri.parse('${ApiConstants.baseUrl}/banners/$id'),
      headers: await _headers(),
    );
    final decoded = _decode(response);
    final data = decoded['data'];
    return data is Map
        ? BannerModel.fromJson(Map<String, dynamic>.from(data))
        : null;
  }

  Future<Map<String, dynamic>> createBanner(Map<String, dynamic> data) async {
    final response = await _sendMultipart(
      'POST',
      Uri.parse('${ApiConstants.baseUrl}/admin/banners'),
      data,
    );
    return _decode(response);
  }

  Future<Map<String, dynamic>> updateBanner(
    int id,
    Map<String, dynamic> data,
  ) async {
    final payload = Map<String, dynamic>.from(data)..['_method'] = 'PUT';
    final response = await _sendMultipart(
      'POST',
      Uri.parse('${ApiConstants.baseUrl}/admin/banners/$id'),
      payload,
    );
    return _decode(response);
  }

  Future<Map<String, dynamic>> deleteBanner(int id) async {
    final response = await http.delete(
      Uri.parse('${ApiConstants.baseUrl}/admin/banners/$id'),
      headers: await _headers(),
    );
    return _decode(response);
  }

  Future<Map<String, String>> _headers() async {
    final authorization = await _tokens.getAuthorizationHeader();
    final headers = <String, String>{'Accept': 'application/json'};
    if (authorization != null) {
      headers['Authorization'] = authorization;
    }
    return headers;
  }

  Future<http.Response> _sendMultipart(
    String method,
    Uri uri,
    Map<String, dynamic> data,
  ) async {
    final request = http.MultipartRequest(method, uri);
    request.headers.addAll(await _headers());
    for (final entry in data.entries) {
      final value = entry.value;
      if (value == null) continue;
      if (value is File) {
        request.files.add(
          await http.MultipartFile.fromPath(entry.key, value.path),
        );
      } else {
        request.fields[entry.key] = value.toString();
      }
    }
    final streamed = await request.send();
    return http.Response.fromStream(streamed);
  }

  Map<String, dynamic> _decode(http.Response response) {
    final decoded = jsonDecode(response.body);
    if (decoded is! Map) {
      throw Exception('Réponse API invalide.');
    }
    final result = Map<String, dynamic>.from(decoded);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(
        result['message']?.toString() ?? 'Erreur lors de la requête bannières.',
      );
    }
    return result;
  }
}
