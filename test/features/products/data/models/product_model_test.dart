import 'package:flutter_test/flutter_test.dart';
import 'package:logefacile/features/products/data/models/product_model.dart';

void main() {
  group('ProductModel seller contract', () {
    test('parses the public seller included with a marketplace product', () {
      final product = ProductModel.fromJson({
        'id': 42,
        'name': 'Lampe',
        'slug': 'lampe',
        'price': 12000,
        'current_price': 12000,
        'stock': 3,
        'is_in_stock': true,
        'stock_status': 'in_stock',
        'sku': 'LAMP-42',
        'seller': {
          'id': 7,
          'shop_name': 'Maison Lumière',
          'shop_slug': 'maison-lumiere',
          'logo_url': 'https://example.test/logo.png',
          'is_verified': true,
          'average_rating': 4.7,
          'reviews_count': 18,
        },
      });

      expect(product.seller?.id, 7);
      expect(product.seller?.shopName, 'Maison Lumière');
      expect(product.seller?.shopSlug, 'maison-lumiere');
      expect(product.seller?.isVerified, isTrue);
      expect(product.seller?.averageRating, 4.7);
    });

    test('keeps legacy platform products without a seller', () {
      final product = ProductModel.fromJson({
        'id': 43,
        'name': 'Produit ShopPro',
        'slug': 'produit-shoppro',
        'price': 5000,
        'current_price': 5000,
        'stock': 2,
        'is_in_stock': true,
        'stock_status': 'in_stock',
        'sku': 'SP-43',
      });

      expect(product.seller, isNull);
    });
  });
}
