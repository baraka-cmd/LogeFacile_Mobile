import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:logefacile/features/products/data/models/product_model.dart';
import 'package:logefacile/features/products/domain/entities/product.dart';
import 'package:logefacile/features/products/domain/entities/seller_summary.dart';
import 'package:logefacile/routes/app_routes.dart';
import 'package:logefacile/routes/route_generator.dart';
import 'package:logefacile/features/stores/presentation/pages/store_detail_screen.dart';
import 'package:logefacile/features/stores/presentation/pages/stores_screen.dart';
import 'package:logefacile/features/stores/domain/entities/store_page.dart';
import 'package:logefacile/features/stores/domain/repositories/store_repository.dart';
import 'package:logefacile/features/stores/presentation/providers/store_provider.dart';

void main() {
  group('StoreProvider', () {
    test(
      'appends store pages without duplicates and stops at the last page',
      () async {
        final repository = FakeStoreRepository(
          pages: {
            1: StorePage(
              items: [_store(1), _store(2)],
              currentPage: 1,
              lastPage: 2,
              total: 3,
            ),
            2: StorePage(
              items: [_store(2), _store(3)],
              currentPage: 2,
              lastPage: 2,
              total: 3,
            ),
          },
        );
        final provider = StoreProvider(repository: repository);
        addTearDown(provider.dispose);

        await provider.loadStores();
        await provider.loadMoreStores();
        await provider.loadMoreStores();

        expect(provider.stores.map((store) => store.id), [1, 2, 3]);
        expect(provider.hasMoreStores, isFalse);
        expect(repository.requestedPages, [1, 2]);
      },
    );

    test('a new search replaces the previous store results', () async {
      final repository = FakeStoreRepository(
        pages: {
          1: StorePage(
            items: [_store(1)],
            currentPage: 1,
            lastPage: 1,
            total: 1,
          ),
        },
        searchResults: {
          'Mode': [
            StorePage(
              items: [_store(4)],
              currentPage: 1,
              lastPage: 1,
              total: 1,
            ),
          ],
        },
      );

      final provider = StoreProvider(repository: repository);
      addTearDown(provider.dispose);

      await provider.loadStores();
      await provider.loadStores(query: 'Mode', refresh: true);

      expect(provider.stores.map((store) => store.id), [4]);
      expect(repository.lastQuery, 'Mode');
    });

    test('store and product routes accept marketplace arguments', () {
      final directoryRoute = RouteGenerator.generate(
        const RouteSettings(name: AppRoutes.stores),
      );
      final storeRoute = RouteGenerator.generate(
        const RouteSettings(
          name: AppRoutes.storeDetail,
          arguments: {'slug': 'boutique-1'},
        ),
      );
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
      final productRoute = RouteGenerator.generate(
        RouteSettings(
          name: AppRoutes.productDetail,
          arguments: {'product_id': product.id, 'product': product},
        ),
      );

      expect(directoryRoute, isNotNull);
      expect(storeRoute, isNotNull);
      expect(productRoute, isNotNull);
    });

    testWidgets('stores screen renders the directory results', (tester) async {
      final provider = StoreProvider(
        repository: FakeStoreRepository(
          pages: {
            1: StorePage(
              items: [_store(1)],
              currentPage: 1,
              lastPage: 1,
              total: 1,
            ),
          },
        ),
      );
      addTearDown(provider.dispose);

      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: provider,
          child: const MaterialApp(home: StoresScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Boutique 1'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('store detail renders its catalog and seller profile', (
      tester,
    ) async {
      final provider = StoreProvider(
        repository: FakeStoreRepository(
          pages: const {},
          products: [
            ProductModel.fromJson({
              'id': 42,
              'name': 'Lampe',
              'slug': 'lampe',
              'price': 12000,
              'current_price': 12000,
              'stock': 3,
              'is_in_stock': true,
              'stock_status': 'in_stock',
              'sku': 'LAMP-42',
            }),
          ],
        ),
      );
      addTearDown(provider.dispose);

      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: provider,
          child: const MaterialApp(home: StoreDetailScreen(slug: 'boutique-1')),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Boutique 1'), findsWidgets);
      expect(find.text('Lampe'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}

SellerSummary _store(int id) =>
    SellerSummary(id: id, shopName: 'Boutique $id', shopSlug: 'boutique-$id');

class FakeStoreRepository implements StoreRepository {
  final Map<int, StorePage<SellerSummary>> pages;
  final Map<String, List<StorePage<SellerSummary>>> searchResults;
  final List<Product> products;
  final List<int> requestedPages = [];
  String? lastQuery;

  FakeStoreRepository({
    required this.pages,
    this.searchResults = const {},
    this.products = const [],
  });

  @override
  Future<StorePage<SellerSummary>> getStores({
    String? query,
    int page = 1,
    int perPage = 15,
  }) async {
    lastQuery = query;
    requestedPages.add(page);
    final results = searchResults[query];
    if (results != null) return results[page - 1];
    return pages[page] ??
        StorePage(items: const [], currentPage: page, lastPage: page, total: 0);
  }

  @override
  Future<SellerSummary> getStore(String slug) async => _store(1);

  @override
  Future<StorePage<Product>> getStoreProducts({
    required String slug,
    int page = 1,
    int perPage = 15,
  }) async => StorePage(
    items: page == 1 ? products : const [],
    currentPage: page,
    lastPage: page,
    total: products.length,
  );
}
