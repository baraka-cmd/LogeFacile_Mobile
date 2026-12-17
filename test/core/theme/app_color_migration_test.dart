import 'package:flutter_test/flutter_test.dart';
import 'package:logefacile/core/constants/app_color_values.dart';
import 'package:logefacile/features/seller/data/models/seller_notification_model.dart';
import 'package:logefacile/features/seller/data/models/seller_payout_model.dart';
import 'package:logefacile/features/stock/domain/entities/stock.dart';

void main() {
  group('Legacy seller notification colors', () {
    test('derives color from notification type instead of API color', () {
      final notification = SellerNotificationModel.fromJson({
        'id': 'notification-1',
        'type': 'kyc_rejected',
        'color': '#00FF00',
        'title': 'Vérification refusée',
        'message': 'Votre document doit être corrigé.',
      });

      expect(notification.colorHex, AppColorValues.danger);
    });

    test('uses the shared accent for review notifications', () {
      final notification = SellerNotificationModel.fromJson({
        'id': 'notification-2',
        'type': 'new_review',
        'color': '#2563EB',
        'title': 'Nouvel avis',
        'message': 'Vous avez reçu un avis.',
      });

      expect(notification.colorHex, AppColorValues.accent);
    });
  });

  group('Legacy payout colors', () {
    test('derives color from payout status instead of API color', () {
      final payout = SellerPayoutModel.fromJson({
        'id': 1,
        'status': 'pending',
        'status_color': '#00FF00',
      });

      expect(payout.statusColorHex, AppColorValues.accent);
    });

    test('keeps real payout failures in the destructive color', () {
      final payout = SellerPayoutModel.fromJson({
        'id': 2,
        'status': 'failed',
        'status_color': '#2563EB',
      });

      expect(payout.statusColorHex, AppColorValues.danger);
    });
  });

  group('Stock status colors', () {
    Stock makeStock({
      required int availableQuantity,
      int minQuantity = 5,
    }) {
      return Stock(
        id: 1,
        productId: 1,
        productName: 'Article de test',
        productSku: 'TEST-001',
        warehouseId: 1,
        warehouseName: 'Dépôt',
        quantity: availableQuantity,
        availableQuantity: availableQuantity,
        minQuantity: minQuantity,
      );
    }

    test('uses danger only for out-of-stock state', () {
      expect(makeStock(availableQuantity: 0).statusColor, AppColorValues.danger);
    });

    test('uses accent for low stock and neutral for available stock', () {
      expect(makeStock(availableQuantity: 2).statusColor, AppColorValues.accent);
      expect(makeStock(availableQuantity: 20).statusColor, AppColorValues.textSecondary);
    });
  });
}
