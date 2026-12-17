import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logefacile/features/admin/data/sources/admin_dashboard_api.dart';

void main() {
  test('sends date-only boundaries for dashboard period requests', () async {
    Map<String, dynamic>? queryParameters;
    final dio = Dio(BaseOptions(baseUrl: 'https://shoppro.test/api/v1'));
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          queryParameters = options.queryParameters;
          handler.resolve(
            Response(
              requestOptions: options,
              data: {'data': <String, dynamic>{}},
            ),
          );
        },
      ),
    );

    await AdminDashboardApi(dio: dio).getStatsByPeriod(
      startDate: DateTime(2026, 1, 1),
      endDate: DateTime(2026, 12, 10, 14, 30),
    );

    expect(queryParameters, {
      'start_date': '2026-01-01',
      'end_date': '2026-12-10',
    });
  });
}
