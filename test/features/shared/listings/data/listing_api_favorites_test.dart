import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:logefacile/features/shared/listings/data/listing_api.dart';

void main() {
  test('favorite endpoints use package:http and Sanctum authorization', () async {
    final requests = <http.Request>[];
    final client = MockClient((request) async {
      requests.add(request);
      final body = request.method == 'DELETE' && request.url.path.endsWith('/favoris')
          ? {'success': true, 'data': {'deleted_count': 2}}
          : request.method == 'PUT'
          ? {'success': true, 'data': {'created': true}}
          : {
              'success': true,
              'data': [],
              'pagination': {
                'current_page': 1,
                'last_page': 1,
                'total': 0,
                'has_more': false,
                'filter_counts': {'all': 3, 'available': 2, 'rented': 1},
                'favorite_ids': [12, 13, 14],
              },
            };
      return http.Response(jsonEncode(body), 200);
    });
    final api = ListingApi(
      httpClient: client,
      authorizationHeaderProvider: () async => 'Bearer test-token',
    );

    final page = await api.favorites(
      sort: 'rent_asc',
      availabilityStatus: 'available',
    );
    expect(await api.addFavorite(12), isTrue);
    await api.removeFavorite(12);
    final deleted = await api.clearFavorites();

    expect(page.items, isEmpty);
    expect(page.allCount, 3);
    expect(page.availableCount, 2);
    expect(page.rentedCount, 1);
    expect(page.favoriteIds, {12, 13, 14});
    expect(requests.first.url.queryParameters['sort'], 'rent_asc');
    expect(requests.first.url.queryParameters['availability_status'], 'available');
    expect(deleted, 2);
    expect(
      requests.map((request) => '${request.method} ${request.url.path}').toList(),
      [
        'GET /api/v1/me/favoris',
        'PUT /api/v1/me/favoris/12',
        'DELETE /api/v1/me/favoris/12',
        'DELETE /api/v1/me/favoris',
      ],
    );
    expect(
      requests.every(
        (request) => request.headers['Authorization'] == 'Bearer test-token',
      ),
      isTrue,
    );
    expect(
      requests.every(
        (request) =>
            request.headers['Accept'] == 'application/json' &&
            request.headers['Content-Type'] == 'application/json',
      ),
      isTrue,
    );
    client.close();
  });

  test('HTTP favorite request retries once after shared token refresh', () async {
    var tokenReads = 0;
    var requestCount = 0;
    var refreshCount = 0;
    final client = MockClient((request) async {
      requestCount++;
      if (requestCount == 1) {
        expect(request.headers['Authorization'], 'Bearer expired-token');
        return http.Response(jsonEncode({'message': 'Unauthenticated.'}), 401);
      }
      expect(request.headers['Authorization'], 'Bearer refreshed-token');
      return http.Response(
        jsonEncode({
          'success': true,
          'data': [],
          'pagination': {
            'current_page': 1,
            'last_page': 1,
            'total': 0,
            'has_more': false,
          },
        }),
        200,
      );
    });
    final api = ListingApi(
      httpClient: client,
      authorizationHeaderProvider: () async {
        tokenReads++;
        return tokenReads == 1 ? 'Bearer expired-token' : 'Bearer refreshed-token';
      },
      refreshAuthentication: () async {
        refreshCount++;
        return true;
      },
    );

    await api.favorites();

    expect(requestCount, 2);
    expect(refreshCount, 1);
    client.close();
  });

  test('existing owner listing requests keep shared token refresh behavior', () async {
    final requests = <http.Request>[];
    var tokenReads = 0;
    var refreshCount = 0;
    final client = MockClient((request) async {
      requests.add(request);
      if (requests.length == 1) {
        return http.Response(
          jsonEncode({'message': 'Unauthenticated.'}),
          401,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }
      return http.Response(
        jsonEncode({'success': true, 'data': [], 'pagination': {}}),
        200,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
    });
    final api = ListingApi(
      httpClient: client,
      authorizationHeaderProvider: () async {
        tokenReads++;
        return tokenReads == 1 ? 'Bearer expired-token' : 'Bearer refreshed-token';
      },
      refreshAuthentication: () async {
        refreshCount++;
        return true;
      },
    );

    await api.list();

    expect(requests, hasLength(2));
    expect(requests.first.url.path, '/api/v1/owner/listings');
    expect(requests.first.headers['Authorization'], 'Bearer expired-token');
    expect(requests.last.headers['Authorization'], 'Bearer refreshed-token');
    expect(refreshCount, 1);
    client.close();
  });

  test('a second 401 after refresh clears the invalid session', () async {
    var refreshCount = 0;
    var unauthorizedCount = 0;
    final client = MockClient(
      (_) async => http.Response(
        jsonEncode({'message': 'Unauthenticated.'}),
        401,
        headers: {'content-type': 'application/json; charset=utf-8'},
      ),
    );
    final api = ListingApi(
      httpClient: client,
      authorizationHeaderProvider: () async => 'Bearer invalid-token',
      refreshAuthentication: () async {
        refreshCount++;
        return true;
      },
      handleUnauthorized: () async {
        unauthorizedCount++;
      },
    );

    await expectLater(
      api.favorites(),
      throwsA(isA<ListingApiException>()),
    );

    expect(refreshCount, 1);
    expect(unauthorizedCount, 1);
    client.close();
  });

  test('favorite API surfaces Laravel HTTP errors without false success', () async {
    final client = MockClient(
      (_) async => http.Response.bytes(
        utf8.encode(
          jsonEncode({
            'message': 'Cette annonce n’est pas accessible aux favoris.',
          }),
        ),
        422,
        headers: {'content-type': 'application/json; charset=utf-8'},
      ),
    );
    final api = ListingApi(
      httpClient: client,
      authorizationHeaderProvider: () async => 'Bearer test-token',
    );

    await expectLater(
      api.addFavorite(99),
      throwsA(
        isA<ListingApiException>().having(
          (error) => error.statusCode,
          'statusCode',
          422,
        ),
      ),
    );
    client.close();
  });
}
