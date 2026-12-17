import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logefacile/core/network/api_client.dart';
import 'package:logefacile/features/orders/data/models/order_model.dart';
import 'package:logefacile/features/orders/domain/entities/order.dart';
import 'package:logefacile/features/orders/domain/repositories/order_repository.dart';
import 'package:logefacile/features/orders/presentation/pages/order_detail_screen.dart';
import 'package:logefacile/features/orders/presentation/providers/order_provider.dart';
import 'package:provider/provider.dart';

void main() {
  test(
    'keeps shipment tracking and delivery costs scoped to the seller group',
    () {
      final order = OrderModel.fromJson({
        'id': 42,
        'order_number': 'CMD-42',
        'status': 'shipped',
        'total': 14000,
        'created_at': '2026-11-22T10:00:00Z',
        'items': [
          {
            'id': 11,
            'product_id': 101,
            'product_name': 'Lampe',
            'product_sku': 'LAMP-101',
            'unit_price': 12000,
            'quantity': 1,
            'seller_id': 44,
            'seller_status': 'shipped',
            'seller': {
              'id': 8,
              'shop_name': 'Maison Lumière',
              'shop_slug': 'maison-lumiere',
            },
          },
        ],
        'shipments': [
          {
            'id': 9,
            'fulfillment_type': 'seller',
            'seller_id': 44,
            'seller': {
              'id': 8,
              'shop_name': 'Maison Lumière',
              'shop_slug': 'maison-lumiere',
            },
            'item_ids': [11],
            'shipping_method': 'standard',
            'shipping_fee': 2000,
            'status': 'shipped',
            'carrier': 'local_courier',
            'tracking_number': 'TRACK12345',
            'tracking_url': 'https://carrier.example/TRACK12345',
            'shipped_at': '2026-11-22T12:00:00Z',
          },
        ],
      });

      final group = order.sellerGroups.single;
      final shipment = group.shipments.single;

      expect(group.label, 'Maison Lumière');
      expect(group.statusLabel, 'Expédiée');
      expect(group.shippingFee, 2000);
      expect(shipment.itemIds, [11]);
      expect(shipment.trackingNumber, 'TRACK12345');
      expect(shipment.trackingUrl, 'https://carrier.example/TRACK12345');
    },
  );

  test('keeps old orders valid when they do not have shipment records', () {
    final order = OrderModel.fromJson({
      'id': 43,
      'order_number': 'CMD-43',
      'total': 5000,
      'created_at': '2026-11-22T10:00:00Z',
      'items': [
        {
          'id': 12,
          'product_id': 102,
          'product_name': 'Produit ShopPro',
          'product_sku': 'SP-102',
          'unit_price': 5000,
          'quantity': 1,
          'seller_id': null,
        },
      ],
    });

    expect(order.shipments, isEmpty);
    expect(order.sellerGroups.single.shipments, isEmpty);
  });

  test(
    'summarizes partial shipment progress without overstating order status',
    () {
      final order = OrderModel.fromJson({
        'id': 45,
        'order_number': 'CMD-45',
        'status': 'shipped',
        'total': 17000,
        'created_at': '2026-11-22T10:00:00Z',
        'items': [
          {
            'id': 13,
            'product_id': 103,
            'product_name': 'Produit expédié',
            'product_sku': 'SP-103',
            'unit_price': 9000,
            'seller_id': 44,
            'seller_status': 'shipped',
          },
          {
            'id': 14,
            'product_id': 104,
            'product_name': 'Produit en préparation',
            'product_sku': 'SP-104',
            'unit_price': 8000,
            'seller_id': 45,
            'seller_status': 'preparing',
          },
        ],
        'shipments': [
          {
            'id': 33,
            'fulfillment_type': 'seller',
            'seller_id': 44,
            'item_ids': [13],
            'shipping_fee': 0,
            'status': 'in_transit',
          },
          {
            'id': 34,
            'fulfillment_type': 'seller',
            'seller_id': 45,
            'item_ids': [14],
            'shipping_fee': 0,
            'status': 'preparing',
          },
        ],
      });

      expect(order.displayStatus, 'partially_shipped');
      expect(
        order.shipmentProgressLabel,
        'Expédition partielle : 1/2 colis expédiés',
      );
    },
  );

  test(
    'keeps partially delivered orders active until all shipment statuses settle',
    () {
      final order = OrderModel.fromJson({
        'id': 46,
        'order_number': 'CMD-46',
        'status': 'delivered',
        'total': 5000,
        'created_at': '2026-11-22T10:00:00Z',
        'shipments': [
          {
            'id': 35,
            'fulfillment_type': 'seller',
            'item_ids': [15],
            'shipping_fee': 0,
            'status': 'partially_delivered',
          },
        ],
      });

      expect(order.displayStatus, 'partially_delivered');
      expect(order.isActive, isTrue);
      expect(order.isDelivered, isFalse);
      expect(order.shipmentProgressLabel, 'Livraison partielle en cours');
    },
  );

  testWidgets('shows tracking details separately for each fulfillment group', (
    tester,
  ) async {
    final order = OrderModel.fromJson({
      'id': 44,
      'order_number': 'CMD-44',
      'status': 'shipped',
      'total': 31000,
      'shipping_method': 'standard',
      'created_at': '2026-11-22T10:00:00Z',
      'items': [
        {
          'id': 21,
          'product_id': 201,
          'product_name': 'Lampe',
          'product_sku': 'LAMP-201',
          'unit_price': 12000,
          'quantity': 1,
          'seller_id': 44,
          'seller_status': 'shipped',
          'seller': {
            'id': 8,
            'shop_name': 'Maison Lumière',
            'shop_slug': 'maison-lumiere',
          },
        },
        {
          'id': 22,
          'product_id': 202,
          'product_name': 'Produit ShopPro',
          'product_sku': 'SP-202',
          'unit_price': 15000,
          'quantity': 1,
          'seller_id': null,
        },
      ],
      'shipments': [
        {
          'id': 31,
          'fulfillment_type': 'seller',
          'seller_id': 44,
          'seller': {
            'id': 8,
            'shop_name': 'Maison Lumière',
            'shop_slug': 'maison-lumiere',
          },
          'item_ids': [21],
          'shipping_method': 'standard',
          'shipping_fee': 2000,
          'status': 'shipped',
          'carrier': 'local_courier',
          'tracking_number': 'STORETRACK123',
          'tracking_url': 'https://carrier.example/STORETRACK123',
          'shipped_at': '2026-11-22T12:00:00Z',
        },
        {
          'id': 32,
          'fulfillment_type': 'shoppro',
          'seller_id': null,
          'seller': null,
          'item_ids': [22],
          'shipping_method': 'standard',
          'shipping_fee': 2000,
          'status': 'pending',
        },
      ],
    });
    ApiClient().init();

    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) =>
            OrderProvider(orderRepository: _FakeOrderRepository(order)),
        child: MaterialApp(home: OrderDetailScreen(orderId: order.id)),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Colis Maison Lumière'), findsOneWidget);
    expect(find.text('Colis ShopPro'), findsOneWidget);
    expect(find.textContaining('Suivi : STORETRACK123'), findsOneWidget);
    expect(find.text('Suivre ce colis'), findsOneWidget);
    expect(find.text('Articles : Lampe'), findsOneWidget);
    expect(find.text('Articles : Produit ShopPro'), findsOneWidget);
    expect(find.text('Expédié le 22/11/2026'), findsOneWidget);
    expect(find.text('SUIVI DE COMMANDE'), findsNothing);
  });
}

class _FakeOrderRepository implements OrderRepository {
  final Order order;

  _FakeOrderRepository(this.order);

  @override
  Future<List<Order>> getOrders({String? status}) async => [order];

  @override
  Future<List<Order>> getCachedOrders() async => [order];

  @override
  Future<List<OrderTimelineEvent>> getOrderTimeline(int orderId) async => [
    OrderTimelineEvent(
      status: 'shipped',
      label: 'Statut global obsolète',
      date: DateTime(2026, 11, 22),
      isCurrent: true,
    ),
  ];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
