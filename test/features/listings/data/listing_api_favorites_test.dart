import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:logefacile/features/listings/data/listing_api.dart';

void main() {
  test(
    'listing favorites use the shared authenticated HTTP transport',
    () async {
      final requests = <String>[];
      final api = ListingApi(
        authenticatedHttpRequest: (method, uri) async {
          requests.add('$method ${uri.path}');
          return http.Response(
            jsonEncode({'success': true, 'data': []}),
            200,
            headers: {'content-type': 'application/json'},
          );
        },
      );

      await api.favorites();
      await api.addFavorite(12);
      await api.removeFavorite(12);

      expect(
        requests.map((request) => request.split(' ').first).toList(),
        ['GET', 'PUT', 'DELETE'],
      );
      expect(requests[0], endsWith('/me/favoris'));
      expect(requests[1], endsWith('/me/favoris/12'));
      expect(requests[2], endsWith('/me/favoris/12'));
    },
  );
}
