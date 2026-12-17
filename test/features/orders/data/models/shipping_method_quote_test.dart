import 'package:flutter_test/flutter_test.dart';
import 'package:logefacile/features/orders/domain/entities/shipping_method_quote.dart';

void main() {
  test('parses server totals and per-seller package fees', () {
    final quote = ShippingMethodQuote.fromJson({
      'id': 2,
      'code': 'express',
      'name': 'Livraison Express',
      'min_delivery_days': 1,
      'max_delivery_days': 2,
      'subtotal': 30000,
      'shipping_fee': 10000,
      'total': 40000,
      'quote_token': 'signed-quote',
      'pricing_note': 'Tarif de base par colis.',
      'groups': [
        {
          'label': 'Boutique Lumiere',
          'items_count': 1,
          'subtotal': 12000,
          'shipping_fee': 5000,
          'seller': {'shop_name': 'Boutique Lumiere'},
        },
        {
          'label': 'ShopPro',
          'items_count': 1,
          'subtotal': 18000,
          'shipping_fee': 5000,
          'seller': null,
        },
      ],
    });

    expect(quote.total, 40000);
    expect(quote.groups, hasLength(2));
    expect(quote.groups.first.label, 'Boutique Lumiere');
    expect(quote.groups.last.label, 'ShopPro');
    expect(
      quote.groups.fold<double>(0, (sum, group) => sum + group.shippingFee),
      quote.shippingFee,
    );
    expect(quote.quoteToken, 'signed-quote');
  });
}
