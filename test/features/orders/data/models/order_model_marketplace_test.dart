import 'package:flutter_test/flutter_test.dart';
import 'package:logefacile/features/orders/data/models/order_item_model.dart';
import 'package:logefacile/features/orders/data/models/order_model.dart';

void main() {
  group('Marketplace order parsing', () {
    test(
      'groups items by seller and preserves each seller workflow status',
      () {
        final order = OrderModel.fromJson({
          'id': 8,
          'order_number': 'CMD-8',
          'status': 'shipped',
          'total': 44000,
          'created_at': '2026-11-20T10:00:00.000Z',
          'items': [
            _orderItem(
              id: 1,
              productId: 101,
              sellerId: 17,
              sellerStatus: 'to_accept',
              price: 12000,
            ),
            _orderItem(
              id: 2,
              productId: 102,
              sellerId: 17,
              sellerStatus: 'preparing',
              price: 7000,
            ),
            _orderItem(
              id: 3,
              productId: 103,
              sellerId: 23,
              sellerStatus: 'shipped',
              price: 20000,
              seller: {
                'id': 52,
                'shop_name': 'Atelier Nord',
                'shop_slug': 'atelier-nord',
                'is_verified': true,
              },
            ),
            _orderItem(
              id: 4,
              productId: 104,
              sellerId: null,
              sellerStatus: null,
              price: 5000,
            ),
          ],
        });

        expect(order.sellerGroups, hasLength(3));
        expect(order.sellerGroups[0].sellerId, 17);
        expect(order.sellerGroups[0].items, hasLength(2));
        expect(order.sellerGroups[0].label, 'Boutique partenaire');
        expect(order.sellerGroups[0].statusLabel, 'Préparation en cours');
        expect(order.sellerGroups[1].label, 'Atelier Nord');
        expect(order.sellerGroups[1].statusLabel, 'Expédiée');
        expect(order.sellerGroups[2].label, 'ShopPro');
        expect(order.sellerGroups[2].statusLabel, 'Pris en charge par ShopPro');
        expect(order.hasMultipleSellerGroups, isTrue);
        expect(order.hasUnresolvedSellerIdentity, isFalse);
      },
    );

    test('keeps old locally saved order items unresolved', () {
      final order = OrderModel.fromJson({
        'id': 9,
        'order_number': 'CMD-9',
        'total': 12000,
        'created_at': '2026-11-20T10:00:00.000Z',
        'items': [
          _orderItem(
            id: 1,
            productId: 101,
            price: 12000,
            includeSellerId: false,
          ),
        ],
      });

      expect(order.sellerGroups.single.label, 'Vendeur à confirmer');
      expect(order.hasUnresolvedSellerIdentity, isTrue);
    });

    test('shows the public store name returned with an order item', () {
      final order = OrderModel.fromJson({
        'id': 10,
        'order_number': 'CMD-10',
        'total': 12000,
        'created_at': '2026-11-20T10:00:00.000Z',
        'items': [
          _orderItem(
            id: 1,
            productId: 101,
            sellerId: 17,
            price: 12000,
            seller: {
              'id': 52,
              'shop_name': 'Boutique Lumiere',
              'shop_slug': 'boutique-lumiere',
            },
          ),
        ],
      });

      expect(order.sellerGroups.single.label, 'Boutique Lumiere');
    });

    test('parses explicit item ownership and per-seller shipment details', () {
      final order = OrderModel.fromJson({
        'id': 11,
        'order_number': 'CMD-11',
        'total': 17000,
        'created_at': '2026-11-20T10:00:00.000Z',
        'items': [
          {
            ..._orderItem(
              id: 1,
              productId: 101,
              sellerId: 17,
              sellerStatus: 'shipped',
              price: 12000,
              seller: {
                'id': 52,
                'shop_name': 'Boutique Lumiere',
                'shop_slug': 'boutique-lumiere',
              },
            ),
            'seller_identity_known': true,
            'order_shipment_id': 4,
          },
          {
            ..._orderItem(id: 2, productId: 102, sellerId: null, price: 5000),
            'seller_identity_known': true,
          },
        ],
        'shipments': [
          {
            'id': 4,
            'fulfillment_type': 'seller',
            'seller_id': 17,
            'seller': {
              'id': 52,
              'shop_name': 'Boutique Lumiere',
              'shop_slug': 'boutique-lumiere',
            },
            'item_ids': [1],
            'status': 'in_transit',
            'tracking_number': 'TRACK-4',
          },
        ],
      });

      expect(order.items.first.sellerIdentityKnown, isTrue);
      expect(order.items.first.seller?.shopName, 'Boutique Lumiere');
      expect(order.items.last.sellerIdentityKnown, isTrue);
      expect(order.items.last.sellerId, isNull);
      expect(order.shipments.single.label, 'Colis Boutique Lumiere');
      expect(order.shipments.single.itemIds, [1]);
      expect(order.shipments.single.trackingNumber, 'TRACK-4');
    });

    test('parses variant and seller workflow timestamps', () {
      final item = OrderItemModel.fromJson(
        _orderItem(
          id: 1,
          productId: 101,
          sellerId: 17,
          sellerStatus: 'shipped',
          variantId: 41,
          acceptedAt: '2026-11-20T11:00:00.000Z',
          shippedAt: '2026-11-21T11:00:00.000Z',
          price: 12000,
        ),
      );

      expect(item.productVariantId, 41);
      expect(item.sellerAcceptedAt, DateTime.parse('2026-11-20T11:00:00.000Z'));
      expect(item.sellerShippedAt, DateTime.parse('2026-11-21T11:00:00.000Z'));
      expect(item.sellerStatusLabel, 'Expédiée');
    });
  });
}

Map<String, dynamic> _orderItem({
  required int id,
  required int productId,
  int? sellerId,
  String? sellerStatus,
  int? variantId,
  String? acceptedAt,
  String? shippedAt,
  required double price,
  Map<String, dynamic>? seller,
  bool includeSellerId = true,
}) {
  return {
    'id': id,
    'product_id': productId,
    'product_name': 'Produit $productId',
    'product_sku': 'SKU-$productId',
    'unit_price': price,
    'quantity': 1,
    if (includeSellerId) 'seller_id': sellerId,
    if (sellerStatus != null) 'seller_status': sellerStatus,
    if (variantId != null) 'product_variant_id': variantId,
    if (acceptedAt != null) 'seller_accepted_at': acceptedAt,
    if (shippedAt != null) 'seller_shipped_at': shippedAt,
    if (seller != null) 'seller': seller,
    'item_status': 'pending',
  };
}
