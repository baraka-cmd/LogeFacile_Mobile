import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logefacile/features/shared/legal/data/sources/legal_api.dart';

void main() {
  group('LegalApi.getDocumentByType', () {
    test(
      'loads both profile documents from the public documents list',
      () async {
        final requestPaths = <String>[];
        final client = MockClient((request) async {
          requestPaths.add(request.url.path);
          return http.Response(
            jsonEncode({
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
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        });
        final api = LegalApi(
          client: client,
          baseUrl: 'https://api.example.test/api/v1',
        );

        final terms = await api.getDocumentByType('terms_conditions');
        final privacy = await api.getDocumentByType('privacy_policy');

        expect(terms?.id, 13);
        expect(terms?.content, 'Conditions publiées');
        expect(privacy?.id, 14);
        expect(privacy?.content, 'Données protégées');
        expect(requestPaths, ['/api/v1/legal/documents', '/api/v1/legal/documents']);
      },
    );
  });
}

