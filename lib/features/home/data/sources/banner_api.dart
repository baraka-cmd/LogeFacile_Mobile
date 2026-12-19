import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../../../../core/constants/api_constants.dart';
import '../../../../core/services/token_service.dart';
import '../models/banner_model.dart';

typedef BannerAuthorizationHeaderProvider = Future<String?> Function();

class BannerApi {
  BannerApi({
    http.Client? client,
    BannerAuthorizationHeaderProvider? authorizationHeaderProvider,
  }) : _client = client ?? http.Client(),
       _authorizationHeaderProvider =
           authorizationHeaderProvider ?? TokenService().getAuthorizationHeader;

  final http.Client _client;
  final BannerAuthorizationHeaderProvider _authorizationHeaderProvider;
  final TokenService _tokens = TokenService();
  Future<bool>? _refreshFuture;

  Future<List<BannerModel>> getBanners({String? position, String audience = 'all'}) async {
    // L'audience est déterminée par Laravel à partir du jeton authentifié.
    // Le client ne transmet jamais un rôle/audience pour obtenir un contenu privé.
    final query = <String, String>{
      if (position != null) 'position': position,
    };
    final uri = Uri.parse(
      '${ApiConstants.baseUrl}/banners',
    ).replace(queryParameters: query);
    final response = await _client.get(uri, headers: await _headers());
    final decoded = _decode(response);
    final data = decoded['data'] as List<dynamic>? ?? [];
    return data
        .whereType<Map>()
        .map((json) => BannerModel.fromJson(Map<String, dynamic>.from(json)))
        .where((banner) => banner.isValid)
        .toList();
  }

  Future<List<BannerModel>> getBannersByPosition(
    String position, {
    String audience = 'all',
  }) async {
    return getBanners(position: position, audience: audience);
  }

  Future<List<BannerModel>> getAdminBanners() async {
    final page = await getAdminBannersPage();
    return page['items'] as List<BannerModel>;
  }

  Future<Map<String, dynamic>> getAdminBannersPage({
    int page = 1,
    int perPage = 15,
    String? position,
    String? audience,
    String? status,
  }) async {
    final query = <String, String>{
      'page': '$page',
      'per_page': '$perPage',
      if (position != null) 'position': position,
      if (audience != null) 'audience': audience,
      if (status != null) 'status': status,
    };
    final response = await _authenticatedRequest(
      (headers) => _client.get(
        Uri.parse('${ApiConstants.baseUrl}/admin/banners')
            .replace(queryParameters: query),
        headers: headers,
      ),
    );
    final decoded = _decode(response);
    final data = decoded['data'] as List<dynamic>? ?? [];
    final pagination = decoded['pagination'] is Map
        ? Map<String, dynamic>.from(decoded['pagination'] as Map)
        : <String, dynamic>{};
    return {
      'items': data
          .whereType<Map>()
          .map((json) => BannerModel.fromJson(Map<String, dynamic>.from(json)))
          .toList(),
      'current_page': (pagination['current_page'] as num?)?.toInt() ?? page,
      'last_page': (pagination['last_page'] as num?)?.toInt() ?? page,
      'total': (pagination['total'] as num?)?.toInt() ?? data.length,
    };
  }

  Future<BannerModel?> getBannerById(int id) async {
    final response = await _client.get(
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
    final response = await _authenticatedRequest(
      (headers) => _client.delete(
        Uri.parse('${ApiConstants.baseUrl}/admin/banners/$id'),
        headers: headers,
      ),
    );
    return _decode(response);
  }

  Future<Map<String, String>> _headers({bool json = true}) async {
    final authorization = await _authorizationHeaderProvider();
    final headers = <String, String>{'Accept': 'application/json'};
    if (json) headers['Content-Type'] = 'application/json';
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
    return _authenticatedRequest((headers) async {
      final request = http.MultipartRequest(method, uri);
      request.headers.addAll(headers);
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
      final streamed = await _client.send(request);
      return http.Response.fromStream(streamed);
    }, jsonHeaders: false);
  }

  Future<http.Response> _authenticatedRequest(
    Future<http.Response> Function(Map<String, String> headers) send, {
    bool jsonHeaders = true,
  }) async {
    var response = await send(await _headers(json: jsonHeaders));
    if (response.statusCode != 401) return response;

    final refreshed = await _refreshToken();
    if (!refreshed) return response;

    return send(await _headers(json: jsonHeaders));
  }

  Future<bool> _refreshToken() {
    final inFlight = _refreshFuture;
    if (inFlight != null) return inFlight;

    final refresh = _performTokenRefresh();
    _refreshFuture = refresh;
    return refresh.whenComplete(() {
      if (identical(_refreshFuture, refresh)) _refreshFuture = null;
    });
  }

  Future<bool> _performTokenRefresh() async {
    try {
      final refreshToken = await _tokens.getRefreshToken();
      if (refreshToken == null || refreshToken.isEmpty) return false;

      final response = await _client.post(
        Uri.parse('${ApiConstants.baseUrl}${ApiConstants.refreshToken}'),
        headers: const {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({'refresh_token': refreshToken}),
      );
      if (response.statusCode != 200) return false;

      final decoded = jsonDecode(response.body);
      if (decoded is! Map || decoded['data'] is! Map) return false;
      final data = Map<String, dynamic>.from(decoded['data'] as Map);
      final accessToken = data['token'];
      if (accessToken is! String || accessToken.isEmpty) return false;

      await _tokens.saveAccessToken(accessToken);
      final nextRefreshToken = data['refresh_token'];
      if (nextRefreshToken is String && nextRefreshToken.isNotEmpty) {
        await _tokens.saveRefreshToken(nextRefreshToken);
      }
      final expiresAt = DateTime.tryParse(data['expires_at']?.toString() ?? '');
      if (expiresAt != null) await _tokens.saveExpiryDate(expiresAt);
      return true;
    } catch (_) {
      return false;
    }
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
