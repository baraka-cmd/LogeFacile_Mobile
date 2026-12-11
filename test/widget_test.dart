import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:shoppro/core/network/api_client.dart';
import 'package:shoppro/features/auth/presentation/providers/auth_provider.dart';
import 'package:shoppro/main.dart';

void main() {
  testWidgets('Test de démarrage ShopPro', (WidgetTester tester) async {
    // Construire l'application
    ApiClient().init();
    final authProvider = _TestAuthProvider();
    addTearDown(authProvider.dispose);
    await tester.pumpWidget(
      ChangeNotifierProvider<AuthProvider>.value(
        value: authProvider,
        child: const ShopProApp(),
      ),
    );

    // Vérifier que le Splash Screen s'affiche
    expect(find.text('ShopPro'), findsOneWidget);
    expect(find.byType(MaterialApp), findsOneWidget);
    await tester.pumpAndSettle();
  });
}

class _TestAuthProvider extends AuthProvider {
  @override
  Future<void> init() async {}
}
