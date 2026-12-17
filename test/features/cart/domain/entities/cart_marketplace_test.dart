import 'package:flutter_test/flutter_test.dart';
import 'package:logefacile/features/cart/data/models/cart_item_model.dart';
import 'package:logefacile/features/cart/data/models/cart_model.dart';
import 'package:logefacile/features/cart/domain/entities/cart.dart';
import 'package:logefacile/features/cart/domain/entities/cart_item.dart';
import 'package:logefacile/features/products/domain/entities/seller_summary.dart';

void main() {
  const seller = SellerSummary(
    id: 17,
    shopName: 'Maison Lumière',
    shopSlug: 'maison-lumiere',
    isVerified: true,
  );

  group('Marketplace cart', () {
    test('groups active items by store and keeps ShopPro distinct', () {
      final cart = Cart(
        items: [
          _item(id: 1, productId: 101, price: 12000, seller: seller),
          _item(id: 2, productId: 102, price: 3000, seller: seller),
          _item(id: 3, productId: 103, price: 5000, sellerKnown: true),
        ],
      );

      expect(cart.sellerGroups, hasLength(2));
      expect(cart.sellerGroups[0].label, 'Maison Lumière');
      expect(cart.sellerGroups[0].subtotal, 15000);
      expect(cart.sellerGroups[1].label, 'ShopPro');
      expect(cart.sellerGroups[1].subtotal, 5000);
      expect(cart.requiresShippingQuote, isTrue);
      expect(cart.effectiveShippingFee, 0);
      expect(cart.formattedShippingFee, 'À confirmer');
      expect(cart.total, cart.subtotal);
    });

    test('keeps seller identity unresolved for old saved cart items', () {
      final cart = CartModel.fromJson({
        'items': [
          {
            'id': 1,
            'product_id': 101,
            'name': 'Ancien article',
            'sku': 'OLD-1',
            'unit_price': 12000,
            'quantity': 1,
          },
        ],
      });

      expect(cart.items.single.sellerIdentityKnown, isFalse);
      expect(cart.sellerGroups.single.label, 'Vendeur à confirmer');
      expect(cart.requiresShippingQuote, isTrue);
    });

    test('preserves seller metadata through the cart entity JSON path', () {
      final cart = Cart(
        items: [_item(id: 1, productId: 101, price: 12000, seller: seller)],
      );

      final restored = Cart.fromJson(cart.toJson());

      expect(restored.sellerGroups.single.label, 'Maison Lumière');
      expect(restored.sellerGroups.single.seller?.shopSlug, 'maison-lumiere');
    });

    test('round-trips seller and variant identifiers in local cart data', () {
      final item = CartItemModel(
        id: 1,
        productId: 101,
        name: 'Lampe',
        sku: 'LAMP-101',
        unitPrice: 12000,
        variantId: 41,
        seller: seller,
        sellerIdentityKnown: true,
      );

      final restored = CartItemModel.fromJson(item.toJson());

      expect(restored.variantId, 41);
      expect(restored.seller?.shopSlug, 'maison-lumiere');
      expect(restored.sellerIdentityKnown, isTrue);
      expect(
        restored.hasSameVariantAs(
          CartItem(
            id: 2,
            productId: 101,
            name: 'Lampe',
            sku: 'LAMP-101',
            unitPrice: 12000,
            variantId: 42,
          ),
        ),
        isFalse,
      );
      expect(
        restored.hasSameVariantAs(
          CartItem(
            id: 3,
            productId: 101,
            name: 'Lampe',
            sku: 'LAMP-101',
            unitPrice: 12000,
            variantId: 41,
          ),
        ),
        isTrue,
      );
    });
  });
}

CartItem _item({
  required int id,
  required int productId,
  required double price,
  SellerSummary? seller,
  bool sellerKnown = true,
}) {
  return CartItem(
    id: id,
    productId: productId,
    name: 'Article $productId',
    sku: 'SKU-$productId',
    unitPrice: price,
    stock: 10,
    seller: seller,
    sellerIdentityKnown: sellerKnown,
  );
}
