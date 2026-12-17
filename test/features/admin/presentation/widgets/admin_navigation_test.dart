import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:logefacile/features/admin/presentation/widgets/admin_scaffold.dart';
import 'package:logefacile/features/auth/domain/repositories/auth_repository.dart';
import 'package:logefacile/features/auth/presentation/providers/auth_provider.dart';

void main() {
  testWidgets('admin navigation and drawer fit a compact mobile viewport', (
    tester,
  ) async {
    await tester.pumpWidget(
      ChangeNotifierProvider<AuthProvider>(
        create: (_) => AuthProvider(authRepository: _AuthRepositoryFake()),
        child: MaterialApp(
          home: MediaQuery(
            data: const MediaQueryData(size: Size(320, 720)),
            child: AdminScaffold(
              title: 'Tableau de bord',
              subtitle: 'Espace administration',
              currentRoute: '/admin/dashboard',
              onNavigate: (_) {},
              child: const Center(child: Text('Contenu')),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Accueil'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.byIcon(Icons.menu_rounded));
    await tester.pumpAndSettle();

    expect(find.text('Dashboard'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.enterText(find.byType(TextField), 'stock');
    await tester.pumpAndSettle();

    expect(find.text('Stocks'), findsOneWidget);
    expect(find.text('Dashboard'), findsNothing);
    expect(tester.takeException(), isNull);

    await tester.tap(find.byTooltip('Effacer la recherche'));
    await tester.pumpAndSettle();

    expect(find.text('Dashboard'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

class _AuthRepositoryFake implements AuthRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
