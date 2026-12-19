import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:logefacile/routes/app_routes.dart';
import 'package:logefacile/routes/route_generator.dart';

void main() {
  const disabledMessage =
      'Cette fonctionnalité commerciale héritée de SHOPPRO n’est pas disponible dans LogeFacile.';

  testWidgets('legacy ShopPro commerce routes are blocked', (tester) async {
    const legacyRoutes = [
      AppRoutes.cart,
      AppRoutes.checkout,
      AppRoutes.orders,
      AppRoutes.payment,
      AppRoutes.productList,
      AppRoutes.categoryList,
      AppRoutes.stores,
      AppRoutes.adminProducts,
      AppRoutes.adminOrders,
      AppRoutes.adminStocks,
      AppRoutes.adminPromotions,
      AppRoutes.sellerDashboard,
      AppRoutes.sellerOrders,
      AppRoutes.driverDashboard,
    ];

    for (final routeName in legacyRoutes) {
      await tester.pumpWidget(
        MaterialApp(
          key: ValueKey(routeName),
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => Navigator.of(context).push(
                  RouteGenerator.generate(RouteSettings(name: routeName))!,
                ),
                child: const Text('Open legacy route'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open legacy route'));
      await tester.pumpAndSettle();

      expect(
        find.text(disabledMessage),
        findsOneWidget,
        reason: 'La route $routeName doit être désactivée dans LogeFacile.',
      );
    }
  });
}
