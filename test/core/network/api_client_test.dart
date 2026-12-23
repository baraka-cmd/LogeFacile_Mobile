import 'package:flutter_test/flutter_test.dart';
import 'package:logefacile/core/constants/api_constants.dart';
import 'package:logefacile/core/network/api_client.dart';
import 'package:logefacile/features/admin/data/sources/admin_notification_api.dart';
import 'package:logefacile/features/admin/data/sources/admin_user_api.dart';

void main() {
  test('initializes and reuses Dio for admin user and notification APIs', () {
    final client = ApiClient();

    client.init();
    final dio = client.dio;
    client.init();

    expect(client.dio.options.baseUrl, ApiConstants.baseUrl);
    expect(identical(client.dio, dio), isTrue);
    expect(() => AdminUserApi(), returnsNormally);
    expect(() => AdminNotificationApi(), returnsNormally);
  });
}
