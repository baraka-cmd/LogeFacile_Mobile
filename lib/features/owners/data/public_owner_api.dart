import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../core/constants/api_constants.dart';
import '../../../core/services/api_media_url_resolver.dart';
import '../../listings/domain/entities/listing.dart';
import '../domain/entities/public_owner.dart';

class PublicOwnerPage {
  const PublicOwnerPage({
    required this.owners,
    required this.currentPage,
    required this.hasMore,
  });

  final List<PublicOwner> owners;
  final int currentPage;
  final bool hasMore;
}

class PublicOwnerDetails {
  const PublicOwnerDetails({
    required this.owner,
    required this.listings,
    required this.currentPage,
    required this.hasMore,
  });

  final PublicOwner owner;
  final List<Listing> listings;
  final int currentPage;
  final bool hasMore;
}

class PublicOwnerApi {
  PublicOwnerApi({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  Future<PublicOwnerPage> list({int page = 1, String? query}) async {
    final uri = Uri.parse(
      '${ApiConstants.baseUrl}/proprietaires',
    ).replace(
      queryParameters: {
        'page': '$page',
        'per_page': '15',
        if (query != null && query.trim().isNotEmpty) 'q': query.trim(),
      },
    );
    final response = await _client.get(uri, headers: _headers());
    final body = _decode(response);
    final data = body['data'];
    final pagination = _map(body['pagination']);
    if (data is! List) {
      throw const FormatException('Liste des propriétaires invalide.');
    }
    return PublicOwnerPage(
      owners: data
          .map((item) => _ownerFromJson(_map(item)))
          .toList(growable: false),
      currentPage: (pagination['current_page'] as num? ?? page).toInt(),
      hasMore: pagination['has_more'] as bool? ?? false,
    );
  }

  Future<PublicOwnerDetails> getById(int ownerId, {int page = 1}) async {
    final uri = Uri.parse(
      '${ApiConstants.baseUrl}/proprietaires/$ownerId',
    ).replace(
      queryParameters: {'page': '$page', 'per_page': '15'},
    );
    final response = await _client.get(uri, headers: _headers());
    final body = _decode(response);
    final data = _map(body['data']);
    final listings = data['annonces'];
    final pagination = _map(body['pagination']);
    if (listings is! List) {
      throw const FormatException('Logements du propriétaire invalides.');
    }
    return PublicOwnerDetails(
      owner: _ownerFromJson(_map(data['proprietaire'])),
      listings: listings
          .map((item) => Listing.fromJson(_map(item)))
          .toList(growable: false),
      currentPage: (pagination['current_page'] as num? ?? page).toInt(),
      hasMore: pagination['has_more'] as bool? ?? false,
    );
  }

  Map<String, String> _headers() => const {'Accept': 'application/json'};

  Map<String, dynamic> _decode(http.Response response) {
    final decoded = jsonDecode(response.body);
    if (decoded is! Map) {
      throw const FormatException('Réponse des propriétaires invalide.');
    }
    final body = Map<String, dynamic>.from(decoded);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(
        body['message']?.toString() ??
            'Impossible de récupérer les propriétaires.',
      );
    }
    return body;
  }

  Map<String, dynamic> _map(dynamic value) {
    if (value is Map<String, dynamic>) return value;
    if (value is Map) return Map<String, dynamic>.from(value);
    throw const FormatException('Réponse des propriétaires invalide.');
  }

  PublicOwner _ownerFromJson(Map<String, dynamic> json) {
    return PublicOwner.fromJson({
      ...json,
      'avatar_url': ApiMediaUrlResolver.resolve(json['avatar_url']?.toString()),
    });
  }
}
