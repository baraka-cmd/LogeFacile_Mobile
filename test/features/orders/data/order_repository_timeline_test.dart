import 'package:flutter_test/flutter_test.dart';
import 'package:logefacile/features/orders/data/models/order_model.dart';
import 'package:logefacile/features/orders/data/repositories/order_repository_impl.dart';
import 'package:logefacile/features/orders/data/sources/order_api.dart';

void main() {
  test('does not invent timestamps for order timeline milestones', () async {
    final order = OrderModel.fromJson({
      'id': 52,
      'order_number': 'CMD-52',
      'status': 'shipped',
      'total': 5000,
      'created_at': '2026-11-22T10:00:00Z',
      'items': [
        {
          'id': 20,
          'product_id': 120,
          'product_name': 'Produit',
          'product_sku': 'SKU-120',
          'unit_price': 5000,
          'quantity': 1,
        },
      ],
    });
    final repository = OrderRepositoryImpl(api: _OrderApiStub(order));

    final timeline = await repository.getOrderTimeline(order.id);

    expect(timeline.first.date, order.createdAt);
    expect(
      timeline.singleWhere((event) => event.status == 'shipped').date,
      isNull,
    );
    expect(timeline.any((event) => event.date?.year == 2027), isFalse);
  });
}

class _OrderApiStub implements OrderApi {
  final OrderModel order;

  _OrderApiStub(this.order);

  @override
  Future<OrderModel> getOrderById(int id) async => order;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
