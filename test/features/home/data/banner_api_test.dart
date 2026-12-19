import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:logefacile/features/home/data/models/banner_model.dart';
import 'package:logefacile/features/home/data/sources/banner_api.dart';

void main() {
  test('banner end date remains visible for the whole calendar day', () {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final banner = BannerModel(
      id: 1,
      title: 'Information du jour',
      position: 'home_top',
      isActive: true,
      startDate: today,
      endDate: today,
    );

    expect(banner.isValid, isTrue);
  });

  test('admin banner page sends filters and parses pagination metadata', () async {
    late http.Request request;
    final client = MockClient((incoming) async {
      request = incoming;
      return http.Response(
        jsonEncode({
          'success': true,
          'data': [
            {
              'id': 8,
              'title': 'Information propriétaire',
              'image_url': 'https://example.test/owner.webp',
              'position': 'home_top',
              'audience': 'owner',
              'is_active': true,
              'sort_order': 3,
              'target': {'type': 'none'},
            },
          ],
          'pagination': {
            'total': 31,
            'current_page': 2,
            'last_page': 3,
          },
        }),
        200,
        headers: {'content-type': 'application/json'},
      );
    });
    final api = BannerApi(
      client: client,
      authorizationHeaderProvider: () async => 'Bearer test-token',
    );

    final page = await api.getAdminBannersPage(
      page: 2,
      perPage: 15,
      position: 'home_top',
      audience: 'owner',
      status: 'active',
    );

    expect(request.url.path, '/api/v1/admin/banners');
    expect(request.url.queryParameters, {
      'page': '2',
      'per_page': '15',
      'position': 'home_top',
      'audience': 'owner',
      'status': 'active',
    });
    expect((page['items'] as List).single.audience, 'owner');
    expect(page['current_page'], 2);
    expect(page['last_page'], 3);
    expect(page['total'], 31);
  });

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
    expect(request.url.queryParameters, {'position': 'home'});
    expect(banners.single.audience, 'tenant');
  });
}
