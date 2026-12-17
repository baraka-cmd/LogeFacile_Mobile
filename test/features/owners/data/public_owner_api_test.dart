import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logefacile/features/owners/data/public_owner_api.dart';

void main() {
  test('loads unique owners and their individually grouped listings', () async {
    final adapter = _PublicOwnerApiAdapter();
    final dio = Dio(BaseOptions(baseUrl: 'https://api.example.test/api/v1'))
      ..httpClientAdapter = adapter;
    final api = PublicOwnerApi(dio: dio);

    final page = await api.list();
    final details = await api.getById(8);

    expect(page.owners, hasLength(1));
    expect(page.owners.single.name, 'Jean Kambale');
    expect(page.owners.single.listingsCount, 2);
    expect(page.hasMore, isTrue);
    expect(details.owner.id, 8);
    expect(details.listings.map((listing) => listing.id), [31, 32]);
    expect(details.hasMore, isFalse);
    expect(adapter.paths, ['/proprietaires', '/proprietaires/8']);
  });
}

class _PublicOwnerApiAdapter implements HttpClientAdapter {
  final paths = <String>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    paths.add(options.path);
    final response = options.path == '/proprietaires'
        ? {
            'data': [
              {
                'id': 8,
                'name': 'Jean Kambale',
                'city': 'Goma',
                'country': 'RDC',
                'listings_count': 2,
              },
            ],
            'pagination': {'current_page': 1, 'has_more': true},
          }
        : {
            'data': {
              'proprietaire': {
                'id': 8,
                'name': 'Jean Kambale',
                'listings_count': 2,
              },
              'annonces': [_listing(31), _listing(32)],
            },
            'pagination': {'current_page': 1, 'has_more': false},
          };
    return ResponseBody.fromString(
      jsonEncode(response),
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  Map<String, dynamic> _listing(int id) => {
    'id': id,
    'owner_id': 8,
    'title': 'Logement $id',
    'property_type': 'apartment',
    'neighborhood': 'Katindo',
    'monthly_rent': 180,
    'currency': 'USD',
    'bedrooms': 2,
    'description': 'Appartement disponible.',
    'status': 'published',
    'availability_status': 'available',
  };

  @override
  void close({bool force = false}) {}
}
