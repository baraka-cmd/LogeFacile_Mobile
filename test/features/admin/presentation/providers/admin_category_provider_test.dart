import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logefacile/features/admin/data/sources/admin_category_api.dart';
import 'package:logefacile/features/admin/presentation/providers/admin_category_provider.dart';

void main() {
  test('preserves product counts and image on load and refresh', () async {
    final api = _AdminCategoryApiFake([
      {
        'id': 1,
        'name': 'Maison',
        'slug': 'maison',
        'image': 'categories/maison.png',
        'products_count': 7,
        'total_products_count': 9,
      },
    ]);
    final provider = AdminCategoryProvider(api: api);

    await provider.loadCategories();

    expect(provider.categories.single.image, 'categories/maison.png');
    expect(provider.categories.single.productsCount, 7);
    expect(provider.categories.single.effectiveProductsCount, 7);

    api.categories = [
      {
        'id': 1,
        'name': 'Maison',
        'slug': 'maison',
        'image': 'categories/maison-updated.png',
        'products_count': null,
        'total_products_count': 12,
      },
    ];
    await provider.refreshCategories();

    expect(provider.categories.single.image, 'categories/maison-updated.png');
    expect(provider.categories.single.effectiveProductsCount, 12);
  });
}

class _AdminCategoryApiFake extends AdminCategoryApi {
  _AdminCategoryApiFake(this.categories) : super(dio: Dio());

  List<Map<String, dynamic>> categories;

  @override
  Future<Map<String, dynamic>> getCategories({int perPage = 100}) async {
    return {'data': categories};
  }
}
