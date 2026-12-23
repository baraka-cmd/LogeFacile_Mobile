import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:logefacile/features/shared/home/data/sources/banner_api.dart';

void main() {
  test('tenant home requests only active home placements for its audience', () async {
    late http.Request request;
    final client = MockClient((incoming) async {
      request = incoming;
      return http.Response(
        jsonEncode({
          'success': true,
          'data': [
            {
              'id': 4,
              'title': 'Campagne locataire',
              'image_url': 'https://example.test/banner.webp',
              'position': 'home_top',
              'audience': 'tenant',
              'target': {'type': 'none'},
            },
          ],
        }),
        200,
        headers: {'content-type': 'application/json'},
      );
    });
    final api = BannerApi(
      client: client,
      authorizationHeaderProvider: () async => null,
    );

    final banners = await api.getBanners(
      position: 'home',
      audience: 'tenant',
    );

    expect(request.url.path, '/api/v1/banners');
    expect(request.url.queryParameters, {
      'audience': 'tenant',
      'position': 'home',
    });
    expect(banners.single.audience, 'tenant');
  });
}
