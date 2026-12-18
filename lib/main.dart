// ignore_for_file: deprecated_member_use

// ============================================
// POINT D'ENTRÉE DE L'APPLICATION SHOPPRO
// ============================================
// Configuration initiale de Flutter, des providers et du thème.
// ============================================

// ============================================
// IMPORTS FLUTTER & PACKAGES
// ============================================
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

// ============================================
// IMPORTS CORE
// ============================================
import 'core/network/api_client.dart';
import 'core/theme/app_theme.dart';
import 'routes/app_routes.dart';
import 'routes/route_generator.dart';

// ============================================
// IMPORTS PROVIDERS - AUTH
// ============================================
import 'features/auth/presentation/providers/auth_provider.dart';

// ============================================
// IMPORTS PROVIDERS - PRODUITS & CATÉGORIES
// ============================================
import 'features/products/presentation/providers/product_provider.dart';
import 'features/products/presentation/providers/category_provider.dart';
import 'features/products/presentation/providers/brand_provider.dart';

// ============================================
// IMPORTS PROVIDERS - RECHERCHE
// ============================================
import 'features/search/presentation/providers/search_provider.dart';

// ============================================
// IMPORTS PROVIDERS - PANIER & FAVORIS
// ============================================
import 'features/cart/presentation/providers/cart_provider.dart';
import 'features/favorites/presentation/providers/favorite_provider.dart';

// ============================================
// IMPORTS PROVIDERS - COMMANDES & ADRESSES
// ============================================
import 'features/orders/presentation/providers/order_provider.dart';
import 'features/addresses/presentation/providers/address_provider.dart';

// ============================================
// IMPORTS PROVIDERS - PAIEMENT & NOTIFICATIONS
// ============================================
import 'features/payment/presentation/providers/payment_provider.dart';
import 'features/notifications/presentation/providers/notification_provider.dart';

// ============================================
// IMPORTS PROVIDERS - BANNIÈRES & STOCK
// ============================================
import 'features/home/presentation/providers/banner_provider.dart';
import 'features/stores/presentation/providers/store_provider.dart';
import 'features/stock/presentation/providers/stock_provider.dart';

// ============================================
// IMPORTS PROVIDERS - LEGAL
// ============================================
import 'features/legal/presentation/providers/legal_provider.dart';

// ============================================
// IMPORTS PROVIDERS - SUPPORT
// ============================================
import 'features/support/presentation/providers/support_provider.dart';

// ============================================
// IMPORTS PROVIDERS - ADMIN
// ============================================
import 'features/admin/presentation/providers/admin_dashboard_provider.dart';
import 'features/admin/presentation/providers/admin_product_provider.dart';
import 'features/admin/presentation/providers/admin_category_provider.dart';
import 'features/admin/presentation/providers/admin_brand_provider.dart';
import 'features/admin/presentation/providers/admin_order_provider.dart';
import 'features/admin/presentation/providers/admin_user_provider.dart';
import 'features/admin/presentation/providers/admin_stock_provider.dart';
import 'features/admin/presentation/providers/admin_promotion_provider.dart';
import 'features/admin/presentation/providers/admin_review_provider.dart';
import 'features/admin/presentation/providers/admin_setting_provider.dart';
import 'features/admin/presentation/providers/admin_stats_provider.dart';
import 'features/admin/presentation/providers/admin_notification_provider.dart';
import 'features/admin/presentation/providers/logefacile_admin_provider.dart';
import 'features/owner_dashboard/presentation/providers/owner_dashboard_provider.dart';

// ============================================
// IMPORTS PROVIDERS - SELLER (VENDEUR)
// ============================================
import 'features/seller/presentation/providers/seller_dashboard_provider.dart';
import 'features/seller/presentation/providers/seller_product_provider.dart';
import 'features/seller/presentation/providers/seller_review_provider.dart';
import 'features/seller/presentation/providers/seller_stock_provider.dart';
import 'features/seller/presentation/providers/seller_profile_provider.dart';
import 'features/seller/presentation/providers/seller_notification_provider.dart';
import 'features/seller/presentation/providers/seller_payout_provider.dart';

import 'features/seller/presentation/providers/seller_stats_provider.dart';
import 'features/seller/presentation/providers/seller_order_provider.dart';
import 'features/driver/presentation/providers/driver_provider.dart';
import 'features/listings/presentation/providers/listing_provider.dart';
import 'features/listings/presentation/providers/public_listing_provider.dart';
import 'features/listings/presentation/providers/listing_favorite_provider.dart';
import 'features/owners/presentation/providers/public_owner_provider.dart';
import 'features/preferences/presentation/providers/preferences_provider.dart';
import 'features/profile/presentation/providers/profile_summary_provider.dart';
import 'features/reviews/presentation/providers/listing_reviews_provider.dart';
import 'features/reviews/presentation/providers/owner_reviews_provider.dart';
import 'features/visits/presentation/providers/visit_provider.dart';

// ============================================
// POINT D'ENTRÉE
// ============================================

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // ============================================
  // INITIALISATION DU CLIENT HTTP
  // ============================================
  ApiClient().init();

  // ============================================
  // INITIALISATION DU PROVIDER D'AUTHENTIFICATION
  // ============================================
  final authProvider = AuthProvider();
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
              authenticated: auth.isAuthenticated,
              userId: auth.user?.id,
            );
            return provider;
          },
        ),
        ChangeNotifierProvider<DriverProvider>(create: (_) => DriverProvider()),

        // ============================================
        // CATALOGUE (CLIENT)
        // ============================================
        ChangeNotifierProvider<ProductProvider>(
          create: (_) => ProductProvider(),
        ),
        ChangeNotifierProvider<CategoryProvider>(
          create: (_) => CategoryProvider(),
        ),
        ChangeNotifierProvider<BrandProvider>(create: (_) => BrandProvider()),
        ChangeNotifierProvider<StoreProvider>(create: (_) => StoreProvider()),
        ChangeNotifierProvider<SearchProvider>(create: (_) => SearchProvider()),

        // ============================================
        // PANIER & FAVORIS
        // ============================================
        ChangeNotifierProvider<CartProvider>(create: (_) => CartProvider()),
        ChangeNotifierProvider<FavoriteProvider>(
          create: (_) => FavoriteProvider(),
        ),

        // ============================================
        // COMMANDES & ADRESSES
        // ============================================
        ChangeNotifierProvider<OrderProvider>(create: (_) => OrderProvider()),
        ChangeNotifierProvider<AddressProvider>(
          create: (_) => AddressProvider(),
        ),

        // ============================================
        // PAIEMENT
        // ============================================
        ChangeNotifierProvider<PaymentProvider>(
          create: (_) => PaymentProvider(),
        ),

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
        // BANNIÈRES & STOCK
        // ============================================
        ChangeNotifierProvider<BannerProvider>(create: (_) => BannerProvider()),
        ChangeNotifierProvider<StockProvider>(create: (_) => StockProvider()),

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
        ChangeNotifierProvider<AdminDashboardProvider>(
          create: (_) => AdminDashboardProvider(),
        ),
        ChangeNotifierProvider<LogeFacileAdminProvider>(
          create: (_) => LogeFacileAdminProvider(),
        ),
        ChangeNotifierProvider<AdminProductProvider>(
          create: (_) => AdminProductProvider(),
        ),
        ChangeNotifierProvider<AdminCategoryProvider>(
          create: (_) => AdminCategoryProvider(),
        ),
        ChangeNotifierProvider<AdminBrandProvider>(
          create: (_) => AdminBrandProvider(),
        ),
        ChangeNotifierProvider<AdminOrderProvider>(
          create: (_) => AdminOrderProvider(),
        ),
        ChangeNotifierProvider<AdminUserProvider>(
          create: (_) => AdminUserProvider(),
        ),
        ChangeNotifierProvider<AdminStockProvider>(
          create: (_) => AdminStockProvider(),
        ),
        ChangeNotifierProvider<AdminPromotionProvider>(
          create: (_) => AdminPromotionProvider(),
        ),
        ChangeNotifierProvider<AdminReviewProvider>(
          create: (_) => AdminReviewProvider(),
        ),
        ChangeNotifierProvider<AdminSettingProvider>(
          create: (_) => AdminSettingProvider(),
        ),
        ChangeNotifierProvider<AdminStatsProvider>(
          create: (_) => AdminStatsProvider(),
        ),
        ChangeNotifierProvider<AdminNotificationProvider>(
          create: (_) => AdminNotificationProvider(),
        ),

        // ============================================
        // SELLER (VENDEUR)
        // ============================================
        ChangeNotifierProvider<SellerDashboardProvider>(
          create: (_) => SellerDashboardProvider(),
        ),
        ChangeNotifierProvider<SellerProductProvider>(
          create: (_) => SellerProductProvider(),
        ),
        ChangeNotifierProvider<SellerOrderProvider>(
          create: (_) => SellerOrderProvider(),
        ),
        ChangeNotifierProvider<SellerReviewProvider>(
          create: (_) => SellerReviewProvider(),
        ),
        ChangeNotifierProvider<SellerStockProvider>(
          create: (_) => SellerStockProvider(),
        ),
        ChangeNotifierProvider<SellerStatsProvider>(
          create: (_) => SellerStatsProvider(),
        ),
        ChangeNotifierProvider<SellerPayoutProvider>(
          create: (_) => SellerPayoutProvider(),
        ),
        ChangeNotifierProvider<SellerProfileProvider>(
          create: (_) => SellerProfileProvider(),
        ),
        ChangeNotifierProvider<SellerNotificationProvider>(
          create: (_) => SellerNotificationProvider(),
        ),
        ChangeNotifierProvider<ListingProvider>(
          create: (_) => ListingProvider(),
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
      // APPLICATION SHOPPRO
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
        builder: (context, child) {
          final theme = Theme.of(context);
          final isDark = theme.brightness == Brightness.dark;
          return AnnotatedRegion<SystemUiOverlayStyle>(
            value: SystemUiOverlayStyle(
              statusBarColor: Colors.transparent,
              statusBarIconBrightness:
                  isDark ? Brightness.light : Brightness.dark,
              statusBarBrightness:
                  isDark ? Brightness.dark : Brightness.light,
              systemNavigationBarColor: theme.scaffoldBackgroundColor,
              systemNavigationBarIconBrightness:
                  isDark ? Brightness.light : Brightness.dark,
              systemNavigationBarDividerColor:
                  theme.colorScheme.outlineVariant,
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
