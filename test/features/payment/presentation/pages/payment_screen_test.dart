import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logefacile/features/payment/presentation/pages/payment_screen.dart';

class _OrderForPaymentScreen {
  final double total = 2500;
  final String currency = 'FCFA';
  final String formattedTotal = '2 500 FCFA';
}

void main() {
  testWidgets('shows cash on delivery without claiming an electronic payment', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(home: PaymentScreen(order: _OrderForPaymentScreen())),
    );

    expect(find.text('PAIEMENT À LA LIVRAISON'), findsOneWidget);
    expect(find.textContaining('Aucun paiement électronique'), findsOneWidget);
    expect(find.text('VOIR MES COMMANDES'), findsOneWidget);
    expect(find.textContaining('Airtel Money'), findsNothing);
    expect(find.textContaining('Orange Money'), findsNothing);
    expect(find.textContaining('Paiement réussi'), findsNothing);
  });
}
