import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:logefacile/features/listings/data/listing_api.dart';

void main() {
  test('owner listing requests use the injected HTTP client and auth header', () async {
    late http.Request request;
    final client = MockClient((incoming) async {
      request = incoming;
      return http.Response(
        jsonEncode({'success': true, 'data': []}),
        200,
        headers: {'content-type': 'application/json'},
      );
    });
    final api = ListingApi(
      client: client,
      authorizationHeaderProvider: () async => 'Bearer owner-token',
    );

    await api.list();

    expect(request.method, 'GET');
    expect(request.url.path, '/api/v1/owner/listings');
    expect(request.headers['authorization'], 'Bearer owner-token');
  });

  test(
    'all listing favorite operations use package http and authenticated headers',
    () async {
      final requests = <http.Request>[];
      final client = MockClient((request) async {
        requests.add(request);
        return http.Response(
          jsonEncode({'success': true, 'data': []}),
          200,
          headers: {'content-type': 'application/json'},
        );
      });
      final api = ListingApi(
        client: client,
        authorizationHeaderProvider: () async => 'Bearer test-token',
      );

      await api.favorites();
      await api.addFavorite(12);
      await api.removeFavorite(12);

      expect(
        requests.map((request) => '${request.method} ${request.url.path}').toList(),
        [
          'GET /api/v1/me/favoris',
          'PUT /api/v1/me/favoris/12',
          'DELETE /api/v1/me/favoris/12',
        ],
      );
      expect(
        requests.every(
          (request) => request.headers['authorization'] == 'Bearer test-token',
        ),
        isTrue,
      );
    },
  );
}
