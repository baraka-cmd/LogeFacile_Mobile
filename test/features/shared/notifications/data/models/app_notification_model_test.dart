import 'package:flutter_test/flutter_test.dart';
import 'package:logefacile/features/shared/notifications/data/models/app_notification_model.dart';

void main() {
  test('server notification identity survives local caching', () {
    final notification = AppNotificationModel.fromJson({
      'id': 42,
      'title': 'Colis expédié',
      'body': 'Votre colis est en route.',
      'created_at': '2026-11-22T10:00:00Z',
      'is_server_notification': true,
    });

    final restored = AppNotificationModel.fromJson(notification.toJson());

    expect(notification.isServerNotification, isTrue);
    expect(restored.isServerNotification, isTrue);
  });
}
