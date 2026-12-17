import 'package:dio/dio.dart';

import '../../../core/network/api_client.dart';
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
  PublicOwnerApi({Dio? dio}) : _dio = dio ?? ApiClient().dio;

  final Dio _dio;

  Future<PublicOwnerPage> list({int page = 1, String? query}) async {
    final response = await _dio.get(
      '/proprietaires',
      queryParameters: {
        'page': page,
        'per_page': 15,
        if (query != null && query.trim().isNotEmpty) 'q': query.trim(),
      },
    );
    final data = _map(response.data)['data'];
    final pagination = _map(response.data)['pagination'];
    if (data is! List) {
      throw const FormatException('Liste des propriétaires invalide.');
    }
    return PublicOwnerPage(
      owners: data
          .map((item) => _ownerFromJson(_map(item)))
          .toList(growable: false),
      currentPage: (_map(pagination)['current_page'] as num? ?? page).toInt(),
      hasMore: _map(pagination)['has_more'] as bool? ?? false,
    );
  }

  Future<PublicOwnerDetails> getById(int ownerId, {int page = 1}) async {
    final response = await _dio.get(
      '/proprietaires/$ownerId',
      queryParameters: {'page': page, 'per_page': 15},
    );
    final body = _map(response.data);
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
