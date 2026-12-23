import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:logefacile/routes/app_routes.dart';
import 'package:logefacile/routes/route_generator.dart';

import 'package:logefacile/features/admin/domain/entities/logefacile_admin.dart';
import 'package:logefacile/features/admin/domain/repositories/logefacile_admin_repository.dart';
import 'package:logefacile/features/admin/presentation/pages/logefacile_admin_dashboard_screen.dart';
import 'package:logefacile/features/admin/presentation/pages/admin_listing_detail_screen.dart';
import 'package:logefacile/features/admin/presentation/pages/admin_listings_screen.dart';
import 'package:logefacile/features/admin/presentation/providers/logefacile_admin_provider.dart';
import 'package:logefacile/features/shared/auth/domain/entities/user.dart';
import 'package:logefacile/features/shared/auth/domain/repositories/auth_repository.dart';
import 'package:logefacile/features/shared/auth/presentation/providers/auth_provider.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('renders real-estate metrics and charts on a narrow screen', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 10000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final dashboard = _dashboard();
    await _pumpDashboard(
      tester,
      user: const User(
        id: 1,
        name: 'Administrateur',
        email: 'admin@example.test',
        roles: ['admin'],
      ),
      dashboard: dashboard,
    );

    expect(find.text('Tableau de bord'), findsOneWidget);
    expect(find.byType(TabBar), findsNothing);
    expect(find.text('Fuseau de la plateforme : UTC'), findsOneWidget);
    expect(find.text('Utilisateurs'), findsWidgets);

    expect(find.text('En attente de modération'), findsOneWidget);
    expect(find.text('Avis créés'), findsOneWidget);
    expect(find.text('Tickets de support créés'), findsOneWidget);
    expect(find.text('Répartition des visites par statut'), findsOneWidget);
    expect(find.text('Indicateurs non disponibles'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('listing filters and cards remain usable on a narrow screen', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final listing = _listing();
    final provider = LogeFacileAdminProvider(
      repository: _FakeDashboardRepository(
        _dashboard(),
        listingPage: AdminListingPage(
          items: [listing],
          statistics: const {'total': 1, 'published': 1},
          total: 1,
          currentPage: 1,
          lastPage: 1,
          hasMore: false,
        ),
      ),
    );
    await provider.loadListings();
    final auth = AuthProvider(
      authRepository: _FakeAuthRepository(
        const User(
          id: 1,
          name: 'Administrateur',
          email: 'admin@example.test',
          roles: ['admin'],
        ),
      ),
    );
    await auth.init();

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<AuthProvider>.value(value: auth),
          ChangeNotifierProvider<LogeFacileAdminProvider>.value(
            value: provider,
          ),
        ],
        child: MaterialApp(
          home: Scaffold(body: AdminListingsContent(provider: provider)),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Filtres des annonces'), findsOneWidget);
    expect(find.text('Type de logement'), findsOneWidget);
    expect(find.text('Maison familiale à Himbi'), findsOneWidget);
    final exception = tester.takeException();
    expect(
      exception,
      isNull,
      reason: exception is FlutterError
          ? exception.toStringDeep()
          : '$exception',
    );
  });

  testWidgets('listing detail content is structured and responsive', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final provider = LogeFacileAdminProvider(
      repository: _FakeDashboardRepository(
        _dashboard(),
        listingDetail: _listing(),
      ),
    );
    final auth = AuthProvider(
      authRepository: _FakeAuthRepository(
        const User(
          id: 2,
          name: 'Agent',
          email: 'agent@example.test',
          roles: ['admin_staff'],
          permissions: ['admin.listings.view_details'],
        ),
      ),
    );
    await auth.init();

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<AuthProvider>.value(value: auth),
          ChangeNotifierProvider<LogeFacileAdminProvider>.value(
            value: provider,
          ),
        ],
        child: const MaterialApp(home: AdminListingDetailScreen(listingId: 1)),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Caractéristiques'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Propriétaire'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Propriétaire'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Activité de l’annonce'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Activité de l’annonce'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the announcements route opens its standalone management page', (
    tester,
  ) async {
    final auth = AuthProvider(
      authRepository: _FakeAuthRepository(
        const User(
          id: 1,
          name: 'Administrateur',
          email: 'admin@example.test',
          roles: ['admin'],
        ),
      ),
    );
    await auth.init();

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<AuthProvider>.value(value: auth),
          ChangeNotifierProvider<LogeFacileAdminProvider>(
            create: (_) => LogeFacileAdminProvider(
              repository: _FakeDashboardRepository(_dashboard()),
            ),
          ),
        ],
        child: MaterialApp(
          initialRoute: AppRoutes.adminListings,
          onGenerateRoute: RouteGenerator.generate,
          onGenerateInitialRoutes: (initialRoute) => [
            RouteGenerator.generate(RouteSettings(name: initialRoute))!,
          ],
        ),
      ),
    );
    await tester.pumpAndSettle(const Duration(seconds: 3));

    expect(find.text('Annonces'), findsWidgets);
    expect(find.text('Modération'), findsOneWidget);
    expect(find.text('Vue globale'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('shows a recoverable error when the dashboard request fails', (
    tester,
  ) async {
    await _pumpDashboard(
      tester,
      user: const User(
        id: 1,
        name: 'Administrateur',
        email: 'admin@example.test',
        roles: ['admin'],
      ),
      dashboard: _dashboard(),
      failDashboard: true,
    );

    expect(find.textContaining('Erreur dashboard de test'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('shows an explicit empty activity state', (tester) async {
    tester.view.physicalSize = const Size(320, 10000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await _pumpDashboard(
      tester,
      user: const User(
        id: 1,
        name: 'Administrateur',
        email: 'admin@example.test',
        roles: ['admin'],
      ),
      dashboard: _dashboard(recentActivity: const []),
    );

    expect(find.text('Aucun événement enregistré'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('dashboard period filters update the selected range', (
    tester,
  ) async {
    await _pumpDashboard(
      tester,
      user: const User(
        id: 1,
        name: 'Administrateur',
        email: 'admin@example.test',
        roles: ['admin'],
      ),
      dashboard: _dashboard(),
    );

    await tester.tap(find.text('7 jours').first);
    await tester.pumpAndSettle();

    final selectedPeriod = tester
        .widgetList<ChoiceChip>(find.byType(ChoiceChip))
        .first;
    expect(selectedPeriod.selected, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('custom dashboard period filter opens the date range picker', (
    tester,
  ) async {
    await _pumpDashboard(
      tester,
      user: const User(
        id: 1,
        name: 'Administrateur',
        email: 'admin@example.test',
        roles: ['admin'],
      ),
      dashboard: _dashboard(),
    );

    await tester.tap(find.text('Personnalisée'));
    await tester.pumpAndSettle();

    expect(find.byType(DateRangePickerDialog), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'opens existing user and listing destinations from recent activity',
    (tester) async {
      tester.view.physicalSize = const Size(320, 10000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final dashboard = _dashboard(
        recentActivity: const [
          AdminDashboardActivity(
            id: 'listing:1',
            type: 'listing_published',
            label: 'Nouvelle annonce publiée',
            occurredAt: null,
            targetType: 'listing',
            targetId: 1,
          ),
          AdminDashboardActivity(
            id: 'user:2',
            type: 'user',
            label: 'Nouveau compte créé',
            occurredAt: null,
            targetType: 'user',
            targetId: 2,
          ),
        ],
      );

      await _pumpDashboard(
        tester,
        user: const User(
          id: 1,
          name: 'Administrateur',
          email: 'admin@example.test',
          roles: ['admin'],
        ),
        dashboard: dashboard,
        onGenerateRoute: (settings) => MaterialPageRoute<void>(
          builder: (_) => Scaffold(body: Text(settings.name ?? '')),
        ),
      );

      await tester.tap(find.text('Nouvelle annonce publiée'));
      await tester.pumpAndSettle();
      expect(find.text(AppRoutes.adminListingDetail), findsOneWidget);

      Navigator.of(
        tester.element(find.text(AppRoutes.adminListingDetail)),
      ).pop();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Nouveau compte créé'));
      await tester.pumpAndSettle();
      expect(find.text(AppRoutes.adminUserDetail), findsOneWidget);
    },
  );

  testWidgets(
    'hides unauthorized groups while keeping permitted visit supervision',
    (tester) async {
      tester.view.physicalSize = const Size(320, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final dashboard = _dashboard(
        permissions: {
          'users': false,
          'listings': false,
          'visits': true,
          'reviews': false,
          'support': false,
        },
        unavailableMetrics: {
          'visits_disputed': 'visit_dispute_workflow_not_available',
        },
      );

      await _pumpDashboard(
        tester,
        user: const User(
          id: 2,
          name: 'Agent visites',
          email: 'visits@example.test',
          roles: ['admin_staff'],
          permissions: ['admin.dashboard.view', 'admin.visits.view'],
        ),
        dashboard: dashboard,
      );

      expect(find.text('Activité des visites'), findsOneWidget);
      expect(find.text('Comptes et communauté'), findsNothing);
      expect(find.text('Parc immobilier'), findsNothing);
      expect(find.text('Qualité et assistance'), findsNothing);
      expect(find.text('Indicateurs non disponibles'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}

Future<void> _pumpDashboard(
  WidgetTester tester, {
  required User user,
  required LogeFacileAdminDashboard dashboard,
  RouteFactory? onGenerateRoute,
  bool failDashboard = false,
}) async {
  final auth = AuthProvider(authRepository: _FakeAuthRepository(user));
  await auth.init();

  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthProvider>.value(value: auth),
        ChangeNotifierProvider<LogeFacileAdminProvider>(
          create: (_) => LogeFacileAdminProvider(
            repository: _FakeDashboardRepository(
              dashboard,
              failDashboard: failDashboard,
            ),
          ),
        ),
      ],
      child: MaterialApp(
        onGenerateRoute: onGenerateRoute,
        home: const LogeFacileAdminDashboardScreen(),
      ),
    ),
  );
  await tester.pumpAndSettle(const Duration(seconds: 3));
}

LogeFacileAdminDashboard _dashboard({
  List<AdminDashboardActivity>? recentActivity,
  Map<String, bool> permissions = const {
    'users': true,
    'listings': true,
    'visits': true,
    'reviews': true,
    'support': true,
  },
  Map<String, String> unavailableMetrics = const {
    'owners_pending_verification': 'owner_verification_workflow_not_available',
  },
}) {
  return LogeFacileAdminDashboard(
    totalUsers: 12,
    totalOwners: 4,
    totalTenants: 8,
    totalListings: 6,
    publishedListings: 2,
    availableListings: 1,
    rentedListings: 1,
    removedListings: 1,
    draftListings: 1,
    pendingModerationListings: 1,
    flaggedListings: 1,
    permissions: permissions,
    visits: const {
      'created': 9,
      'by_status': {'pending': 1},
    },
    reviews: const {'publies': 2, 'signalements_ouverts': 1},
    support: const {'ouverts': 2, 'urgents': 1},
    charts: const {
      'inscriptions': [
        {'date': '2026-12-18', 'total': 2, 'proprietaires': 1, 'locataires': 1},
      ],
      'publications_annonces': [
        {'date': '2026-12-18', 'count': 1},
      ],
      'visites_creees': [
        {'date': '2026-12-18', 'count': 1},
      ],
      'avis_crees': [
        {'date': '2026-12-18', 'count': 1},
      ],
      'signalements_avis': [
        {'date': '2026-12-18', 'count': 1},
      ],
      'tickets_support_crees': [
        {'date': '2026-12-18', 'count': 1},
      ],
    },
    distributions: const {
      'quartiers': [
        {'label': 'Himbi', 'count': 4},
      ],
      'types_logements': [
        {'label': 'Appartement', 'count': 3},
      ],
      'visites_par_statut': [
        {'label': 'En attente du propriétaire', 'count': 1},
      ],
    },
    recentActivity:
        recentActivity ??
        const [
          AdminDashboardActivity(
            id: 'listing:1',
            type: 'listing',
            label: 'Nouvelle annonce créée',
            occurredAt: null,
            targetType: 'listing',
            targetId: 1,
          ),
        ],
    unavailableMetrics: unavailableMetrics,
  );
}

class _FakeAuthRepository implements AuthRepository {
  final User user;

  _FakeAuthRepository(this.user);

  @override
  Future<bool> isLoggedIn() async => true;

  @override
  Future<User?> getStoredUser() async => user;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeDashboardRepository implements LogeFacileAdminRepository {
  final LogeFacileAdminDashboard dashboard;

  final bool failDashboard;

  final AdminListingPage? listingPage;
  final AdminListingSummary? listingDetail;

  _FakeDashboardRepository(
    this.dashboard, {
    this.failDashboard = false,
    this.listingPage,
    this.listingDetail,
  });

  @override
  Future<LogeFacileAdminDashboard> getDashboard({
    String period = '30d',
    String? from,
    String? to,
    String? timezone,
    int activityPage = 1,
    int activityPerPage = 10,
  }) async {
    if (failDashboard) throw StateError('Erreur dashboard de test');
    return dashboard;
  }

  @override
  Future<List<AdminUserSummary>> getUsers({
    String? search,
    String? status,
  }) async => [];

  @override
  Future<AdminListingPage> getListings({
    Map<String, String> filters = const {},
    String? search,
    String? moderationStatus,
  }) async =>
      listingPage ??
      const AdminListingPage(
        items: [],
        statistics: {},
        total: 0,
        currentPage: 1,
        lastPage: 1,
        hasMore: false,
      );

  @override
  Future<AdminListingSummary> getListingDetail(int listingId) async {
    final detail = listingDetail;
    if (detail == null) throw UnimplementedError();
    return detail;
  }

  @override
  Future<List<AdminListingModerationEventSummary>> getListingHistory(
    int listingId,
  ) => throw UnimplementedError();

  @override
  Future<List<AdminListingReportSummary>> getListingReports(int listingId) =>
      throw UnimplementedError();

  @override
  Future<AdminListingReportsPage> getListingReportInbox({
    Map<String, String> filters = const {},
  }) => throw UnimplementedError();

  @override
  Future<AdminListingReportSummary> assignListingReport(int reportId) =>
      throw UnimplementedError();

  @override
  Future<AdminListingReportSummary> resolveListingReport(
    int reportId, {
    required String resolutionCode,
    required String resolution,
  }) => throw UnimplementedError();

  @override
  Future<AdminListingReportSummary> dismissListingReport(
    int reportId, {
    required String resolution,
  }) => throw UnimplementedError();

  @override
  Future<void> activateUser(int userId) async {}

  @override
  Future<void> deactivateUser(int userId) async {}

  @override
  Future<void> moderateListing(
    int listingId,
    String action, {
    required String reason,
    String reasonCode = 'policy_violation',
    String removalScope = 'temporary',
    List<int> reportIds = const [],
  }) async {}
}

AdminListingSummary _listing() => const AdminListingSummary(
  id: 1,
  title: 'Maison familiale à Himbi',
  description: 'Maison lumineuse avec jardin et trois chambres.',
  propertyType: 'house',
  neighborhood: 'Himbi',
  province: 'Nord-Kivu',
  city: 'Goma',
  monthlyRent: 450,
  currency: 'USD',
  bedrooms: 3,
  status: 'published',
  availabilityStatus: 'available',
  moderationStatus: 'normal',
  lifecycleStatus: 'active',
  photos: [],
  ownerId: 2,
  ownerName: 'Felix Baraka',
  ownerPhone: '+243000000000',
  ownerAccountStatus: 'active',
  ownerVerificationStatus: 'verified',
  visitsTotal: 3,
  visitsPending: 1,
  visitsConfirmed: 1,
  visitsCompleted: 1,
  visitsCancelled: 0,
  reviewsCount: 2,
  hiddenReviewsCount: 0,
  reportedReviewsCount: 0,
  reviewsAverage: 4.5,
  reportsCount: 1,
  openReportsCount: 1,
);
