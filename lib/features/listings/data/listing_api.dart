import 'dart:convert';
import 'dart:async';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../../../core/constants/api_constants.dart';
import '../../../core/services/api_media_url_resolver.dart';
import '../../../core/services/token_service.dart';
import '../domain/entities/listing.dart';

typedef AuthorizationHeaderProvider = Future<String?> Function();

class ListingApi {
  ListingApi({
    http.Client? client,
    AuthorizationHeaderProvider? authorizationHeaderProvider,
  }) : _client = client ?? http.Client(),
       _authorizationHeaderProvider =
           authorizationHeaderProvider ?? TokenService().getAuthorizationHeader;

  final http.Client _client;
  final AuthorizationHeaderProvider _authorizationHeaderProvider;
  final TokenService _tokens = TokenService();
  Future<bool>? _refreshFuture;

  Future<Map<String, String>> _headers({bool json = true}) async {
    final authorization = await _authorizationHeaderProvider();
    final headers = <String, String>{'Accept': 'application/json'};
    if (json) headers['Content-Type'] = 'application/json';
    if (authorization != null) headers['Authorization'] = authorization;
    return headers;
  }

  Future<Map<String, dynamic>> list({
    int page = 1,
    String? status,
    String? availabilityStatus,
    String? filter,
    String? search,
    String? propertyType,
    String sort = 'recent',
    int perPage = 15,
  }) async {
    final queryParameters = <String, String>{
      'page': '$page',
      'per_page': '$perPage',
      'sort': sort,
      'status': ?status,
      'availability_status': ?availabilityStatus,
      'filter': ?filter,
      'search': ?(search?.trim().isNotEmpty == true ? search!.trim() : null),
      'property_type': ?propertyType,
    };
    final uri = Uri.parse(
      '${ApiConstants.baseUrl}/owner/listings',
    ).replace(queryParameters: queryParameters);
    final response = await _authenticatedRequest(
      (headers) => _client.get(uri, headers: headers),
    );
    return _decodeResponse(response);
  }

  Future<Listing> create(Map<String, dynamic> payload) async {
    final response = await _authenticatedRequest(
      (headers) => _client.post(
        Uri.parse('${ApiConstants.baseUrl}/owner/listings'),
        headers: headers,
        body: jsonEncode(payload),
      ),
    );
    final decoded = _decodeResponse(response);
    return Listing.fromJson(decoded['data'] as Map<String, dynamic>);
  }

  Future<Listing> update(int id, Map<String, dynamic> payload) async {
    final response = await _authenticatedRequest(
      (headers) => _client.put(
        Uri.parse('${ApiConstants.baseUrl}/owner/listings/$id'),
        headers: headers,
        body: jsonEncode(payload),
      ),
    );
    final decoded = _decodeResponse(response);
    return Listing.fromJson(decoded['data'] as Map<String, dynamic>);
  }

  Future<void> delete(int id) async {
    final response = await _authenticatedRequest(
      (headers) => _client.delete(
        Uri.parse('${ApiConstants.baseUrl}/owner/listings/$id'),
        headers: headers,
      ),
    );
    _decodeResponse(response);
  }

  Future<Listing> restore(int id) async {
    final response = await _authenticatedRequest(
      (headers) => _client.post(
        Uri.parse('${ApiConstants.baseUrl}/owner/listings/$id/restore'),
        headers: headers,
      ),
    );
    final decoded = _decodeResponse(response);
    return Listing.fromJson(decoded['data'] as Map<String, dynamic>);
  }

  Future<Listing> publish(int id) async {
    final response = await _authenticatedRequest(
      (headers) => _client.post(
        Uri.parse('${ApiConstants.baseUrl}/owner/listings/$id/publish'),
        headers: headers,
      ),
    );
    final decoded = _decodeResponse(response);
    return Listing.fromJson(decoded['data'] as Map<String, dynamic>);
  }

  Future<Listing> unpublish(int id) async {
    final response = await _authenticatedRequest(
      (headers) => _client.post(
        Uri.parse('${ApiConstants.baseUrl}/owner/listings/$id/unpublish'),
        headers: headers,
      ),
    );
    final decoded = _decodeResponse(response);
    return Listing.fromJson(decoded['data'] as Map<String, dynamic>);
  }

  Future<Listing> updateAvailability(
    int listingId,
    String availabilityStatus,
  ) async {
    final response = await _authenticatedRequest(
      (headers) => _client.patch(
        Uri.parse(
          '${ApiConstants.baseUrl}/owner/listings/$listingId/availability',
        ),
        headers: headers,
        body: jsonEncode({'availability_status': availabilityStatus}),
      ),
    );
    final decoded = _decodeResponse(response);
    return Listing.fromJson(decoded['data'] as Map<String, dynamic>);
  }

  Future<Listing> uploadPhoto(
    int listingId,
    File photo, {
    void Function(double)? onProgress,
  }) async {
    final response = await _authenticatedRequest(
      (headers) async {
        final request = http.MultipartRequest(
          'POST',
          Uri.parse('${ApiConstants.baseUrl}/owner/listings/$listingId/photos'),
        );
        request.headers.addAll(headers);
        final length = await photo.length();
        var sentBytes = 0;
        final fileStream = http.ByteStream(
          photo.openRead().map((chunk) {
            sentBytes += chunk.length;
            if (length > 0) onProgress?.call(sentBytes / length);
            return chunk;
          }),
        );
        request.files.add(
          http.MultipartFile(
            'photo',
            fileStream,
            length,
            filename: photo.uri.pathSegments.last,
          ),
        );
        final streamed = await _client.send(request);
        return http.Response.fromStream(streamed);
      },
      jsonHeaders: false,
    );
    final decoded = _decodeResponse(response);
    onProgress?.call(1);
    return Listing.fromJson(decoded['data'] as Map<String, dynamic>);
  }

  Future<Listing> getById(int id) async {
    final response = await _authenticatedRequest(
      (headers) => _client.get(
        Uri.parse('${ApiConstants.baseUrl}/owner/listings/$id'),
        headers: headers,
      ),
    );
    final decoded = _decodeResponse(response);
    return Listing.fromJson(decoded['data'] as Map<String, dynamic>);
  }

  Future<void> deletePhoto(int listingId) async {
    final response = await _authenticatedRequest(
      (headers) => _client.delete(
        Uri.parse('${ApiConstants.baseUrl}/owner/listings/$listingId/photo'),
        headers: headers,
      ),
    );
    _decodeResponse(response);
  }

  Future<Listing> deleteListingPhoto(int listingId, int photoId) async {
    final response = await _authenticatedRequest(
      (headers) => _client.delete(
        Uri.parse(
          '${ApiConstants.baseUrl}/owner/listings/$listingId/photos/$photoId',
        ),
        headers: headers,
      ),
    );
    final decoded = _decodeResponse(response);
    return Listing.fromJson(decoded['data'] as Map<String, dynamic>);
  }

  Future<Listing> reorderPhotos(int listingId, List<int> photoIds) async {
    final response = await _authenticatedRequest(
      (headers) => _client.put(
        Uri.parse(
          '${ApiConstants.baseUrl}/owner/listings/$listingId/photos/order',
        ),
        headers: headers,
        body: jsonEncode({'photo_ids': photoIds}),
      ),
    );
    final decoded = _decodeResponse(response);
    return Listing.fromJson(decoded['data'] as Map<String, dynamic>);
  }

  Future<Map<String, dynamic>> publicList({
    int page = 1,
    int perPage = 15,
    String? query,
    String? neighborhood,
    String? province,
    String? city,
    String? territory,
    String? commune,
    double? minRent,
    double? maxRent,
    String? currency,
    int? bedrooms,
    String? propertyType,
    String sort = 'recent',
  }) async {
    final queryParameters = <String, String>{
      'page': '$page',
      'per_page': '$perPage',
      'sort': sort,
      if (query != null && query.trim().isNotEmpty) 'q': query.trim(),
      if (neighborhood != null && neighborhood.isNotEmpty)
        'quartier': neighborhood,
      if (province != null && province.isNotEmpty) 'province': province,
      if (city != null && city.isNotEmpty) 'ville': city,
      if (territory != null && territory.isNotEmpty) 'territoire': territory,
      if (commune != null && commune.isNotEmpty) 'commune': commune,
      if (minRent != null) 'loyer_min': minRent.toString(),
      if (currency != null && currency.isNotEmpty) 'currency': currency,
      if (maxRent != null) 'loyer_max': maxRent.toString(),
      if (bedrooms != null) 'chambres': '$bedrooms',
      if (propertyType != null && propertyType.isNotEmpty)
        'property_type': propertyType,
    };
    final uri = Uri.parse(
      '${ApiConstants.baseUrl}/annonces',
    ).replace(queryParameters: queryParameters);
    final response = await _client.get(uri, headers: await _headers());
    return _decodeResponse(response);
  }

  Future<List<Map<String, dynamic>>> publicCategories() async {
    final uri = Uri.parse('${ApiConstants.baseUrl}/annonces/categories');
    final response = await _client.get(uri, headers: await _headers());
    final decoded = _decodeResponse(response);
    final data = decoded['data'];
    if (data is! List) {
      throw const FormatException('Référentiel des types de logements invalide.');
    }
    return data
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList(growable: false);
  }

  Future<Listing> publicGetById(int id) async {
    final response = await _client.get(
      Uri.parse('${ApiConstants.baseUrl}/annonces/$id'),
      headers: await _headers(),
    );
    final decoded = _decodeResponse(response);
    return Listing.fromJson(decoded['data'] as Map<String, dynamic>);
  }

  Future<List<Listing>> favorites() async {
    final response = await _authenticatedRequest(
      (headers) => _client.get(
        Uri.parse('${ApiConstants.baseUrl}/me/favoris'),
        headers: headers,
      ),
    );
    final decoded = _decodeResponse(response);
    final data = decoded['data'] as List<dynamic>? ?? [];
    return data
        .map((item) => Listing.fromJson(Map<String, dynamic>.from(item as Map)))
        .toList();
  }

  Future<void> addFavorite(int listingId) async {
    final response = await _authenticatedRequest(
      (headers) => _client.put(
        Uri.parse('${ApiConstants.baseUrl}/me/favoris/$listingId'),
        headers: headers,
      ),
    );
    _decodeResponse(response);
  }

  Future<void> removeFavorite(int listingId) async {
    final response = await _authenticatedRequest(
      (headers) => _client.delete(
        Uri.parse('${ApiConstants.baseUrl}/me/favoris/$listingId'),
        headers: headers,
      ),
    );
    _decodeResponse(response);
  }

  Future<http.Response> _authenticatedRequest(
    Future<http.Response> Function(Map<String, String> headers) send, {
    bool jsonHeaders = true,
  }) async {
    var response = await send(await _headers(json: jsonHeaders));
    if (response.statusCode != 401) return response;

    final refreshed = await _refreshToken();
    if (!refreshed) return response;

    response = await send(await _headers(json: jsonHeaders));
    return response;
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

  Map<String, dynamic> _decodeResponse(http.Response response) {
    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic>) {
      throw Exception('Réponse API invalide.');
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ListingApiException(
        decoded['message']?.toString() ?? 'Erreur API',
        response.statusCode,
        decoded['errors'] is Map<String, dynamic>
            ? Map<String, dynamic>.from(decoded['errors'] as Map)
            : null,
      );
    }
    return _resolveMediaUrls(decoded);
  }

  Map<String, dynamic> _resolveMediaUrls(Map<String, dynamic> value) {
    const mediaFields = {
      'url',
      'image',
      'image_url',
      'image_mobile',
      'image_mobile_url',
      'thumbnail',
      'thumbnail_url',
    };

    dynamic resolve(dynamic item, {String? key}) {
      if (item is Map) {
        return item.map(
          (nestedKey, nestedValue) => MapEntry(
            nestedKey.toString(),
            resolve(nestedValue, key: nestedKey.toString()),
          ),
        );
      }
      if (item is List) {
        return item.map((nested) => resolve(nested)).toList();
      }
      if (item is String && key != null && mediaFields.contains(key)) {
        return ApiMediaUrlResolver.resolve(item);
      }
      return item;
    }

    return resolve(value) as Map<String, dynamic>;
  }
}

class ListingApiException implements Exception {
  final String message;
  final int statusCode;
  final Map<String, dynamic>? errors;

  ListingApiException(this.message, this.statusCode, this.errors);

  @override
  String toString() => message;
}

extension ListingCopyWith on Listing {
  Listing copyWith({String? photoUrl}) {
    return Listing(
      id: id,
      ownerId: ownerId,
      title: title,
      neighborhood: neighborhood,
      province: province,
      city: city,
      territory: territory,
      commune: commune,
      monthlyRent: monthlyRent,
      currency: currency,
      bedrooms: bedrooms,
      description: description,
      status: status,
      availabilityStatus: availabilityStatus,
      moderationStatus: moderationStatus,
      moderationReason: moderationReason,
      archivedAt: archivedAt,
      photoUrl: photoUrl ?? this.photoUrl,
      photos: photos,
      ownerName: ownerName,
      ownerPhone: ownerPhone,
      createdAt: createdAt,
      updatedAt: updatedAt,
      favoritesCount: favoritesCount,
      visitsCount: visitsCount,
      photoUrls: photoUrls,
      propertyType: propertyType,
    );
  }
}
