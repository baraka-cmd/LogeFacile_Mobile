import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logefacile/features/shared/auth/presentation/providers/auth_provider.dart';
import 'package:logefacile/features/shared/account/preferences/presentation/pages/preferences_screen.dart';
import 'package:logefacile/features/shared/account/preferences/presentation/providers/preferences_provider.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets('settings screen presents grouped LogeFacile preferences', (
    tester,
  ) async {
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => AuthProvider()),
          ChangeNotifierProvider(create: (_) => PreferencesProvider()),
        ],
        child: const MaterialApp(home: PreferencesScreen()),
      ),
    );
    await tester.pump();

    expect(find.text('À votre façon.'), findsOneWidget);
    expect(find.text('Préférences générales'), findsOneWidget);
    expect(find.text('Apparence et langue'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Aide et informations'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Contacter le support'), findsOneWidget);
    expect(find.textContaining('LogeFacile'), findsWidgets);

    await tester.scrollUntilVisible(
      find.text('Apparence et langue'),
      -300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Apparence et langue'));
    await tester.pumpAndSettle();
    expect(find.text('Thème de l’application'), findsOneWidget);
    expect(find.text('Système'), findsOneWidget);
    expect(find.text('Clair'), findsOneWidget);
    expect(find.text('Sombre'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
