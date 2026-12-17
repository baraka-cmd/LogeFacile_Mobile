import 'package:flutter_test/flutter_test.dart';
import 'package:logefacile/features/favorites/data/models/favorite_model.dart';
import 'package:logefacile/features/favorites/domain/entities/favorite.dart';
import 'package:logefacile/features/products/domain/entities/seller_summary.dart';

void main() {
  const seller = SellerSummary(
    id: 17,
    shopName: 'Maison Lumière',
    shopSlug: 'maison-lumiere',
  );

  test('preserves seller attribution in a saved favorite', () {
    final favorite = FavoriteModel.fromEntity(
      Favorite(
        id: 1,
        productId: 101,
        productName: 'Lampe',
        productSku: 'LAMP-101',
        productPrice: 12000,
        addedAt: DateTime.utc(2026),
        seller: seller,
        sellerIdentityKnown: true,
      ),
    );

    final restored = FavoriteModel.fromJson(favorite.toJson());

    expect(restored.seller?.shopSlug, 'maison-lumiere');
    expect(restored.sellerIdentityKnown, isTrue);
  });

  test('does not label a legacy favorite as ShopPro', () {
    final favorite = FavoriteModel.fromJson({
      'id': 1,
      'product_id': 101,
      'product_name': 'Lampe',
      'product_sku': 'LAMP-101',
      'product_price': 12000,
      'added_at': '2026-01-01T00:00:00.000Z',
    });

    expect(favorite.seller, isNull);
    expect(favorite.sellerIdentityKnown, isFalse);
  });
}
