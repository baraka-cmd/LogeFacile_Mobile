import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logefacile/features/legal/data/sources/legal_api.dart';

void main() {
  group('LegalApi.getDocumentByType', () {
    test(
      'loads both profile documents from the public documents list',
      () async {
        final adapter = _LegalApiAdapter(
          (_) => _jsonResponse({
            'success': true,
            'data': [
              {
                'id': 13,
                'title': 'Conditions',
                'slug': 'conditions',
                'type': 'terms_conditions',
                'content': 'Conditions publiées',
              },
              {
                'id': 14,
                'title': 'Confidentialité',
                'slug': 'confidentialite',
                'type': 'privacy_policy',
                'content': 'Données protégées',
              },
            ],
          }, 200),
        );
        final dio = Dio(BaseOptions(baseUrl: 'https://api.example.test/api/v1'))
          ..httpClientAdapter = adapter;
        final api = LegalApi(dio: dio);

        final terms = await api.getDocumentByType('terms_conditions');
        final privacy = await api.getDocumentByType('privacy_policy');

        expect(terms?.id, 13);
        expect(terms?.content, 'Conditions publiées');
        expect(privacy?.id, 14);
        expect(privacy?.content, 'Données protégées');
        expect(adapter.requestPaths, ['/legal/documents', '/legal/documents']);
      },
    );
  });
}

ResponseBody _jsonResponse(Map<String, dynamic> body, int statusCode) {
  return ResponseBody.fromString(
    jsonEncode(body),
    statusCode,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );
}

class _LegalApiAdapter implements HttpClientAdapter {
  _LegalApiAdapter(this.respond);

  final ResponseBody Function(RequestOptions request) respond;
  final requestPaths = <String>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requestPaths.add(options.path);
    return respond(options);
  }

  @override
  void close({bool force = false}) {}
}
