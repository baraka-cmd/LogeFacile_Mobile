import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logefacile/features/shared/auth/presentation/pages/registration_type_screen.dart';
import 'package:logefacile/routes/app_routes.dart';

void main() {
  testWidgets('registration choice offers tenant and owner paths', (
    tester,
  ) async {
    String? selectedRoute;

    await tester.pumpWidget(
      MaterialApp(
        home: const RegistrationTypeScreen(),
        onGenerateRoute: (settings) {
          selectedRoute = settings.name;
          return MaterialPageRoute<void>(
            settings: settings,
            builder: (_) => const Scaffold(body: Text('Registration form')),
          );
        },
      ),
    );

    expect(find.text('Je suis locataire'), findsOneWidget);
    expect(find.text('Je suis propriétaire'), findsOneWidget);

    await tester.tap(find.text('Créer mon compte locataire'));
    await tester.pumpAndSettle();
    expect(selectedRoute, AppRoutes.registerTenant);

    Navigator.of(tester.element(find.text('Registration form'))).pop();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Créer mon compte propriétaire'));
    await tester.pumpAndSettle();
    expect(selectedRoute, AppRoutes.registerOwner);
  });
}
