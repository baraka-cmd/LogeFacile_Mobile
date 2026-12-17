import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logefacile/features/auth/presentation/pages/seller_register_screen.dart';

void main() {
  testWidgets('shows required terms on the first registration step', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: SellerRegisterScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Étape 1 sur 4'), findsOneWidget);
    expect(
      find.text('J’accepte les conditions générales de ShopPro.'),
      findsOneWidget,
    );
    expect(
      find.text('J’accepte les conditions applicables aux vendeurs.'),
      findsOneWidget,
    );
  });
}
