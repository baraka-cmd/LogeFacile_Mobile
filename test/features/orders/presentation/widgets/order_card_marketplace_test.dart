import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logefacile/features/orders/data/models/order_model.dart';
import 'package:logefacile/features/orders/presentation/widgets/order_card.dart';

void main() {
  testWidgets('shows when a customer order is prepared by several stores', (
    tester,
  ) async {
    final order = OrderModel.fromJson({
      'id': 8,
      'order_number': 'CMD-8',
      'status': 'processing',
      'total': 17000,
      'created_at': '2026-11-20T10:00:00.000Z',
      'items': [
        _item(id: 1, productId: 101, sellerId: 17),
        _item(id: 2, productId: 102, sellerId: 23),
      ],
    });

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: OrderCard(order: order)),
      ),
    );

    expect(find.text('Préparée par 2 boutiques'), findsOneWidget);
  });

  testWidgets('shows partial shipment progress in order history', (tester) async {
    final order = OrderModel.fromJson({
      'id': 9,
      'order_number': 'CMD-9',
      'status': 'shipped',
      'total': 17000,
      'created_at': '2026-11-20T10:00:00.000Z',
      'items': [
        _item(id: 3, productId: 103, sellerId: 17),
        _item(id: 4, productId: 104, sellerId: 23),
      ],
      'shipments': [
        {
          'id': 31,
          'fulfillment_type': 'seller',
          'seller_id': 17,
          'item_ids': [3],
          'status': 'shipped',
        },
        {
          'id': 32,
          'fulfillment_type': 'seller',
          'seller_id': 23,
          'item_ids': [4],
          'status': 'preparing',
        },
      ],
    });

    await tester.pumpWidget(
      MaterialApp(home: Scaffold(body: OrderCard(order: order))),
    );

    expect(find.text('EXPÉDITION PARTIELLE'), findsOneWidget);
    expect(
      find.text('Expédition partielle : 1/2 colis expédiés'),
      findsOneWidget,
    );
  });
}

Map<String, dynamic> _item({
  required int id,
  required int productId,
  required int sellerId,
}) {
  return {
    'id': id,
    'product_id': productId,
    'product_name': 'Produit $productId',
    'product_sku': 'SKU-$productId',
    'unit_price': 8500,
    'seller_id': sellerId,
    'seller_status': 'to_accept',
  };
}
