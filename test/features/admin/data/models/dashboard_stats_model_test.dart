import 'package:flutter_test/flutter_test.dart';
import 'package:logefacile/features/admin/data/models/dashboard_stats_model.dart';

void main() {
  group('DashboardStatsModel.fromJson', () {
    test('parses aggregate numbers returned as strings by the API', () {
      final stats = DashboardStatsModel.fromJson({
        'total_revenue': '125000.50',
        'total_orders': '12',
        'average_order_value': '10416.708',
        'orders_by_status': {'pending': '3', 'delivered': 9},
      });

      expect(stats.totalRevenue, 125000.5);
      expect(stats.totalOrders, 12);
      expect(stats.averageOrderValue, 10416.708);
      expect(stats.ordersByStatus, {'pending': 3, 'delivered': 9});
    });
  });
}
