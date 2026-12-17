import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:logefacile/core/network/api_client.dart';
import 'package:logefacile/features/admin/data/sources/admin_marketplace_report_api.dart';
import 'package:logefacile/features/admin/presentation/pages/admin_marketplace_reports_screen.dart';
import 'package:logefacile/features/auth/presentation/providers/auth_provider.dart';

void main() {
  testWidgets('renders string sales amounts and translated report note', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    ApiClient().init();

    final dio = Dio(BaseOptions(baseUrl: 'https://shoppro.test/api/v1'));
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          handler.resolve(
            Response(
              requestOptions: options,
              data: {
                'success': true,
                'data': {
                  'currency': 'FCFA',
                  'rows': {
                    'data': [
                      {
                        'shop_name': 'Tech Avenir',
                        'paid_orders': '1',
                        'items_sold': '2',
                        'returned_items': '0',
                        'gross_sales': '12500',
                      },
                    ],
                    'current_page': 1,
                    'last_page': 1,
                    'total': 1,
                  },
                  'meta': {
                    'amount_basis':
                        'paid and partially refunded order item totals by '
                        'order creation date; gross before refunds',
                  },
                },
              },
            ),
          );
        },
      ),
    );

    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => AuthProvider(),
        child: MaterialApp(
          home: AdminMarketplaceReportsScreen(
            api: AdminMarketplaceReportApi(dio: dio),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('12500 FCFA'), findsWidgets);
    expect(
      find.textContaining('Montants bruts avant remboursements.'),
      findsOneWidget,
    );
    final layoutError = tester.takeException();
    expect(layoutError, isNull);
  });
}
