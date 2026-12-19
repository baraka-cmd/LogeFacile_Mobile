import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../../../core/constants/api_constants.dart';
import '../../../core/services/token_service.dart';

class ListingReviewsApi {
  ListingReviewsApi({
    http.Client? client,
    TokenService? tokenService,
    String? baseUrl,
  }) : _client = client ?? http.Client(),
       _tokens = tokenService ?? TokenService(),
       _baseUrl = baseUrl ?? ApiConstants.baseUrl;

  final http.Client _client;
  final TokenService _tokens;
  final String _baseUrl;

  Future<Map<String, dynamic>> getListingReviews(
    int listingId, {
    int page = 1,
    int? rating,
    bool withPhotos = false,
    String sortBy = 'recent',
  }) async {
    final uri = Uri.parse('$_baseUrl/annonces/$listingId/reviews').replace(
      queryParameters: {
        'page': '$page',
        'per_page': '10',
        'sort_by': sortBy,
        if (rating != null) 'rating': '$rating',
        if (withPhotos) 'with_photos': '1',
      },
    );
    return _decode(await _client.get(uri, headers: await _headers()));
  }

  Future<Map<String, dynamic>> reportReview(
    int reviewId, {
    required String reason,
    String? details,
  }) async => _decode(
    await _client.post(
      Uri.parse('$_baseUrl/listing-reviews/$reviewId/reports'),
      headers: await _headers(),
      body: jsonEncode({
        'reason': reason,
        if (details?.trim().isNotEmpty == true) 'details': details!.trim(),
      }),
    ),
  );

  Future<Map<String, dynamic>> eligibility(int listingId) async {
    final response = await _client.get(
      Uri.parse('$_baseUrl/me/annonces/$listingId/reviews/eligibility'),
      headers: await _headers(),
    );
    return _decode(response);
  }

  Future<Map<String, dynamic>> submitReview(
    int listingId, {
    required int rating,
    required String content,
    String? title,
    Map<String, int> optionalRatings = const {},
    List<String> imagePaths = const [],
  }) async {
    final request = http.MultipartRequest(
      'POST',
      Uri.parse('$_baseUrl/me/annonces/$listingId/reviews'),
    );
    request.headers.addAll(await _headers(includeContentType: false));
    request.fields['rating'] = '$rating';
    request.fields['content'] = content;
    if (title?.trim().isNotEmpty == true) {
      request.fields['title'] = title!.trim();
    }
    request.fields.addAll({
      for (final entry in optionalRatings.entries)
        if (entry.value > 0) entry.key: '${entry.value}',
    });
    for (final path in imagePaths.take(5)) {
      request.files.add(await http.MultipartFile.fromPath('images[]', path));
    }

    final streamed = await request.send();
    return _decode(await http.Response.fromStream(streamed));
  }

  Future<Map<String, dynamic>> ownerSummary() async => _decode(
    await _client.get(
      Uri.parse('$_baseUrl/owner/reviews/summary'),
      headers: await _headers(),
    ),
  );

  Future<Map<String, dynamic>> ownerListings({int page = 1}) async => _decode(
    await _client.get(
      Uri.parse('$_baseUrl/owner/reviews/listings').replace(
        queryParameters: {'page': '$page', 'per_page': '20'},
      ),
      headers: await _headers(),
    ),
  );

  Future<Map<String, dynamic>> ownerReviews({
    int? listingId,
    int page = 1,
    int? rating,
    int? minRating,
    int? maxRating,
    bool? hasResponse,
    bool withPhotos = false,
    String? search,
  }) async {
    final uri = Uri.parse('$_baseUrl/owner/reviews').replace(
      queryParameters: {
        'page': '$page',
        'per_page': '15',
        if (listingId != null) 'listing_id': '$listingId',
        if (rating != null) 'rating': '$rating',
        if (minRating != null) 'rating_min': '$minRating',
        if (maxRating != null) 'rating_max': '$maxRating',
        if (hasResponse != null) 'has_response': hasResponse ? '1' : '0',
        if (withPhotos) 'with_photos': 'true',
        if (search?.trim().isNotEmpty == true) 'search': search!.trim(),
      },
    );
    return _decode(await _client.get(uri, headers: await _headers()));
  }

  Future<Map<String, dynamic>> ownerReviewDetail(int reviewId) async =>
      _decode(
        await _client.get(
          Uri.parse('$_baseUrl/owner/reviews/$reviewId'),
          headers: await _headers(),
        ),
      );

  Future<Map<String, dynamic>> reportOwnerReview(
    int reviewId, {
    required String reason,
    String? details,
  }) async => _decode(
    await _client.post(
      Uri.parse('$_baseUrl/owner/reviews/$reviewId/reports'),
      headers: await _headers(),
      body: jsonEncode({
        'reason': reason,
        if (details?.trim().isNotEmpty == true) 'details': details!.trim(),
      }),
    ),
  );

  Future<void> respond(int reviewId, String content) async {
    _decode(
      await _client.post(
        Uri.parse('$_baseUrl/owner/reviews/$reviewId/response'),
        headers: await _headers(),
        body: jsonEncode({'content': content}),
      ),
    );
  }

  Future<Map<String, String>> _headers({bool includeContentType = true}) async {
    final headers = <String, String>{'Accept': 'application/json'};
    if (includeContentType) headers['Content-Type'] = 'application/json';
    final authorization = await _tokens.getAuthorizationHeader();
    if (authorization != null) headers['Authorization'] = authorization;
    return headers;
  }

  Map<String, dynamic> _decode(http.Response response) {
    final dynamic decoded;
    try {
      decoded = jsonDecode(response.body);
    } on FormatException {
      throw const HttpException('Réponse invalide du serveur.');
    }
    if (decoded is! Map<String, dynamic>) {
      throw const HttpException('Réponse invalide du serveur.');
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      final errors = decoded['errors'];
      if (errors is Map && errors.isNotEmpty) {
        final first = errors.values.first;
        if (first is List && first.isNotEmpty) {
          throw HttpException(first.first.toString());
        }
      }
      throw HttpException(
        decoded['message']?.toString() ?? 'Erreur du serveur.',
      );
    }
    return decoded;
  }
}
