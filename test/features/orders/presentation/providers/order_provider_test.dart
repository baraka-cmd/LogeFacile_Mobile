import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:logefacile/features/orders/data/models/order_model.dart';
import 'package:logefacile/features/orders/domain/entities/order.dart';
import 'package:logefacile/features/orders/domain/repositories/order_repository.dart';
import 'package:logefacile/features/orders/presentation/providers/order_provider.dart';

void main() {
  test('shows cached orders while refreshing them from the API', () async {
    final cachedOrder = _order(1, 'CMD-CACHE');
    final latestOrder = _order(2, 'CMD-LATEST');
    final repository = _OrderRepositoryStub([cachedOrder]);
    final provider = OrderProvider(orderRepository: repository);
    addTearDown(provider.dispose);

    final loading = provider.loadOrders();
    await Future<void>.delayed(Duration.zero);

    expect(provider.orders.single.orderNumber, 'CMD-CACHE');
    expect(provider.isLoading, isFalse);
    expect(repository.refreshStarted, isTrue);

    repository.refresh.complete([latestOrder]);
    await loading;

    expect(provider.orders.single.orderNumber, 'CMD-LATEST');
    expect(provider.status, OrderStatus.loaded);
  });
}

Order _order(int id, String number) {
  return OrderModel.fromJson({
    'id': id,
    'order_number': number,
    'status': 'pending',
    'total': 5000,
    'created_at': '2026-11-22T10:00:00Z',
    'items': [],
  });
}

class _OrderRepositoryStub implements OrderRepository {
  _OrderRepositoryStub(this.cachedOrders);

  final List<Order> cachedOrders;
  final Completer<List<Order>> refresh = Completer<List<Order>>();
  bool refreshStarted = false;

  @override
  Future<List<Order>> getCachedOrders() async => cachedOrders;

  @override
  Future<List<Order>> getOrders({String? status}) {
    refreshStarted = true;
    return refresh.future;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
