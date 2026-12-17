import 'package:flutter_test/flutter_test.dart';
import 'package:logefacile/features/admin/presentation/utils/admin_dashboard_chart_data.dart';

void main() {
  test('builds annual totals from the API month and value fields', () {
    final data = createAdminDashboardChartData(
      sales: const [],
      revenueByMonth: const [
        {'month': 'Jan', 'value': '1250000'},
        {'month': 2, 'amount': 500000},
      ],
      isYearly: true,
    );

    expect(data, hasLength(12));
    expect(data[0], {'label': 'Jan', 'value': 1250000.0});
    expect(data[1], {'label': 'Fév', 'value': 500000.0});
    expect(data.skip(2).every((month) => month['value'] == 0), isTrue);
  });

  test('limits daily axis labels while keeping all data points', () {
    final sales = List.generate(30, (index) {
      final date = DateTime(2026, 1, 1).add(Duration(days: index));
      return <String, dynamic>{
        'date': date.toIso8601String().substring(0, 10),
        'amount': index + 1,
      };
    });

    final data = createAdminDashboardChartData(
      sales: sales,
      revenueByMonth: const [],
      isYearly: false,
    );

    expect(data, hasLength(30));
    expect(data.where((point) => point['label'] != '').length, 7);
    expect(
      data.fold<num>(0, (total, point) => total + (point['value'] as num)),
      465,
    );
  });
}
