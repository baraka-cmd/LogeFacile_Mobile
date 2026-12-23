import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logefacile/core/theme/app_theme.dart';
import 'package:logefacile/features/shared/auth/domain/entities/user.dart';
import 'package:logefacile/features/shared/auth/presentation/providers/auth_provider.dart';
import 'package:logefacile/features/proprietaire/dashboard/domain/entities/owner_dashboard.dart';
import 'package:logefacile/features/proprietaire/dashboard/domain/repositories/owner_dashboard_repository.dart';
import 'package:logefacile/features/proprietaire/dashboard/presentation/pages/owner_dashboard_screen.dart';
import 'package:logefacile/features/proprietaire/dashboard/presentation/providers/owner_dashboard_provider.dart';
import 'package:provider/provider.dart';

void main() {

  testWidgets('expired owner session offers a clear sign-in action', (tester) async {
    final dashboardProvider = OwnerDashboardProvider(
      repository: _FailingOwnerDashboardRepository(401),
    );

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<AuthProvider>.value(
            value: _AuthenticatedOwnerProvider(),
          ),
          ChangeNotifierProvider<OwnerDashboardProvider>.value(
            value: dashboardProvider,
          ),
        ],
        child: MaterialApp(home: const OwnerDashboardScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Votre session a expiré.'), findsOneWidget);
    expect(find.text('Se connecter'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final theme in [ThemeData.light(), AppTheme.darkTheme]) {
    testWidgets(
      'owner dashboard remains readable in ${theme.brightness.name} mode',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(360, 800));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        final dashboardProvider = OwnerDashboardProvider(
          repository: _FakeOwnerDashboardRepository(),
        );
        await tester.pumpWidget(
          MultiProvider(
            providers: [
              ChangeNotifierProvider<AuthProvider>.value(
                value: _AuthenticatedOwnerProvider(),
              ),
              ChangeNotifierProvider<OwnerDashboardProvider>.value(
                value: dashboardProvider,
              ),
            ],
            child: MaterialApp(
              theme: theme,
              home: const OwnerDashboardScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Bonjour Propriétaire Test'), findsOneWidget);
        expect(find.text('Logements disponibles'), findsOneWidget);
        expect(find.text('Demandes en attente'), findsOneWidget);
        expect(find.text('Visites aujourd’hui'), findsOneWidget);
        expect(find.text('Pas encore d’avis'), findsOneWidget);
        expect(find.text('Note moyenne'), findsOneWidget);
        await tester.drag(find.byType(ListView).first, const Offset(0, -500));
        await tester.pumpAndSettle();
        expect(find.text('Demandes reçues'), findsOneWidget);
        await tester.drag(find.byType(ListView).first, const Offset(0, -3000));
        await tester.pumpAndSettle();
        expect(find.text('Aucune annonce pour le moment'), findsOneWidget);
        expect(find.text('Annonces'), findsOneWidget);
        expect(find.text('Visites'), findsOneWidget);

        await tester.tap(find.byTooltip('Ouvrir le menu'));
        await tester.pumpAndSettle();
        expect(find.text('Espace propriétaire'), findsOneWidget);
        final drawerScroll = find.descendant(
          of: find.byKey(const ValueKey('logefacile-drawer-list')),
          matching: find.byType(Scrollable),
        );
        final relationshipsGroup =
            find.text('RELATIONS AVEC LES LOCATAIRES');
        await tester.scrollUntilVisible(
          relationshipsGroup,
          180,
          scrollable: drawerScroll,
        );
        await tester.tap(relationshipsGroup);
        await tester.pumpAndSettle();
        final ownerReviewsEntry = find.text('Avis de mes logements');
        await tester.scrollUntilVisible(
          ownerReviewsEntry,
          180,
          scrollable: drawerScroll,
        );
        expect(ownerReviewsEntry, findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }
}

class _FakeOwnerDashboardRepository implements OwnerDashboardRepository {
  @override
  Future<OwnerDashboard> getDashboard() async => const OwnerDashboard(
    statistics: OwnerDashboardStatistics(
      totalListings: 0,
      availableListings: 0,
      rentedListings: 0,
    ),
    recentListings: [],
    visitTrend: [
      OwnerVisitTrendPoint(date: '2026-12-11', label: '11/12', count: 0),
      OwnerVisitTrendPoint(date: '2026-12-12', label: '12/12', count: 1),
      OwnerVisitTrendPoint(date: '2026-12-13', label: '13/12', count: 0),
      OwnerVisitTrendPoint(date: '2026-12-14', label: '14/12', count: 2),
      OwnerVisitTrendPoint(date: '2026-12-15', label: '15/12', count: 1),
      OwnerVisitTrendPoint(date: '2026-12-16', label: '16/12', count: 0),
      OwnerVisitTrendPoint(date: '2026-12-17', label: '17/12', count: 3),
    ],
    ownerName: 'Propriétaire Test',
    onboarding: OwnerOnboarding(
      steps: [],
      completedCount: 0,
      totalCount: 0,
      progress: 0,
      dismissed: true,
    ),
  );

  @override
  Future<void> dismissOnboarding() async {}

  @override
  Future<void> reopenOnboarding() async {}
}

class _AuthenticatedOwnerProvider extends AuthProvider {
  @override
  bool get isAuthenticated => true;

  @override
  User? get user => const User(
    id: 2,
    name: 'Propriétaire Test',
    email: 'owner@example.test',
    roles: ['owner'],
  );
}

class _FailingOwnerDashboardRepository implements OwnerDashboardRepository {
  final int statusCode;
  _FailingOwnerDashboardRepository(this.statusCode);

  @override
  Future<OwnerDashboard> getDashboard() async =>
      throw OwnerDashboardFailure('HTTP $statusCode', statusCode: statusCode);

  @override
  Future<void> dismissOnboarding() async {}

  @override
  Future<void> reopenOnboarding() async {}
}
