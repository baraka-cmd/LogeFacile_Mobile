import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logefacile/features/listings/data/listing_api.dart';

void main() {
  test(
    'all listing favorite operations use the authenticated API client',
    () async {
      final adapter = _FavoritesApiAdapter();
      final dio = Dio(BaseOptions(baseUrl: 'https://api.example.test/api/v1'))
        ..httpClientAdapter = adapter
        ..interceptors.add(
          InterceptorsWrapper(
            onRequest: (options, handler) {
              options.headers['Authorization'] = 'Bearer test-token';
              handler.next(options);
            },
          ),
        );
      final api = ListingApi(dio: dio);

      await api.favorites();
      await api.addFavorite(12);
      await api.removeFavorite(12);

      expect(
        adapter.requests
            .map((request) => '${request.method} ${request.path}')
            .toList(),
        ['GET /me/favoris', 'PUT /me/favoris/12', 'DELETE /me/favoris/12'],
      );
      expect(
        adapter.requests.every(
          (request) => request.headers['Authorization'] == 'Bearer test-token',
        ),
        isTrue,
      );
    },
  );
}

class _FavoritesApiAdapter implements HttpClientAdapter {
  final requests = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    return ResponseBody.fromString(
      jsonEncode({'success': true, 'data': []}),
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}
