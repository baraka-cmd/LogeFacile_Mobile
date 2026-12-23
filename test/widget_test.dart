import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:logefacile/core/network/api_client.dart';
import 'package:logefacile/features/shared/auth/presentation/providers/auth_provider.dart';
import 'package:logefacile/features/shared/account/preferences/presentation/providers/preferences_provider.dart';
import 'package:logefacile/main.dart';

void main() {
  testWidgets('Test de démarrage LogeFacile', (WidgetTester tester) async {
    // Construire l'application
    ApiClient().init();
    final authProvider = _TestAuthProvider();
    final preferencesProvider = PreferencesProvider();
    addTearDown(authProvider.dispose);
    addTearDown(preferencesProvider.dispose);
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<AuthProvider>.value(value: authProvider),
          ChangeNotifierProvider<PreferencesProvider>.value(
            value: preferencesProvider,
          ),
        ],
        child: const LogeFacileApp(),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));

    // Vérifier que le Splash Screen s'affiche
    expect(find.text('LogeFacile'), findsOneWidget);
    expect(find.byType(MaterialApp), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
  });
}

class _TestAuthProvider extends AuthProvider {
  @override
  Future<void> init() async {}
}
