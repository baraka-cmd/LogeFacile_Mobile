import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:logefacile/features/listings/data/listing_api.dart';

void main() {
  test('favorite operations use http and send the authenticated token', () async {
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
      httpClient: client,
      authorizationHeaderProvider: () async => 'Bearer test-token',
    );

    await api.favorites();
    await api.addFavorite(12);
    await api.removeFavorite(12);
    await api.clearFavorites();

    expect(
      requests.map((request) => request.method).toList(),
      ['GET', 'PUT', 'DELETE', 'DELETE'],
    );
    expect(
      requests.map((request) => request.url.path.split('/').skipWhile((part) => part != 'me').join('/')).toList(),
      [
        'me/favoris',
        'me/favoris/12',
        'me/favoris/12',
        'me/favoris',
      ],
    );
    expect(
      requests.every(
        (request) => request.headers['Authorization'] == 'Bearer test-token',
      ),
      isTrue,
    );
  });

  test('favorite API surfaces authorization and validation failures', () async {
    final client = MockClient((_) async => http.Response(
      jsonEncode({
        'success': false,
        'message': 'Accès refusé.',
      }),
      403,
      headers: {'content-type': 'application/json'},
    ));
    final api = ListingApi(
      httpClient: client,
      authorizationHeaderProvider: () async => 'Bearer test-token',
    );

    await expectLater(
      api.favorites(),
      throwsA(
        isA<ListingApiException>()
            .having((error) => error.statusCode, 'statusCode', 403)
            .having((error) => error.message, 'message', 'Accès refusé.'),
      ),
    );
  });
}
