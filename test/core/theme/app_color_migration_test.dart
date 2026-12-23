import 'package:flutter_test/flutter_test.dart';
import 'package:logefacile/core/constants/app_color_values.dart';
import 'package:logefacile/features/shared/notifications/domain/entities/app_notification.dart';
import 'package:logefacile/features/shared/support/domain/entities/support_ticket.dart';

void main() {
  group('LogeFacile status colors', () {
    test('a reopened support ticket stays neutral', () {
      const ticket = SupportTicket(
        id: 1,
        ticketNumber: 'SUP-1',
        userId: 1,
        subject: 'Question',
        description: 'Besoin d’aide',
        status: 'reopened',
      );

      expect(ticket.statusColorHex, AppColorValues.textSecondary);
    });

    test('a price alert uses the brand accent', () {
      final notification = AppNotification(
        id: 1,
        title: 'Alerte de prix',
        body: 'Le prix a changé.',
        type: AppNotification.typePriceAlert,
        createdAt: DateTime(2026, 1, 1),
      );

      expect(notification.typeColorHex, AppColorValues.accent);
    });
  });
}
