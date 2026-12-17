import 'package:flutter_test/flutter_test.dart';

import 'package:logefacile/features/admin/data/models/sales_report_model.dart';

void main() {
  test('preserves the report currency in formatting and CSV export', () {
    final report = SalesReportModel.fromJson({
      'currency': 'USD',
      'total_revenue': 1200,
      'net_revenue': 1100,
      'refund_amount': 100,
    });

    expect(report.currency, 'USD');
    expect(report.totalRevenueFormatted, '1 200 USD');
    expect(report.toCsv(), contains(',USD,1200.0,1100.0,'));
    expect(report.toCsv(), contains('Taux de conversion,Non mesuré'));
    expect(report.copyWith(currency: 'EUR').currency, 'EUR');
  });

  test('formats delivered order rate used by the sales report screen', () {
    final report = SalesReportModel.fromJson({
      'total_orders': 4,
      'delivered_orders': 3,
    });

    expect(report.deliveredOrdersRateFormatted, '75.0%');
  });
}
