import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:logefacile/features/admin/presentation/widgets/admin_scaffold.dart';
import 'package:logefacile/features/auth/domain/entities/user.dart';
import 'package:logefacile/features/auth/domain/repositories/auth_repository.dart';
import 'package:logefacile/features/auth/presentation/providers/auth_provider.dart';

void main() {
  testWidgets('mobile navigation uses LogeFacile destinations and search', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 720));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      ChangeNotifierProvider<AuthProvider>.value(
        value: _AdminAuthProvider(),
        child: MaterialApp(
          home: MediaQuery(
            data: const MediaQueryData(size: Size(320, 720)),
            child: AdminScaffold(
              title: 'Vue générale',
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

    expect(find.text('Vue générale'), findsNWidgets(2));
    expect(find.text('Utilisateurs'), findsOneWidget);
    expect(find.text('Annonces'), findsOneWidget);
    expect(find.text('Plus'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.byIcon(Icons.menu_rounded));
    await tester.pumpAndSettle();

    expect(find.text('Documents légaux'), findsOneWidget);
    final auditItem = find.text('Journaux d’audit');
    if (auditItem.evaluate().isEmpty) {
      await tester.drag(find.byType(Drawer), const Offset(0, -420));
      await tester.pumpAndSettle();
    }
    expect(auditItem, findsOneWidget);
    expect(find.text('Stocks'), findsNothing);
    expect(find.text('Produits'), findsNothing);
    expect(tester.takeException(), isNull);

    await tester.enterText(find.byType(TextField), 'bannières');
    await tester.pumpAndSettle();

    expect(find.text('Bannières'), findsOneWidget);
    expect(find.text('Documents légaux'), findsNothing);
    expect(tester.takeException(), isNull);

    await tester.tap(find.byTooltip('Effacer la recherche'));
    await tester.pumpAndSettle();

    expect(find.text('Documents légaux'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('tablet and desktop use a sidebar instead of mobile bottom nav', (
    tester,
  ) async {
    for (final size in [const Size(800, 900), const Size(1280, 900)]) {
      await tester.binding.setSurfaceSize(size);
      await tester.pumpWidget(
        ChangeNotifierProvider<AuthProvider>.value(
          value: _AdminAuthProvider(),
          child: MaterialApp(
            home: AdminScaffold(
              title: 'Vue générale',
              currentRoute: '/admin/dashboard',
              onNavigate: (_) {},
              child: const Center(child: Text('Contenu')),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.text('LogeFacile'),
        size.width >= 1024 ? findsOneWidget : findsNothing,
      );
      expect(find.text('Vue générale'), findsWidgets);
      expect(find.text('Plus'), findsNothing);
      expect(tester.takeException(), isNull);
    }
    await tester.binding.setSurfaceSize(null);
  });
}

class _AdminAuthProvider extends AuthProvider {
  _AdminAuthProvider() : super(authRepository: _AuthRepositoryFake());

  @override
  User? get user => const User(
    id: 1,
    name: 'Administrateur',
    email: 'admin@logefacile.cd',
    roles: ['admin'],
  );

  @override
  bool get isAuthenticated => true;
}

class _AuthRepositoryFake implements AuthRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
