import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:logefacile/features/locataire/owners/data/sources/public_owner_api.dart';

void main() {
  test('loads unique owners and their individually grouped listings', () async {
    final paths = <String>[];
    final client = MockClient((request) async {
      paths.add(request.url.path);
      final response = request.url.path.endsWith('/proprietaires')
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
      return http.Response(
        jsonEncode(response),
        200,
        headers: {'content-type': 'application/json'},
      );
    });
    final api = PublicOwnerApi(client: client);

    final page = await api.list();
    final details = await api.getById(8);

    expect(page.owners, hasLength(1));
    expect(page.owners.single.name, 'Jean Kambale');
    expect(page.owners.single.listingsCount, 2);
    expect(page.hasMore, isTrue);
    expect(details.owner.id, 8);
    expect(details.listings.map((listing) => listing.id), [31, 32]);
    expect(details.hasMore, isFalse);
    expect(paths, [
      '/api/v1/proprietaires',
      '/api/v1/proprietaires/8',
    ]);
  });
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
