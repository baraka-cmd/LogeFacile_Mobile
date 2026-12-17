import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logefacile/features/cart/domain/entities/cart.dart';
import 'package:logefacile/features/cart/domain/entities/cart_item.dart';
import 'package:logefacile/features/cart/presentation/widgets/cart_summary.dart';
import 'package:logefacile/features/orders/domain/entities/shipping_method_quote.dart';
import 'package:logefacile/features/products/domain/entities/seller_summary.dart';

void main() {
  testWidgets(
    'does not present a global shipping fee as final for multiple stores',
    (tester) async {
      final cart = Cart(
        items: [
          CartItem(
            id: 1,
            productId: 101,
            name: 'Lampe',
            sku: 'LAMP-101',
            unitPrice: 12000,
            seller: const SellerSummary(
              id: 17,
              shopName: 'Maison Lumière',
              shopSlug: 'maison-lumiere',
            ),
            sellerIdentityKnown: true,
          ),
          const CartItem(
            id: 2,
            productId: 102,
            name: 'Produit ShopPro',
            sku: 'SP-102',
            unitPrice: 5000,
            sellerIdentityKnown: true,
          ),
        ],
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: CartSummary(cart: cart)),
        ),
      );

      expect(find.text('Livraison'), findsOneWidget);
      expect(find.text('À confirmer'), findsOneWidget);
      expect(find.text('TOTAL HORS LIVRAISON'), findsOneWidget);
      expect(find.text('Gratuite'), findsNothing);
    },
  );

  testWidgets('checkout does not treat the local cart estimate as final', (
    tester,
  ) async {
    final cart = Cart(
      items: [
        const CartItem(
          id: 1,
          productId: 101,
          name: 'Lampe',
          sku: 'LAMP-101',
          unitPrice: 12000,
          sellerIdentityKnown: true,
        ),
      ],
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: CartSummary(cart: cart, requireServerQuote: true)),
      ),
    );

    expect(find.text('TOTAL APRÈS DEVIS'), findsOneWidget);
    expect(find.text('À calculer'), findsOneWidget);
    expect(find.text('12 000 FCFA'), findsNothing);
  });

  testWidgets('checkout uses the server quote as its only final total', (
    tester,
  ) async {
    final cart = Cart(
      items: [
        CartItem(
          id: 1,
          productId: 101,
          name: 'Lampe',
          sku: 'LAMP-101',
          unitPrice: 12000,
          seller: const SellerSummary(
            id: 17,
            shopName: 'Maison Lumière',
            shopSlug: 'maison-lumiere',
          ),
          sellerIdentityKnown: true,
        ),
        const CartItem(
          id: 2,
          productId: 102,
          name: 'Produit ShopPro',
          sku: 'SP-102',
          unitPrice: 5000,
          sellerIdentityKnown: true,
        ),
      ],
    );
    const quote = ShippingMethodQuote(
      id: 1,
      code: 'standard',
      name: 'Livraison Standard',
      minDeliveryDays: 3,
      maxDeliveryDays: 7,
      subtotal: 17000,
      shippingFee: 4000,
      total: 21000,
      quoteToken: 'quote-token',
      pricingNote: 'Tarif de base.',
      groups: [
        ShippingQuoteGroup(
          label: 'Maison Lumière',
          itemsCount: 1,
          subtotal: 12000,
          shippingFee: 2000,
        ),
        ShippingQuoteGroup(
          label: 'ShopPro',
          itemsCount: 1,
          subtotal: 5000,
          shippingFee: 2000,
        ),
      ],
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CartSummary(
            cart: cart,
            shippingQuote: quote,
            requireServerQuote: true,
          ),
        ),
      ),
    );

    expect(find.text('21 000 FCFA'), findsOneWidget);
    expect(find.text('Colis Maison Lumière'), findsOneWidget);
    expect(find.text('Colis ShopPro'), findsOneWidget);
    expect(find.text('TOTAL HORS LIVRAISON'), findsNothing);
  });
}
