import 'package:flutter_test/flutter_test.dart';
import 'package:logefacile/features/orders/domain/entities/order_item.dart';
import 'package:logefacile/features/orders/domain/entities/order_item_return_request.dart';

void main() {
  test(
    'pending and approved return quantities reserve only requested units',
    () {
      final item = OrderItem(
        id: 1,
        productId: 10,
        productName: 'Produit',
        productSku: 'SKU-10',
        unitPrice: 1000,
        quantity: 3,
        itemStatus: 'delivered',
        returnRequests: const [
          OrderItemReturnRequest(
            id: 1,
            orderItemId: 1,
            quantity: 1,
            reason: 'Défectueux',
            status: 'requested',
          ),
          OrderItemReturnRequest(
            id: 2,
            orderItemId: 1,
            quantity: 1,
            reason: 'Mauvaise taille',
            status: 'rejected',
          ),
        ],
      );

      expect(item.returnableQuantity, 2);
      expect(item.canReturn, isTrue);
    },
  );

  test('server return eligibility overrides local status inference', () {
    final item = OrderItem(
      id: 2,
      productId: 11,
      productName: 'Produit livré',
      productSku: 'SKU-11',
      unitPrice: 1000,
      quantity: 1,
      itemStatus: 'delivered',
      canReturnValue: false,
      returnableQuantityValue: 1,
    );

    expect(item.canReturn, isFalse);
  });

  test('shows a refund only on the order item that records it', () {
    final item = OrderItem(
      id: 3,
      productId: 12,
      productName: 'Produit remboursé',
      productSku: 'SKU-12',
      unitPrice: 3000,
      quantity: 1,
      isRefunded: true,
      refundAmount: 2500,
    );

    expect(item.refundDisplayLabel, 'Remboursement indiqué : 2 500 FCFA');
  });
}
