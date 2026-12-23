// ignore_for_file: deprecated_member_use

// ============================================
// POINT D'ENTRÉE DE L'APPLICATION LOGEFACILE
// ============================================
// Configuration initiale de Flutter, des providers et du thème.
// ============================================

// ============================================
// IMPORTS FLUTTER & PACKAGES
// ============================================
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

// ============================================
// IMPORTS CORE
// ============================================
import 'core/network/api_client.dart';
import 'core/theme/app_theme.dart';
import 'routes/app_routes.dart';
import 'routes/app_route_observer.dart';
import 'routes/route_generator.dart';

// ============================================
// IMPORTS PROVIDERS - AUTH
// ============================================
import './features/shared/auth/presentation/providers/auth_provider.dart';

// ============================================
// IMPORTS PROVIDERS - RECHERCHE IMMOBILIÈRE
// ============================================

// ============================================
// IMPORTS PROVIDERS - RECHERCHE
// ============================================
import './features/locataire/discovery/search/presentation/providers/search_provider.dart';

// ============================================
// IMPORTS PROVIDERS - FAVORIS IMMOBILIERS
// ============================================

// ============================================
// IMPORTS PROVIDERS - NOTIFICATIONS
// ============================================

// ============================================
// IMPORTS PROVIDERS - BANNIÈRES
// ============================================
import './features/shared/notifications/presentation/providers/notification_provider.dart';

// ============================================
// IMPORTS PROVIDERS - SUPPORT ET LÉGAL
// ============================================
import './features/shared/home/presentation/providers/banner_provider.dart';

// ============================================
// IMPORTS PROVIDERS - LEGAL
// ============================================
import './features/shared/legal/presentation/providers/legal_provider.dart';

// ============================================
// IMPORTS PROVIDERS - SUPPORT
// ============================================
import './features/shared/support/presentation/providers/support_provider.dart';

// ============================================
// IMPORTS PROVIDERS - ADMIN
// ============================================
import 'features/admin/presentation/providers/admin_user_provider.dart';
import 'features/admin/presentation/providers/admin_setting_provider.dart';
import 'features/admin/backups/presentation/providers/admin_backup_provider.dart';
import 'features/admin/presentation/providers/admin_notification_provider.dart';
import 'features/admin/presentation/providers/admin_support_provider.dart';
import 'features/admin/presentation/providers/logefacile_admin_provider.dart';
import 'features/admin/visits/presentation/providers/admin_visit_provider.dart';
import 'features/admin/reviews/presentation/providers/admin_listing_review_provider.dart';
import './features/proprietaire/dashboard/presentation/providers/owner_dashboard_provider.dart';

// ============================================
// IMPORTS PROVIDERS - ESPACES LOGEFACILE
// ============================================

import './features/proprietaire/listings/presentation/providers/listing_provider.dart';
import './features/locataire/listings/presentation/providers/public_listing_provider.dart';
import './features/locataire/listings/presentation/providers/listing_favorite_provider.dart';
import './features/locataire/owners/presentation/providers/public_owner_provider.dart';
import './features/shared/account/preferences/presentation/providers/preferences_provider.dart';
import './features/shared/account/profile/presentation/providers/profile_summary_provider.dart';
import './features/locataire/reviews/presentation/providers/listing_reviews_provider.dart';
import './features/proprietaire/reviews/presentation/providers/owner_reviews_provider.dart';
import './features/shared/visits/presentation/providers/visit_provider.dart';
import './features/shared/messaging/presentation/providers/messaging_provider.dart';

// ============================================
// POINT D'ENTRÉE
// ============================================

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  ApiClient().init();

  // ============================================
  // INITIALISATION DU CLIENT HTTP
  // ============================================

  // ============================================
  // INITIALISATION DU PROVIDER D'AUTHENTIFICATION
  // ============================================
  final authProvider = AuthProvider();
  ApiClient().setOnUnauthorized(() {
    unawaited(authProvider.logout());
  });
  final preferencesProvider = PreferencesProvider();
  await preferencesProvider.initializeLocal();

  // ============================================
  // LANCEMENT DE L'APPLICATION
  // ============================================
  runApp(
    MultiProvider(
      providers: [
        // ============================================
        // AUTHENTIFICATION
        // ============================================
        ChangeNotifierProvider<AuthProvider>.value(value: authProvider),
        ChangeNotifierProxyProvider<AuthProvider, PreferencesProvider>(
          create: (_) => preferencesProvider,
          update: (_, auth, preferences) {
            final provider = preferences ?? preferencesProvider;
            provider.onAuthenticationChanged(
              authenticated:
                  auth.isAuthenticated && (auth.isTenant || auth.isClient),
              userId: auth.user?.id,
            );
            return provider;
          },
        ),

        // ============================================
        // RECHERCHE ET CATALOGUE IMMOBILIER
        // ============================================
        ChangeNotifierProvider<SearchProvider>(create: (_) => SearchProvider()),

        // ============================================
        // FAVORIS IMMOBILIERS
        // ============================================

        // ============================================
        // NOTIFICATIONS
        // ============================================

        // ============================================
        // BANNIÈRES ET CONTENU
        // ============================================

        // ============================================
        // NOTIFICATIONS
        // ============================================
        ChangeNotifierProxyProvider<AuthProvider, NotificationProvider>(
          create: (_) => NotificationProvider(),
          update: (_, auth, notifications) {
            final provider = notifications ?? NotificationProvider();
            provider.onAuthenticationChanged(
              authenticated: auth.isAuthenticated,
              userId: auth.user?.id,
            );
            return provider;
          },
        ),

        // ============================================
        // SUPPORT ET CONTENU LÉGAL
        // ============================================
        ChangeNotifierProvider<BannerProvider>(create: (_) => BannerProvider()),

        // ============================================
        // SUPPORT
        // ============================================
        ChangeNotifierProvider<SupportProvider>(
          create: (_) => SupportProvider(),
        ),

        // ============================================
        // LEGAL
        // ============================================
        ChangeNotifierProvider<LegalProvider>(create: (_) => LegalProvider()),

        // ============================================
        // ADMIN
        // ============================================
        ChangeNotifierProvider<LogeFacileAdminProvider>(
          create: (_) => LogeFacileAdminProvider(),
        ),
        ChangeNotifierProxyProvider<AuthProvider, AdminSupportProvider>(
          create: (_) => AdminSupportProvider(),
          update: (_, auth, provider) {
            final supportProvider = provider ?? AdminSupportProvider();
            supportProvider.onAuthenticationChanged(
              authenticated: auth.isAuthenticated,
              userId: auth.user?.id,
            );
            return supportProvider;
          },
        ),
        ChangeNotifierProvider<AdminVisitProvider>(
          create: (_) => AdminVisitProvider(),
        ),
        ChangeNotifierProvider<AdminListingReviewProvider>(
          create: (_) => AdminListingReviewProvider(),
        ),
        ChangeNotifierProvider<AdminUserProvider>(
          create: (_) => AdminUserProvider(),
        ),
        ChangeNotifierProvider<AdminSettingProvider>(
          create: (_) => AdminSettingProvider(),
        ),
        ChangeNotifierProvider<AdminBackupProvider>(
          create: (_) => AdminBackupProvider(),
        ),
        ChangeNotifierProvider<AdminNotificationProvider>(
          create: (_) => AdminNotificationProvider(),
        ),

        // ============================================
        // ESPACES LOGEFACILE
        // ============================================
        ChangeNotifierProxyProvider<AuthProvider, ListingProvider>(
          create: (_) => ListingProvider(),
          update: (_, auth, listings) {
            final provider = listings ?? ListingProvider();
            provider.onAuthenticationChanged(
              authenticated: auth.isAuthenticated,
              userId: auth.user?.id,
            );
            return provider;
          },
        ),
        ChangeNotifierProvider<PublicListingProvider>(
          create: (_) => PublicListingProvider(),
        ),
        ChangeNotifierProvider<PublicOwnerProvider>(
          create: (_) => PublicOwnerProvider(),
        ),
        ChangeNotifierProxyProvider<AuthProvider, OwnerDashboardProvider>(
          create: (_) => OwnerDashboardProvider(),
          update: (_, auth, dashboard) {
            final provider = dashboard ?? OwnerDashboardProvider();
            provider.onAuthenticationChanged(
              authenticated: auth.isAuthenticated,
              userId: auth.user?.id,
            );
            return provider;
          },
        ),
        ChangeNotifierProxyProvider<AuthProvider, VisitProvider>(
          create: (_) => VisitProvider(),
          update: (_, auth, visits) {
            final provider = visits ?? VisitProvider();
            provider.onAuthenticationChanged(
              authenticated: auth.isAuthenticated,
              userId: auth.user?.id,
            );
            return provider;
          },
        ),
        ChangeNotifierProxyProvider<AuthProvider, MessagingProvider>(
          create: (_) => MessagingProvider(),
          update: (_, auth, messaging) {
            final provider = messaging ?? MessagingProvider();
            provider.onAuthenticationChanged(
              authenticated: auth.isAuthenticated,
              userId: auth.user?.id,
              userName: auth.user?.fullName,
            );
            return provider;
          },
        ),
        ChangeNotifierProxyProvider<AuthProvider, ProfileSummaryProvider>(
          create: (_) => ProfileSummaryProvider(),
          update: (_, auth, summary) {
            final provider = summary ?? ProfileSummaryProvider();
            provider.onAuthenticationChanged(
              authenticated: auth.isAuthenticated,
              userId: auth.user?.id,
            );
            return provider;
          },
        ),
        ChangeNotifierProxyProvider<AuthProvider, ListingReviewsProvider>(
          create: (_) => ListingReviewsProvider(),
          update: (_, auth, reviews) {
            final provider = reviews ?? ListingReviewsProvider();
            provider.onAuthenticationChanged(
              authenticated: auth.isAuthenticated,
              userId: auth.user?.id,
            );
            return provider;
          },
        ),
        ChangeNotifierProxyProvider<AuthProvider, OwnerReviewsProvider>(
          create: (_) => OwnerReviewsProvider(),
          update: (_, auth, reviews) {
            final provider = reviews ?? OwnerReviewsProvider();
            provider.onAuthenticationChanged(
              authenticated: auth.isAuthenticated,
              isOwner: auth.isOwner,
              userId: auth.user?.id,
            );
            return provider;
          },
        ),
        ChangeNotifierProxyProvider<AuthProvider, ListingFavoriteProvider>(
          create: (_) => ListingFavoriteProvider(),
          update: (_, auth, favorites) {
            final provider = favorites ?? ListingFavoriteProvider();
            provider.onAuthenticationChanged(
              authenticated: auth.isAuthenticated,
              userId: auth.user?.id,
            );
            return provider;
          },
        ),
      ],

      // ============================================
      // APPLICATION LOGEFACILE
      // ============================================
      child: const LogeFacileApp(),
    ),
  );
}

// ============================================
// APPLICATION PRINCIPALE
// ============================================

class LogeFacileApp extends StatelessWidget {
  const LogeFacileApp({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<PreferencesProvider>(
      builder: (context, preferences, _) => MaterialApp(
        title: 'LogeFacile',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        darkTheme: AppTheme.darkTheme,
        themeMode: preferences.themeMode,
        locale: Locale(preferences.preferences.locale),
        navigatorObservers: [logeFacileRouteObserver],
        builder: (context, child) {
          final theme = Theme.of(context);
          final isDark = theme.brightness == Brightness.dark;
          return AnnotatedRegion<SystemUiOverlayStyle>(
            value: SystemUiOverlayStyle(
              statusBarColor: Colors.transparent,
              statusBarIconBrightness: isDark
                  ? Brightness.light
                  : Brightness.dark,
              statusBarBrightness: isDark ? Brightness.dark : Brightness.light,
              systemNavigationBarColor: theme.scaffoldBackgroundColor,
              systemNavigationBarIconBrightness: isDark
                  ? Brightness.light
                  : Brightness.dark,
              systemNavigationBarDividerColor: theme.colorScheme.outlineVariant,
              systemNavigationBarContrastEnforced: false,
            ),
            child: child ?? const SizedBox.shrink(),
          );
        },
        initialRoute: AppRoutes.splash,
        onGenerateRoute: RouteGenerator.generate,
      ),
    );
  }
}
