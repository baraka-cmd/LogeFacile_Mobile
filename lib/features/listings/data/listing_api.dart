import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../../../core/constants/api_constants.dart';
import '../../../core/network/api_client.dart';
import '../../../core/services/api_media_url_resolver.dart';
import '../../../core/services/token_service.dart';
import '../domain/entities/listing.dart';

class ListingApi {
  static final http.Client _sharedHttpClient = http.Client();

  ListingApi({
    http.Client? httpClient,
    Future<String?> Function()? authorizationHeaderProvider,
    Future<bool> Function()? refreshAuthentication,
    Future<void> Function()? handleUnauthorized,
  }) : _httpClient = httpClient ?? _sharedHttpClient,
       _authorizationHeaderProvider =
           authorizationHeaderProvider ?? TokenService().getAuthorizationHeader,
       _refreshAuthentication =
           refreshAuthentication ?? ApiClient().refreshAuthentication,
       _handleUnauthorized =
           handleUnauthorized ?? ApiClient().handleUnauthorizedResponse;

  final http.Client _httpClient;
  final Future<String?> Function() _authorizationHeaderProvider;
  final Future<bool> Function() _refreshAuthentication;
  final Future<void> Function() _handleUnauthorized;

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
    final query = <String, String>{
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
    ).replace(queryParameters: query);
    final response = await _authenticatedRequest(
      (headers) => _httpClient.get(uri, headers: headers),
    );
    return _decodeResponse(response);
  }

  Future<Listing> create(Map<String, dynamic> payload) async {
    final response = await _authenticatedRequest(
      (headers) => _httpClient.post(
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
      (headers) => _httpClient.put(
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
      (headers) => _httpClient.delete(
        Uri.parse('${ApiConstants.baseUrl}/owner/listings/$id'),
        headers: headers,
      ),
    );
    _decodeResponse(response);
  }

  Future<Listing> restore(int id) async {
    final response = await _authenticatedRequest(
      (headers) => _httpClient.post(
        Uri.parse('${ApiConstants.baseUrl}/owner/listings/$id/restore'),
        headers: headers,
      ),
    );
    final decoded = _decodeResponse(response);
    return Listing.fromJson(decoded['data'] as Map<String, dynamic>);
  }

  Future<Listing> publish(int id) async {
    final response = await _authenticatedRequest(
      (headers) => _httpClient.post(
        Uri.parse('${ApiConstants.baseUrl}/owner/listings/$id/publish'),
        headers: headers,
      ),
    );
    final decoded = _decodeResponse(response);
    return Listing.fromJson(decoded['data'] as Map<String, dynamic>);
  }

  Future<Listing> unpublish(int id) async {
    final response = await _authenticatedRequest(
      (headers) => _httpClient.post(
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
      (headers) => _httpClient.patch(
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
    final response = await _authenticatedRequest((headers) async {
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
      final streamed = await _httpClient.send(request);
      return http.Response.fromStream(streamed);
    }, json: false);
    final decoded = _decodeResponse(response);
    onProgress?.call(1);
    return Listing.fromJson(decoded['data'] as Map<String, dynamic>);
  }

  Future<Listing> getById(int id) async {
    final response = await _authenticatedRequest(
      (headers) => _httpClient.get(
        Uri.parse('${ApiConstants.baseUrl}/owner/listings/$id'),
        headers: headers,
      ),
    );
    final decoded = _decodeResponse(response);
    return Listing.fromJson(decoded['data'] as Map<String, dynamic>);
  }

  Future<void> deletePhoto(int listingId) async {
    final response = await _authenticatedRequest(
      (headers) => _httpClient.delete(
        Uri.parse('${ApiConstants.baseUrl}/owner/listings/$listingId/photo'),
        headers: headers,
      ),
    );
    _decodeResponse(response);
  }

  Future<Listing> deleteListingPhoto(int listingId, int photoId) async {
    final response = await _authenticatedRequest(
      (headers) => _httpClient.delete(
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
      (headers) => _httpClient.put(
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
    String? query,
    String? neighborhood,
    double? minRent,
    double? maxRent,
    String? currency,
    int? bedrooms,
    int? bedroomsMin,
    String bedroomsMode = 'exact',
    String? propertyType,
    String sort = 'recent',
  }) async {
    final queryParameters = <String, String>{
      'page': '$page',
      'per_page': '15',
      'sort': sort,
      if (query?.trim().isNotEmpty == true) 'q': query!.trim(),
      if (neighborhood?.trim().isNotEmpty == true) 'quartier': neighborhood!.trim(),
      if (minRent != null) 'loyer_min': minRent.toString(),
      if (maxRent != null) 'loyer_max': maxRent.toString(),
      if (currency != null) 'currency': currency,
      if (bedrooms != null && bedroomsMode == 'exact') 'chambres': '$bedrooms',
      if (bedroomsMin != null || (bedrooms != null && bedroomsMode == 'minimum'))
        'bedrooms_min': '${bedroomsMin ?? bedrooms}',
      if (bedrooms != null && bedroomsMode == 'minimum') 'bedrooms_mode': 'minimum',
      if (propertyType?.isNotEmpty == true) 'property_type': propertyType!,
    };
    final uri = Uri.parse(
      '${ApiConstants.baseUrl}/annonces',
    ).replace(queryParameters: queryParameters);
    final response = await _authenticatedRequest(
      (headers) => _httpClient.get(uri, headers: headers),
    );
    return _decodeResponse(response);
  }

  Future<Map<String, dynamic>> publicSuggestions(String query) async {
    final normalized = query.trim();
    if (normalized.length == 1) {
      return const {
        'neighborhoods': [],
        'property_types': [],
        'listings': [],
        'popular_searches': [],
      };
    }
    final uri = Uri.parse('${ApiConstants.baseUrl}/annonces/suggestions')
        .replace(queryParameters: normalized.isEmpty ? null : {'q': normalized});
    final response = await _authenticatedRequest(
      (headers) => _httpClient.get(uri, headers: headers),
    );
    final decoded = _decodeResponse(response);
    final data = decoded['data'];
    if (data is! Map) throw const FormatException('Suggestions invalides.');
    return Map<String, dynamic>.from(data);
  }

  Future<Listing> publicGetById(int id) async {
    final response = await _authenticatedRequest(
      (headers) => _httpClient.get(
        Uri.parse('${ApiConstants.baseUrl}/annonces/$id'),
        headers: headers,
      ),
    );
    final decoded = _decodeResponse(response);
    return Listing.fromJson(decoded['data'] as Map<String, dynamic>);
  }

  Future<ListingFavoritesPage> favorites({
    int page = 1,
    int perPage = 20,
    String sort = 'recent',
    String? availabilityStatus,
  }) async {
    final query = <String, String>{
      'page': '$page',
      'per_page': '$perPage',
      'sort': sort,
      'availability_status': ?availabilityStatus,
    };
    final uri = Uri.parse('${ApiConstants.baseUrl}/me/favoris').replace(
      queryParameters: query,
    );
    final response = await _authenticatedRequest(
      (headers) => _httpClient.get(uri, headers: headers),
    );
    final decoded = _decodeResponse(response);
    final data = decoded['data'] as List<dynamic>? ?? const [];
    final pagination = decoded['pagination'] is Map
        ? Map<String, dynamic>.from(decoded['pagination'] as Map)
        : <String, dynamic>{};
    final filterCounts = pagination['filter_counts'] is Map
        ? Map<String, dynamic>.from(pagination['filter_counts'] as Map)
        : <String, dynamic>{};
    return ListingFavoritesPage(
      items: data
          .map((item) => Listing.fromJson(Map<String, dynamic>.from(item as Map)))
          .toList(growable: false),
      currentPage: (pagination['current_page'] as num?)?.toInt() ?? page,
      lastPage: (pagination['last_page'] as num?)?.toInt() ?? page,
      total: (pagination['total'] as num?)?.toInt() ?? data.length,
      hasMore: pagination['has_more'] as bool? ?? false,
      availableCount: (filterCounts['available'] as num?)?.toInt() ?? 0,
      rentedCount: (filterCounts['rented'] as num?)?.toInt() ?? 0,
      favoriteIds: ((pagination['favorite_ids'] as List<dynamic>?) ?? data
              .map((item) => (item as Map)['id'])
              .toList())
          .whereType<num>()
          .map((id) => id.toInt())
          .toSet(),
      allCount: (filterCounts['all'] as num?)?.toInt() ?? (pagination['total'] as num?)?.toInt() ?? data.length,
    );
  }

  Future<bool> addFavorite(int listingId) async {
    final uri = Uri.parse('${ApiConstants.baseUrl}/me/favoris/$listingId');
    final response = await _authenticatedRequest(
      (headers) => _httpClient.put(uri, headers: headers),
    );
    final decoded = _decodeResponse(response);
    final data = decoded['data'];
    return data is Map && data['created'] == true;
  }

  Future<void> removeFavorite(int listingId) async {
    final uri = Uri.parse('${ApiConstants.baseUrl}/me/favoris/$listingId');
    final response = await _authenticatedRequest(
      (headers) => _httpClient.delete(uri, headers: headers),
    );
    _decodeResponse(response);
  }

  Future<int> clearFavorites() async {
    final uri = Uri.parse('${ApiConstants.baseUrl}/me/favoris');
    final response = await _authenticatedRequest(
      (headers) => _httpClient.delete(uri, headers: headers),
    );
    final decoded = _decodeResponse(response);
    final data = decoded['data'];
    return data is Map ? (data['deleted_count'] as num?)?.toInt() ?? 0 : 0;
  }

  Future<http.Response> _authenticatedRequest(
    Future<http.Response> Function(Map<String, String> headers) request, {
    bool json = true,
  }) async {
    final timeout = const Duration(seconds: ApiConstants.receiveTimeout);
    var response = await request(await _headers(json: json)).timeout(timeout);

    if (response.statusCode == 401) {
      final refreshed = await _refreshAuthentication();
      if (refreshed) {
        response = await request(await _headers(json: json)).timeout(timeout);
        if (response.statusCode == 401) {
          await _handleUnauthorized();
        }
      }
    }

    return response;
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

class ListingFavoritesPage {
  const ListingFavoritesPage({
    required this.items,
    required this.currentPage,
    required this.lastPage,
    required this.total,
    required this.hasMore,
    this.availableCount = 0,
    this.rentedCount = 0,
    this.allCount = 0,
    this.favoriteIds = const {},
  });

  final List<Listing> items;
  final int currentPage;
  final int lastPage;
  final int total;
  final bool hasMore;
  final int availableCount;
  final int rentedCount;
  final int allCount;
  final Set<int> favoriteIds;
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
      favoritedAt: favoritedAt,
      isUnavailable: isUnavailable,
      createdAt: createdAt,
      updatedAt: updatedAt,
      favoritesCount: favoritesCount,
      visitsCount: visitsCount,
      photoUrls: photoUrls,
      propertyType: propertyType,
    );
  }
}
