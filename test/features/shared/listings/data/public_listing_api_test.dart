import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:logefacile/features/shared/listings/data/listing_api.dart';

void main() {
  test('public catalogue sends national location and currency filters via http', () async {
    final requests = <http.Request>[];
    final client = MockClient((request) async {
      requests.add(request);
      final data = request.url.path.endsWith('/categories')
          ? [
              {
                'id': 0,
                'slug': 'all',
                'name': 'Tous',
                'icon': 'home_work',
                'listings_count': 24,
              },
            ]
          : [];
      return http.Response(
        jsonEncode({'success': true, 'data': data}),
        200,
        headers: {'content-type': 'application/json'},
      );
    });
    final api = ListingApi(
      client: client,
      authorizationHeaderProvider: () async => null,
    );

    await api.publicList(
      page: 1,
      perPage: 6,
      query: 'Goma',
      neighborhood: 'Himbi',
      province: 'Nord-Kivu',
      city: 'Goma',
      territory: 'Nyiragongo',
      commune: 'Goma',
      minRent: 80,
      maxRent: 200,
      currency: 'CDF',
      bedrooms: 2,
      propertyType: 'apartment',
      sort: 'rent_asc',
    );
    final categories = await api.publicCategories();

    final query = requests.first.url.queryParameters;
    expect(requests.first.url.path, '/api/v1/annonces');
    expect(query['per_page'], '6');
    expect(query['q'], 'Goma');
    expect(query['province'], 'Nord-Kivu');
    expect(query['ville'], 'Goma');
    expect(query['territoire'], 'Nyiragongo');
    expect(query['commune'], 'Goma');
    expect(query['quartier'], 'Himbi');
    expect(query['loyer_min'], '80.0');
    expect(query['loyer_max'], '200.0');
    expect(query['currency'], 'CDF');
    expect(query['chambres'], '2');
    expect(query['property_type'], 'apartment');
    expect(categories.single['slug'], 'all');
  });
}
