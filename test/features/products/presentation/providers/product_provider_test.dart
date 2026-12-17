import 'package:flutter_test/flutter_test.dart';
import 'package:logefacile/features/products/data/models/product_model.dart';
import 'package:logefacile/features/products/domain/entities/product.dart';
import 'package:logefacile/features/products/domain/repositories/product_repository.dart';
import 'package:logefacile/features/products/presentation/providers/product_provider.dart';

void main() {
  test(
    'loads product details from the repository when a list does not contain it',
    () async {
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
      });
      final repository = _ProductRepositoryStub(product);
      final provider = ProductProvider(productRepository: repository);
      addTearDown(provider.dispose);

      final result = await provider.getProductDetails(product.id);

      expect(result.id, product.id);
      expect(repository.requestedProductId, product.id);
    },
  );
}

class _ProductRepositoryStub implements ProductRepository {
  _ProductRepositoryStub(this.product);

  final Product product;
  int? requestedProductId;

  @override
  Future<Product> getProductDetails(int id) async {
    requestedProductId = id;
    return product;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
