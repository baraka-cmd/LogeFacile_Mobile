import 'package:flutter_test/flutter_test.dart';
import 'package:logefacile/core/constants/api_constants.dart';
import 'package:logefacile/core/services/api_media_url_resolver.dart';

void main() {
  test('rebases API storage URLs onto the configured API host', () {
    final apiUri = Uri.parse(ApiConstants.baseUrl);
    final expected = apiUri
        .replace(path: '/storage/annonces/demo/cover.jpg')
        .toString();

    expect(
      ApiMediaUrlResolver.resolve(
        'http://127.0.0.1:8000/storage/annonces/demo/cover.jpg',
      ),
      expected,
    );
  });

  test('leaves externally hosted media unchanged', () {
    const url = 'https://cdn.example.test/property.jpg';

    expect(ApiMediaUrlResolver.resolve(url), url);
  });

  test('resolves relative storage paths against the configured API host', () {
    final apiUri = Uri.parse(ApiConstants.baseUrl);
    final expected = apiUri
        .replace(path: '/storage/avatars/user.jpg')
        .toString();

    expect(ApiMediaUrlResolver.resolve('avatars/user.jpg'), expected);
  });
}
