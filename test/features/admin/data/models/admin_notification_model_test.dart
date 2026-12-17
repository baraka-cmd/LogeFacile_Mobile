import 'package:flutter_test/flutter_test.dart';
import 'package:logefacile/features/admin/data/models/admin_notification_model.dart';

void main() {
  test('parses notification identifiers returned as numeric strings', () {
    final notification = AdminNotificationModel.fromJson({
      'id': '27',
      'title': 'Nouvelle commande',
      'body': 'Une commande a été reçue.',
      'target_id': '103',
    });

    expect(notification.id, 27);
    expect(notification.targetId, 103);
  });
}
