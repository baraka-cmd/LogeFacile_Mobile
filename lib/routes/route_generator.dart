// ignore_for_file: deprecated_member_use

// ============================================
// GÉNÉRATEUR DE ROUTES AVEC PROTECTION
// ============================================
// Gère la navigation, les paramètres et la
// protection des routes selon le rôle utilisateur.
// ============================================

// ============================================
// IMPORTS FLUTTER
// ============================================
import 'package:flutter/material.dart';

// ============================================
// IMPORTS ROUTES
// ============================================
import 'app_routes.dart';
import 'role_route_guard.dart';

// ============================================
// IMPORTS AUTH
// ============================================
import '../features/auth/presentation/pages/splash_screen.dart';
import '../features/auth/presentation/pages/onboarding_screen.dart';
import '../features/auth/presentation/pages/login_screen.dart';
import '../features/auth/presentation/pages/register_screen.dart';
import '../features/auth/presentation/pages/registration_type_screen.dart';
import '../features/auth/presentation/pages/forgot_password_screen.dart';

// ============================================
// IMPORTS HOME
// ============================================
import '../features/home/presentation/pages/home_screen.dart';

// ============================================
// IMPORTS PRODUITS
// ============================================
import '../features/products/presentation/pages/product_detail_screen.dart';
import '../features/products/presentation/pages/product_list_screen.dart';
import '../features/products/presentation/pages/product_grid_screen.dart';
import '../features/products/domain/entities/product.dart';

// ============================================
// IMPORTS BOUTIQUES
// ============================================
import '../features/stores/presentation/pages/store_detail_screen.dart';
import '../features/stores/presentation/pages/stores_screen.dart';
import '../features/owners/presentation/pages/owner_detail_screen.dart';
import '../features/owners/presentation/pages/owners_screen.dart';

// ============================================
// IMPORTS CATÉGORIES
// ============================================
import '../features/categories/presentation/pages/category_detail_screen.dart';
import '../features/categories/presentation/pages/category_list_screen.dart';

// ============================================
// IMPORTS RECHERCHE
// ============================================
import '../features/search/presentation/pages/search_screen.dart';

// ============================================
// IMPORTS PANIER & COMMANDES
// ============================================
import '../features/cart/presentation/pages/cart_screen.dart';
import '../features/favorites/presentation/pages/favorites_screen.dart';
import '../features/orders/presentation/pages/orders_screen.dart';
import '../features/orders/presentation/pages/order_detail_screen.dart';
import '../features/orders/presentation/pages/checkout_screen.dart';

// ============================================
// IMPORTS PROFIL
// ============================================
import '../features/profile/presentation/pages/profile_screen.dart';
import '../features/profile/presentation/pages/edit_profile_screen.dart';
import '../features/profile/presentation/pages/change_password_screen.dart';
import '../features/preferences/presentation/pages/preferences_screen.dart';

// ============================================
// IMPORTS ADRESSES & PAIEMENT
// ============================================
import '../features/addresses/presentation/pages/address_list_screen.dart';
import '../features/addresses/presentation/pages/address_form_screen.dart';
import '../features/payment/presentation/pages/payment_screen.dart';

// ============================================
// IMPORTS NOTIFICATIONS & STOCK
// ============================================
import '../features/notifications/presentation/pages/notifications_screen.dart';
import '../features/stock/presentation/pages/stock_detail_screen.dart';

// ============================================
// IMPORTS ADMIN - DASHBOARD
// ============================================
import '../features/admin/presentation/pages/logefacile_admin_dashboard_screen.dart';
import '../features/admin/presentation/pages/admin_listing_detail_screen.dart';
import '../features/admin/presentation/pages/admin_stats_screen.dart';
import '../features/admin/presentation/pages/admin_sales_report_screen.dart';
import '../features/admin/presentation/pages/admin_real_estate_reports_screen.dart';
import '../features/admin/presentation/pages/admin_listing_reports_screen.dart';
import '../features/admin/presentation/pages/admin_support_screens.dart';
import '../features/admin/presentation/pages/admin_owner_verifications_screen.dart';
import '../features/admin/visits/presentation/screens/admin_visits_screen.dart';
import '../features/admin/visits/presentation/screens/admin_visit_detail_screen.dart';
import '../features/admin/visits/presentation/screens/admin_visit_disputes_screen.dart';
import '../features/admin/visits/presentation/screens/admin_visit_dispute_detail_screen.dart';
import '../features/admin/reviews/presentation/screens/admin_listing_reviews_screen.dart';
import '../features/admin/reviews/presentation/screens/admin_listing_review_detail_screen.dart';
import '../features/owner_verification/presentation/owner_verification_screen.dart';
import '../features/visits/presentation/pages/participant_visit_disputes_screen.dart';
import '../features/visits/presentation/pages/participant_visit_dispute_detail_screen.dart';
import '../features/admin/presentation/pages/admin_notifications_screen.dart';
import '../features/admin/presentation/pages/admin_notification_campaigns_screen.dart';
import '../features/admin/presentation/pages/admin_audit_screen.dart';
import '../features/admin/presentation/pages/admin_legal_screen.dart';
import '../features/admin/presentation/pages/admin_faq_screen.dart';

// ============================================
// IMPORTS ADMIN - PRODUITS & CATÉGORIES & MARQUES
// ============================================
import '../features/admin/presentation/pages/admin_products_screen.dart';
import '../features/admin/presentation/pages/admin_product_form_screen.dart';
import '../features/admin/presentation/pages/admin_categories_screen.dart';
import '../features/admin/presentation/pages/admin_category_form_screen.dart';
import '../features/admin/presentation/pages/admin_brands_screen.dart';
import '../features/admin/presentation/pages/admin_brand_form_screen.dart';

// ============================================
// IMPORTS ADMIN - COMMANDES & UTILISATEURS
// ============================================
import '../features/admin/presentation/pages/admin_orders_screen.dart';
import '../features/admin/presentation/pages/admin_order_detail_screen.dart';
import '../features/admin/presentation/pages/admin_user_detail_screen.dart';

// ============================================
// IMPORTS ADMIN - STOCKS & PROMOTIONS
// ============================================
import '../features/admin/presentation/pages/admin_stocks_screen.dart';
import '../features/admin/presentation/pages/admin_promotions_screen.dart';
import '../features/admin/presentation/pages/admin_promotion_form_screen.dart';

// ============================================
// IMPORTS ADMIN - AVIS & BANNIÈRES & PARAMÈTRES
// ============================================
import '../features/admin/presentation/pages/admin_reviews_screen.dart';
import '../features/admin/presentation/pages/admin_banners_screen.dart';
import '../features/admin/presentation/pages/admin_banner_form_screen.dart';
import '../features/admin/presentation/pages/admin_settings_screen.dart';

// ============================================
// IMPORTS SUPPORT & DOCUMENTS LÉGAUX
// ============================================
import '../features/legal/presentation/pages/about_screen.dart';
import '../features/legal/presentation/pages/legal_documents_screen.dart';
import '../features/legal/presentation/pages/privacy_policy_screen.dart';
import '../features/legal/presentation/pages/terms_conditions_screen.dart';

import '../features/support/presentation/pages/support_screen.dart';
import '../features/support/presentation/pages/faq_screen.dart';
import '../features/support/presentation/pages/contact_us_screen.dart';
import '../features/support/presentation/pages/my_tickets_screen.dart';
import '../features/support/presentation/pages/ticket_detail_screen.dart';

import '../features/products/presentation/pages/all_reviews_screen.dart';
import '../features/admin/presentation/pages/admin_user_create_screen.dart';
import '../features/admin/presentation/pages/admin_sellers_screen.dart';
import '../features/admin/presentation/pages/admin_kyc_screen.dart';
import '../features/admin/presentation/pages/admin_access_screen.dart';
import '../features/admin/presentation/pages/admin_review_detail_screen.dart';

import '../features/seller/presentation/pages/seller_dashboard_screen.dart';
import '../features/seller/presentation/pages/seller_products_screen.dart';
import '../features/seller/presentation/pages/seller_product_form_screen.dart';
import '../features/seller/domain/entities/seller_product.dart';
import '../features/seller/presentation/pages/seller_product_detail_screen.dart';

import '../features/seller/presentation/pages/seller_orders_screen.dart';
import '../features/seller/presentation/pages/seller_order_detail_screen.dart';
import '../features/seller/presentation/pages/seller_reviews_screen.dart';
import '../features/seller/presentation/pages/seller_stocks_screen.dart';
import '../features/seller/presentation/pages/seller_stats_screen.dart';
import '../features/seller/presentation/pages/seller_account_profile_screen.dart';
import '../features/seller/presentation/pages/seller_profile_screen.dart';

import '../features/seller/presentation/pages/seller_notifications_screen.dart';
import '../features/seller/presentation/pages/seller_payouts_screen.dart';
import '../features/driver/presentation/pages/driver_dashboard_screen.dart';
import '../features/listings/presentation/pages/my_listings_screen.dart';
import '../features/listings/presentation/pages/listing_form_screen.dart';
import '../features/listings/domain/entities/listing.dart';
import '../features/listings/presentation/pages/listing_detail_screen.dart';
import '../features/listings/presentation/pages/listing_favorites_screen.dart';
import '../features/listings/presentation/pages/listing_search_screen.dart';
import '../features/owner_dashboard/presentation/pages/owner_dashboard_screen.dart';
import '../features/visits/presentation/pages/visit_list_screen.dart';
import '../features/visits/presentation/pages/visit_detail_screen.dart';
import '../features/reviews/presentation/pages/owner_reviews_screen.dart';
import '../features/reviews/presentation/pages/owner_review_detail_screen.dart';
import '../features/reviews/presentation/pages/listing_reviews_screen.dart';

// ============================================
// CLASSE PRINCIPALE
// ============================================

class RouteGenerator {
  /// Routes héritées SHOPPRO : elles restent compilables pour préserver
  /// l'historique, mais ne sont plus accessibles dans LogeFacile.
  static const Set<String> _disabledLegacyCommerceRoutes = {
    AppRoutes.driverDashboard,
    AppRoutes.cart,
    AppRoutes.checkout,
    AppRoutes.orders,
    AppRoutes.orderDetail,
    AppRoutes.favorites,
    AppRoutes.addresses,
    AppRoutes.addressForm,
    AppRoutes.payment,
    AppRoutes.stockDetail,
    AppRoutes.productDetail,
    AppRoutes.stores,
    AppRoutes.storeDetail,
    AppRoutes.productList,
    AppRoutes.productGrid,
    AppRoutes.categoryDetail,
    AppRoutes.categoryList,
    AppRoutes.allReviews,
    AppRoutes.adminStats,
    AppRoutes.adminSalesReport,
    AppRoutes.adminProducts,
    AppRoutes.adminProductForm,
    AppRoutes.adminCategories,
    AppRoutes.adminCategoryForm,
    AppRoutes.adminBrands,
    AppRoutes.adminBrandForm,
    AppRoutes.adminOrders,
    AppRoutes.adminOrderDetail,
    AppRoutes.adminSellers,
    AppRoutes.adminSellerDetail,
    AppRoutes.adminKyc,
    AppRoutes.adminKycDetail,
    AppRoutes.adminStocks,
    AppRoutes.adminPromotions,
    AppRoutes.adminPromotionForm,
    AppRoutes.adminReviews,
    AppRoutes.adminReviewDetail,
    AppRoutes.sellerDashboard,
    AppRoutes.sellerProducts,
    AppRoutes.sellerProductForm,
    AppRoutes.sellerProductDetail,
    AppRoutes.sellerOrders,
    AppRoutes.sellerOrderDetail,
    AppRoutes.sellerStats,
    AppRoutes.sellerAccountProfile,
    AppRoutes.sellerProfile,
    AppRoutes.sellerNotifications,
    AppRoutes.sellerReviews,
    AppRoutes.sellerPayouts,
    AppRoutes.sellerStocks,
  };

  /// Modules immobiliers dont les endpoints ne sont pas encore présents dans
  /// la branche API consolidée. Ne pas exposer des écrans qui retourneraient
  /// systématiquement 404 ou des données simulées.
  static const Set<String> _awaitingApiIntegrationRoutes = {
    // Les endpoints de vérification propriétaire sont référencés dans
    // routes/api.php, mais leur contrôleur n'existe pas encore dans l'API.
    AppRoutes.adminOwnerVerifications,
    AppRoutes.adminOwnerVerificationDetail,
    AppRoutes.ownerVerification,

    // Les litiges de visite n'ont pas encore de routes dans l'API consolidée.
    AppRoutes.adminVisitDisputes,
    AppRoutes.adminVisitDisputeDetail,
    AppRoutes.visitDisputes,
    AppRoutes.visitDisputeDetail,

    // Les signalements d'annonces (distincts des avis) ne sont pas exposés.
    AppRoutes.adminListingReports,
  };

  /// Routes de commerce héritées du projet source SHOPPRO.
  /// Elles restent déclarées pour compatibilité de compilation, mais ne sont
  /// plus accessibles dans LogeFacile.
  static const Set<String> _disabledLegacyRoutes = {
    AppRoutes.favorites,
    AppRoutes.cart,
    AppRoutes.checkout,
    AppRoutes.orders,
    AppRoutes.orderDetail,
    AppRoutes.orderTracking,
    AppRoutes.addresses,
    AppRoutes.addressForm,
    AppRoutes.productList,
    AppRoutes.productDetail,
    AppRoutes.productGrid,
    AppRoutes.stores,
    AppRoutes.storeDetail,
    AppRoutes.categoryList,
    AppRoutes.categoryDetail,
    AppRoutes.payment,
    AppRoutes.paymentSuccess,
    AppRoutes.stockDetail,
    AppRoutes.refundPolicy,
    AppRoutes.shippingPolicy,
    AppRoutes.adminStats,
    AppRoutes.adminSalesReport,
    AppRoutes.adminMarketplaceReports,
    AppRoutes.adminProducts,
    AppRoutes.adminProductForm,
    AppRoutes.adminCategories,
    AppRoutes.adminCategoryForm,
    AppRoutes.adminBrands,
    AppRoutes.adminBrandForm,
    AppRoutes.adminOrders,
    AppRoutes.adminOrderDetail,
    AppRoutes.adminSellers,
    AppRoutes.adminSellerDetail,
    AppRoutes.adminKyc,
    AppRoutes.adminKycDetail,
    AppRoutes.adminStocks,
    AppRoutes.adminStockMovements,
    AppRoutes.adminPromotions,
    AppRoutes.adminPromotionForm,
    AppRoutes.adminReviews,
    AppRoutes.adminReviewDetail,
    AppRoutes.adminUserDetail,
    AppRoutes.adminUserCreate,
    AppRoutes.sellerDashboard,
    AppRoutes.sellerProducts,
    AppRoutes.sellerProductDetail,
    AppRoutes.sellerProductForm,
    AppRoutes.sellerPayouts,
    AppRoutes.sellerOrders,
    AppRoutes.sellerOrderDetail,
    AppRoutes.sellerReviews,
    AppRoutes.sellerStocks,
    AppRoutes.sellerStats,
    AppRoutes.sellerAccountProfile,
    AppRoutes.sellerProfile,
    AppRoutes.sellerNotifications,
    AppRoutes.driverDashboard,
    AppRoutes.allReviews,
  };

  // ============================================
  // GÉNÉRATION DES ROUTES
  // ============================================

  static Route<dynamic>? generate(RouteSettings settings) {
    if (_disabledLegacyCommerceRoutes.contains(settings.name)) {
      return _buildRoute(
        settings: settings,
        page: const _LegacyCommerceDisabledScreen(),
      );
    }
    if (_awaitingApiIntegrationRoutes.contains(settings.name)) {
      return _buildRoute(
        settings: settings,
        page: const _ModuleUnavailableScreen(
          message:
              'Ce module sera activé après intégration et validation de ses endpoints dans l’API LogeFacile.',
        ),
      );
    }
    final routeName = settings.name;
    if (_disabledLegacyRoutes.contains(routeName)) {
      return _buildRoute(
        settings: settings,
        page: const _LegacyCommerceDisabledScreen(),
      );
    }
    final arguments = settings.arguments as Map<String, dynamic>?;

    switch (routeName) {
      // ============================================
      // 🚀 ROUTES DE DÉMARRAGE (publiques)
      // ============================================
      case AppRoutes.splash:
        return _buildRoute(settings: settings, page: const SplashScreen());

      case AppRoutes.onboarding:
        return _buildRoute(settings: settings, page: const OnboardingScreen());

      // ============================================
      // 🔐 ROUTES AUTHENTIFICATION (publiques)
      // ============================================
      case AppRoutes.login:
        return _buildRoute(settings: settings, page: const LoginScreen());

      case AppRoutes.register:
        return _buildRoute(
          settings: settings,
          page: const RegistrationTypeScreen(),
        );

      case AppRoutes.registerClient:
        return _buildRoute(
          settings: settings,
          page: const RegisterScreen(accountType: 'tenant'),
        );

      case AppRoutes.registerSeller:
        return _buildRoute(
          settings: settings,
          page: const RegisterScreen(accountType: 'owner'),
        );

      case AppRoutes.registerTenant:
        return _buildRoute(
          settings: settings,
          page: const RegisterScreen(accountType: 'tenant'),
        );

      case AppRoutes.registerOwner:
        return _buildRoute(
          settings: settings,
          page: const RegisterScreen(accountType: 'owner'),
        );

      case AppRoutes.forgotPassword:
        return _buildRoute(
          settings: settings,
          page: const ForgotPasswordScreen(),
        );

      // ============================================
      // 🏠 ROUTE HOME
      // ============================================
      case AppRoutes.home:
        return _buildRoute(settings: settings, page: const HomeScreen());

      case AppRoutes.listingList:
        final propertyType = arguments?['propertyType'] as String?;
        final sort = arguments?['sort'] as String? ?? 'recent';
        final sectionTitle = arguments?['title'] as String?;
        return RoleRouteGuard.clientRoute(
          settings: settings,
          page: ListingSearchScreen(
            initialPropertyType: propertyType,
            initialSort: sort,
            sectionTitle: sectionTitle,
          ),
        );

      case AppRoutes.driverDashboard:
        return RoleRouteGuard.deliveryDriverRoute(
          settings: settings,
          page: const DriverDashboardScreen(),
        );

      // ============================================
      // 🧭 ROUTE EXPLORER
      // ============================================
      case AppRoutes.explore:
        return _buildRoute(
          settings: settings,
          page: const ListingSearchScreen(),
        );

      // ============================================
      // 🛒 ROUTE PANIER
      // ============================================
      case AppRoutes.cart:
        return _buildRoute(settings: settings, page: const CartScreen());

      // ============================================
      // 📦 ROUTE CHECKOUT
      // ============================================
      case AppRoutes.checkout:
        return _buildRoute(settings: settings, page: const CheckoutScreen());

      // ============================================
      // 📋 ROUTE COMMANDES
      // ============================================
      case AppRoutes.orders:
        return _buildRoute(settings: settings, page: const OrdersScreen());

      // ============================================
      // 📋 ROUTE DÉTAIL COMMANDE
      // ============================================
      case AppRoutes.orderDetail:
        final args = settings.arguments as Map<String, dynamic>?;
        return _buildRoute(
          settings: settings,
          page: OrderDetailScreen(orderId: args?['order_id'] as int? ?? 0),
        );

      // ============================================
      // ❤️ ROUTE FAVORIS
      // ============================================
      case AppRoutes.favorites:
        return _buildRoute(settings: settings, page: const FavoritesScreen());

      // ============================================
      // 👤 ROUTE PROFIL
      // ============================================
      case AppRoutes.profile:
        return _buildRoute(settings: settings, page: const ProfileScreen());

      case AppRoutes.preferences:
        return _buildRoute(settings: settings, page: const PreferencesScreen());

      // ============================================
      // 👤 ROUTE ÉDITION PROFIL
      // ============================================
      case AppRoutes.editProfile:
        return _buildRoute(settings: settings, page: const EditProfileScreen());

      // ============================================
      // 🔒 ROUTE CHANGEMENT MOT DE PASSE
      // ============================================
      case AppRoutes.changePassword:
        return _buildRoute(
          settings: settings,
          page: const ChangePasswordScreen(),
        );

      // ============================================
      // 📍 ROUTE ADRESSES
      // ============================================
      case AppRoutes.addresses:
        return _buildRoute(settings: settings, page: const AddressListScreen());

      // ============================================
      // 📍 ROUTE FORMULAIRE ADRESSE
      // ============================================
      case AppRoutes.addressForm:
        return _buildRoute(settings: settings, page: const AddressFormScreen());

      // ============================================
      // 💳 ROUTE PAIEMENT
      // ============================================
      case AppRoutes.payment:
        return _buildRoute(
          settings: settings,
          page: PaymentScreen(order: arguments?['order']),
        );

      // ============================================
      // 🔔 ROUTE NOTIFICATIONS
      // ============================================
      case AppRoutes.notifications:
        return _buildRoute(
          settings: settings,
          page: const NotificationsScreen(),
        );

      // ============================================
      // 📦 ROUTE STOCK
      // ============================================
      case AppRoutes.stockDetail:
        return _buildRoute(
          settings: settings,
          page: StockDetailScreen(stockId: arguments?['stock_id'] as int? ?? 0),
        );

      // ============================================
      // 📦 ROUTE DÉTAIL PRODUIT
      // ============================================
      case AppRoutes.productDetail:
        final productId = arguments?['product_id'] ?? arguments?['id'] ?? 0;
        return _buildRoute(
          settings: settings,
          page: ProductDetailScreen(
            productId: productId as int,
            initialProduct: arguments?['product'] as Product?,
          ),
        );

      // ============================================
      // 🏪 ROUTES BOUTIQUES
      // ============================================
      case AppRoutes.stores:
        return _buildRoute(settings: settings, page: const StoresScreen());

      case AppRoutes.storeDetail:
        return _buildRoute(
          settings: settings,
          page: StoreDetailScreen(slug: arguments?['slug'] as String? ?? ''),
        );

      // ============================================
      // 📦 ROUTE LISTE PRODUITS
      // ============================================
      case AppRoutes.productList:
        final args = settings.arguments as Map<String, dynamic>?;
        return _buildRoute(
          settings: settings,
          page: ProductListScreen(
            title: args?['title'] ?? 'Produits',
            categoryId: args?['category_id'] as int?,
            brandId: args?['brand_id'] as int?,
            searchQuery: args?['search_query'] as String?,
          ),
        );

      // ============================================
      // 📦 ROUTE GRILLE PRODUITS
      // ============================================
      case AppRoutes.productGrid:
        final args = settings.arguments as Map<String, dynamic>?;
        return _buildRoute(
          settings: settings,
          page: ProductGridScreen(
            title: args?['title'] ?? 'Produits',
            categoryId: args?['category_id'] as int?,
            brandId: args?['brand_id'] as int?,
            searchQuery: args?['search_query'] as String?,
          ),
        );

      // ============================================
      // 🏷️ ROUTE DÉTAIL CATÉGORIE
      // ============================================
      case AppRoutes.categoryDetail:
        final args = settings.arguments as Map<String, dynamic>?;
        return _buildRoute(
          settings: settings,
          page: CategoryDetailScreen(
            categoryId: args?['category_id'] as int? ?? 0,
            categoryName: args?['category_name'] as String? ?? 'Catégorie',
          ),
        );

      // ============================================
      // 🏷️ ROUTE LISTE CATÉGORIES
      // ============================================
      case AppRoutes.categoryList:
        return _buildRoute(
          settings: settings,
          page: const CategoryListScreen(),
        );

      // ============================================
      // 🔍 ROUTE RECHERCHE
      // ============================================
      case AppRoutes.search:
        return _buildRoute(
          settings: settings,
          page: SearchScreen(initialQuery: arguments?['query'] as String?),
        );

      case AppRoutes.allReviews:
        final args = settings.arguments as Map<String, dynamic>?;
        return _buildRoute(
          settings: settings,
          page: AllReviewsScreen(
            productId: args?['product_id'] as int? ?? 0,
            productName: args?['product_name'] as String? ?? '',
            averageRating: (args?['average_rating'] as num?)?.toDouble() ?? 0,
            totalReviews: args?['total_reviews'] as int? ?? 0,
          ),
        );
      // ============================================
      // 🆘 ROUTE AIDE & SUPPORT
      // ============================================
      case AppRoutes.support:
        return _buildRoute(settings: settings, page: const SupportScreen());

      case AppRoutes.faq:
        return _buildRoute(settings: settings, page: const FaqScreen());

      case AppRoutes.contactUs:
        return _buildRoute(settings: settings, page: const ContactUsScreen());

      case AppRoutes.myTickets:
        return _buildRoute(settings: settings, page: const MyTicketsScreen());

      case AppRoutes.ticketDetail:
        final args = settings.arguments as Map<String, dynamic>?;
        return _buildRoute(
          settings: settings,
          page: TicketDetailScreen(ticketId: args?['ticket_id'] as int? ?? 0),
        );

      case AppRoutes.adminUserCreate:
        return _buildRoute(
          settings: settings,
          page: const AdminUserCreateScreen(),
        );

      case AppRoutes.adminReviewDetail:
        final args = settings.arguments as Map<String, dynamic>?;
        return _buildRoute(
          settings: settings,
          page: AdminReviewDetailScreen(
            reviewId: args?['review_id'] as int? ?? 0,
          ),
        );
      // ============================================
      // ⚖️ DOCUMENTS LÉGAUX
      // ============================================

      case AppRoutes.termsConditions:
        return _buildRoute(
          settings: settings,
          page: const TermsConditionsScreen(),
        );
      case AppRoutes.legalDocuments:
        return _buildRoute(
          settings: settings,
          page: const LegalDocumentsScreen(),
        );


      case AppRoutes.privacyPolicy:
        return _buildRoute(
          settings: settings,
          page: const PrivacyPolicyScreen(),
        );

      case AppRoutes.about:
        return _buildRoute(settings: settings, page: const AboutScreen());

      // ============================================
      // 👑 ROUTE ADMIN - DASHBOARD
      // ============================================
      case AppRoutes.adminDashboard:
        return RoleRouteGuard.adminRoute(
          settings: settings,
          page: const LogeFacileAdminDashboardScreen(),
        );

      case AppRoutes.adminListingDetail:
        final listingId = arguments?['listingId'] as int?;
        if (listingId == null) {
          return _buildRoute(
            settings: settings,
            page: const Scaffold(body: Center(child: Text('Annonce invalide'))),
          );
        }
        return RoleRouteGuard.adminRoute(
          settings: settings,
          page: AdminListingDetailScreen(listingId: listingId),
        );

      // ============================================
      // 👑 ROUTE ADMIN - STATISTIQUES
      // ============================================
      case AppRoutes.adminStats:
        return _buildRoute(settings: settings, page: const AdminStatsScreen());

      // ============================================
      // 👑 ROUTE ADMIN - RAPPORT VENTES
      // ============================================
      case AppRoutes.adminSalesReport:
        return _buildRoute(
          settings: settings,
          page: const AdminSalesReportScreen(),
        );

      case AppRoutes.adminMarketplaceReports:
        return _buildRoute(
          settings: settings,
          page: const AdminRealEstateReportsScreen(),
        );
      
      case AppRoutes.adminListings:
        return _buildRoute(
          settings: settings,
          page: const LogeFacileAdminDashboardScreen(initialTab: 2),
        );

      case AppRoutes.adminListingReports:
        return _buildRoute(
          settings: settings,
          page: const AdminListingReportsScreen(),
        );

      case AppRoutes.adminSupportInbox:
        return _buildRoute(
          settings: settings,
          page: const AdminSupportInboxScreen(),
        );

      case AppRoutes.adminSupportDetail:
        return _buildRoute(
          settings: settings,
          page: AdminSupportDetailScreen(
            ticketId: arguments?['ticket_id'] as int? ?? 0,
          ),
        );


      // ============================================
      // 👑 ROUTE ADMIN - NOTIFICATIONS
      // ============================================
      case AppRoutes.adminNotifications:
        return _buildRoute(
          settings: settings,
          page: const AdminNotificationsScreen(),
        );

      case AppRoutes.adminNotificationCampaigns:
        return _buildRoute(
          settings: settings,
          page: const AdminNotificationCampaignsScreen(),
        );

      case AppRoutes.adminAudit:
        return _buildRoute(settings: settings, page: const AdminAuditScreen());

      case AppRoutes.adminLegal:
        return _buildRoute(settings: settings, page: const AdminLegalScreen());

      case AppRoutes.adminFaq:
        return _buildRoute(settings: settings, page: const AdminFaqScreen());

      // ============================================
      // 👑 ROUTE ADMIN - PRODUITS
      // ============================================
      case AppRoutes.adminProducts:
        return _buildRoute(
          settings: settings,
          page: const AdminProductsScreen(),
        );

      // ============================================
      // 👑 ROUTE ADMIN - FORMULAIRE PRODUIT
      // ============================================
      case AppRoutes.adminProductForm:
        return _buildRoute(
          settings: settings,
          page: AdminProductFormScreen(
            productId: arguments?['product_id'] as int?,
          ),
        );

      // ============================================
      // 👑 ROUTE ADMIN - CATÉGORIES
      // ============================================
      case AppRoutes.adminCategories:
        return _buildRoute(
          settings: settings,
          page: const AdminCategoriesScreen(),
        );

      // ============================================
      // 👑 ROUTE ADMIN - FORMULAIRE CATÉGORIE
      // ============================================
      case AppRoutes.adminCategoryForm:
        return _buildRoute(
          settings: settings,
          page: AdminCategoryFormScreen(
            categoryId: arguments?['category_id'] as int?,
          ),
        );

      // ============================================
      // 👑 ROUTE ADMIN - MARQUES
      // ============================================
      case AppRoutes.adminBrands:
        return _buildRoute(settings: settings, page: const AdminBrandsScreen());

      // ============================================
      // 👑 ROUTE ADMIN - FORMULAIRE MARQUE
      // ============================================
      case AppRoutes.adminBrandForm:
        return _buildRoute(
          settings: settings,
          page: AdminBrandFormScreen(brandId: arguments?['brand_id'] as int?),
        );

      // ============================================
      // 👑 ROUTE ADMIN - COMMANDES
      // ============================================
      case AppRoutes.adminOrders:
        return _buildRoute(settings: settings, page: const AdminOrdersScreen());

      // ============================================
      // 👑 ROUTE ADMIN - DÉTAIL COMMANDE
      // ============================================
      case AppRoutes.adminOrderDetail:
        return _buildRoute(
          settings: settings,
          page: AdminOrderDetailScreen(
            orderId: arguments?['order_id'] as int? ?? 0,
          ),
        );

      // ============================================
      // 👑 ROUTE ADMIN - UTILISATEURS
      // ============================================
      case AppRoutes.adminUsers:
        return _buildRoute(
          settings: settings,
          page: const LogeFacileAdminDashboardScreen(initialTab: 1),
        );

      case AppRoutes.adminSellers:
        return _buildRoute(
          settings: settings,
          page: const AdminSellersScreen(),
        );

      case AppRoutes.adminSellerDetail:
        return _buildRoute(
          settings: settings,
          page: AdminSellerDetailScreen(
            sellerId: arguments?['seller_id'] as int? ?? 0,
          ),
        );


      case AppRoutes.adminOwnerVerifications:
        return _buildRoute(
          settings: settings,
          page: const AdminOwnerVerificationsScreen(),
        );

      case AppRoutes.adminOwnerVerificationDetail:
        return _buildRoute(
          settings: settings,
          page: AdminOwnerVerificationDetailScreen(
            caseId: arguments?['case_id'] as int? ?? 0,
          ),
        );

      // Anciennes routes KYC vendeur désactivées dans LogeFacile.
      case AppRoutes.adminKyc:
      case AppRoutes.adminKycDetail:
        return _buildRoute(
          settings: settings,
          page: const _LegacyCommerceDisabledScreen(),
        );


      case AppRoutes.adminVisits:
        return _buildRoute(
          settings: settings,
          page: const AdminVisitsScreen(),
        );

      case AppRoutes.adminVisitDetail:
        return _buildRoute(
          settings: settings,
          page: AdminVisitDetailScreen(
            visitId: arguments?['visit_id'] as int? ?? 0,
          ),
        );

      case AppRoutes.adminVisitDisputes:
        return _buildRoute(
          settings: settings,
          page: AdminVisitDisputesScreen(
            visitId: arguments?['visit_id'] as int?,
          ),
        );

      case AppRoutes.adminVisitDisputeDetail:
        return _buildRoute(
          settings: settings,
          page: AdminVisitDisputeDetailScreen(
            disputeId: arguments?['dispute_id'] as int? ?? 0,
          ),
        );
      case AppRoutes.adminAccess:
        return _buildRoute(settings: settings, page: const AdminAccessScreen());

      // ============================================
      // 👑 ROUTE ADMIN - DÉTAIL UTILISATEUR
      // ============================================
      case AppRoutes.adminUserDetail:
        return _buildRoute(
          settings: settings,
          page: AdminUserDetailScreen(
            userId: arguments?['user_id'] as int? ?? 0,
          ),
        );

      // ============================================
      // 👑 ROUTE ADMIN - STOCKS
      // ============================================
      case AppRoutes.adminStocks:
        return _buildRoute(settings: settings, page: const AdminStocksScreen());

      // ============================================
      // 👑 ROUTE ADMIN - PROMOTIONS
      // ============================================
      case AppRoutes.adminPromotions:
        return _buildRoute(
          settings: settings,
          page: const AdminPromotionsScreen(),
        );

      // ============================================
      // 👑 ROUTE ADMIN - FORMULAIRE PROMOTION
      // ============================================
      case AppRoutes.adminPromotionForm:
        return _buildRoute(
          settings: settings,
          page: AdminPromotionFormScreen(
            promotionId: arguments?['promotion_id'] as int?,
          ),
        );

      // ============================================
      // 👑 ROUTE ADMIN - AVIS
      // ============================================
      case AppRoutes.adminReviews:
        return _buildRoute(
          settings: settings,
          page: const AdminReviewsScreen(),
        );
      case AppRoutes.adminListingReviews:
        return _buildRoute(
          settings: settings,
          page: const AdminListingReviewsScreen(initialTab: 0),
        );

      case AppRoutes.adminListingReviewReports:
        return _buildRoute(
          settings: settings,
          page: const AdminListingReviewsScreen(initialTab: 1),
        );

      case AppRoutes.adminListingReviewDetail:
        return _buildRoute(
          settings: settings,
          page: AdminListingReviewDetailScreen(
            reviewId: arguments?['review_id'] as int? ?? 0,
          ),
        );


      // ============================================
      // 👑 ROUTE ADMIN - BANNIÈRES
      // ============================================
      case AppRoutes.adminBanners:
        return _buildRoute(
          settings: settings,
          page: const AdminBannersScreen(),
        );

      // ============================================
      // 👑 ROUTE ADMIN - FORMULAIRE BANNIÈRE
      // ============================================
      case AppRoutes.adminBannerForm:
        return _buildRoute(
          settings: settings,
          page: AdminBannerFormScreen(
            bannerId: arguments?['banner_id'] as int?,
          ),
        );

      // ============================================
      // 👑 ROUTE ADMIN - PARAMÈTRES
      // ============================================
      case AppRoutes.adminSettings:
        return _buildRoute(
          settings: settings,
          page: const AdminSettingsScreen(),
        );

      // 🏪 ROUTE VENDEUR - DASHBOARD
      // ============================================
      case AppRoutes.sellerDashboard:
        return _buildRoute(
          settings: settings,
          page: const SellerDashboardScreen(),
        );

      case AppRoutes.sellerProducts:
        return _buildRoute(
          settings: settings,
          page: const SellerProductsScreen(),
        );

      case AppRoutes.myListings:
        final availabilityStatus = arguments?['availabilityStatus'] as String?;
        final initialFilter = arguments?['initialFilter'] as String?;
        return RoleRouteGuard.ownerRoute(
          settings: settings,
          page: MyListingsScreen(
            availabilityStatus: availabilityStatus,
            initialFilter: initialFilter,
          ),
        );

      case AppRoutes.listingForm:
        final listing = arguments?['listing'] as Listing?;
        return RoleRouteGuard.ownerRoute(
          settings: settings,
          page: ListingFormScreen(listing: listing),
        );

      case AppRoutes.listingDetail:
        final listingId = arguments?['listingId'] as int?;
        if (listingId == null) {
          return _buildRoute(
            settings: settings,
            page: const Scaffold(body: Center(child: Text('Annonce invalide'))),
          );
        }
        return RoleRouteGuard.clientRoute(
          settings: settings,
          page: ListingDetailScreen(listingId: listingId),
        );

      case AppRoutes.listingReviews:
        final listingId = arguments?['listingId'] as int?;
        final listingTitle = arguments?['listingTitle'] as String?;
        if (listingId == null || listingId <= 0) {
          return _buildRoute(
            settings: settings,
            page: const Scaffold(
              body: Center(child: Text('Logement invalide')),
            ),
          );
        }
        return _buildRoute(
          settings: settings,
          page: ListingReviewsScreen(
            listingId: listingId,
            listingTitle: listingTitle ?? 'Logement',
          ),
        );

      case AppRoutes.listingFavorites:
        return RoleRouteGuard.clientRoute(
          settings: settings,
          page: const ListingFavoritesScreen(),
        );

      case AppRoutes.visits:
        return RoleRouteGuard.clientRoute(
          settings: settings,
          page: const VisitListScreen(ownerMode: false),
        );

      case AppRoutes.ownerVisits:
        final listingId = arguments?['listing_id'] as int?;
        final listingTitle = arguments?['listing_title'] as String?;
        return RoleRouteGuard.ownerRoute(
          settings: settings,
          page: VisitListScreen(
            ownerMode: true,
            listingId: listingId,
            listingTitle: listingTitle,
          ),
        );


      case AppRoutes.visitDisputes:
        final visitId = arguments?['visit_id'] as int? ?? 0;
        final ownerMode = arguments?['owner_mode'] as bool? ?? false;
        final page = ParticipantVisitDisputesScreen(
          visitId: visitId,
          ownerMode: ownerMode,
        );
        return ownerMode
            ? RoleRouteGuard.ownerRoute(settings: settings, page: page)
            : RoleRouteGuard.clientRoute(settings: settings, page: page);

      case AppRoutes.visitDisputeDetail:
        final disputeId = arguments?['dispute_id'] as int? ?? 0;
        final ownerMode = arguments?['owner_mode'] as bool? ?? false;
        final page = ParticipantVisitDisputeDetailScreen(
          disputeId: disputeId,
        );
        return ownerMode
            ? RoleRouteGuard.ownerRoute(settings: settings, page: page)
            : RoleRouteGuard.clientRoute(settings: settings, page: page);

      case AppRoutes.visitDetail:
        final visitId = arguments?['visit_id'] as int?;
        final ownerMode = arguments?['owner_mode'] as bool? ?? false;
        if (visitId == null || visitId <= 0) {
          return _buildRoute(
            settings: settings,
            page: const Scaffold(body: Center(child: Text('Visite invalide'))),
          );
        }
        final page = VisitDetailScreen(visitId: visitId, ownerMode: ownerMode);
        return ownerMode
            ? RoleRouteGuard.ownerRoute(settings: settings, page: page)
            : RoleRouteGuard.clientRoute(settings: settings, page: page);

      case AppRoutes.owners:
        return RoleRouteGuard.clientRoute(
          settings: settings,
          page: const OwnersScreen(),
        );

      case AppRoutes.ownerDetail:
        final ownerId = arguments?['ownerId'] as int?;
        final isOwnerPreview = arguments?['ownerPreview'] as bool? ?? false;
        if (ownerId == null || ownerId <= 0) {
          return _buildRoute(
            settings: settings,
            page: const Scaffold(
              body: Center(child: Text('Propriétaire invalide')),
            ),
          );
        }
        return RoleRouteGuard.clientRoute(
          settings: settings,
          page: OwnerDetailScreen(
            ownerId: ownerId,
            isOwnerPreview: isOwnerPreview,
          ),
        );


      case AppRoutes.ownerVerification:
        return RoleRouteGuard.ownerRoute(
          settings: settings,
          page: const OwnerVerificationScreen(),
        );

      case AppRoutes.ownerDashboard:
        final showOnboarding = arguments?['showOnboarding'] == true;
        return RoleRouteGuard.ownerRoute(
          settings: settings,
          page: OwnerDashboardScreen(showOnboarding: showOnboarding),
        );

      case AppRoutes.ownerReviews:
        final listingId = arguments?['listing_id'] as int?;
        return RoleRouteGuard.ownerRoute(
          settings: settings,
          page: OwnerReviewsScreen(listingId: listingId),
        );

      case AppRoutes.ownerReviewDetail:
        final reviewId = arguments?['review_id'] as int?;
        if (reviewId == null || reviewId <= 0) {
          return _buildRoute(
            settings: settings,
            page: const Scaffold(body: Center(child: Text('Avis invalide'))),
          );
        }
        return RoleRouteGuard.ownerRoute(
          settings: settings,
          page: OwnerReviewDetailScreen(reviewId: reviewId),
        );

      case AppRoutes.sellerProductForm:
        final product = arguments?['product'] as SellerProduct?;
        return _buildRoute(
          settings: settings,
          page: SellerProductFormScreen(product: product),
        );

      case AppRoutes.sellerProductDetail:
        final productId = arguments?['product_id'] as int?;
        if (productId == null || productId <= 0) {
          return _buildRoute(
            settings: settings,
            page: const SellerProductsScreen(),
          );
        }
        return _buildRoute(
          settings: settings,
          page: SellerProductDetailScreen(productId: productId),
        );

      case AppRoutes.sellerOrders:
        return _buildRoute(
          settings: settings,
          page: const SellerOrdersScreen(),
        );

      case AppRoutes.sellerOrderDetail:
        return _buildRoute(
          settings: settings,
          page: SellerOrderDetailScreen(
            orderId: arguments?['order_id'] as int? ?? 0,
          ),
        );
      // ============================================
      // 🏪 VENDEUR — STATISTIQUES
      // ============================================
      case AppRoutes.sellerStats:
        return _buildRoute(settings: settings, page: const SellerStatsScreen());

      case AppRoutes.sellerAccountProfile:
        return _buildRoute(
          settings: settings,
          page: const SellerAccountProfileScreen(),
        );

      case AppRoutes.sellerProfile:
        return _buildRoute(
          settings: settings,
          page: const SellerProfileScreen(),
        );

      case AppRoutes.sellerNotifications:
        return _buildRoute(
          settings: settings,
          page: const SellerNotificationsScreen(),
        );

      case AppRoutes.sellerReviews:
        return _buildRoute(
          settings: settings,
          page: const SellerReviewsScreen(),
        );

      case AppRoutes.sellerPayouts:
        return _buildRoute(
          settings: settings,
          page: const SellerPayoutsScreen(),
        );

      // ============================================
      // 🏪 VENDEUR — STOCKS
      // ============================================
      case AppRoutes.sellerStocks:
        return _buildRoute(
          settings: settings,
          page: const SellerStocksScreen(),
        );

      // ============================================
      // ROUTE PAR DÉFAUT
      // ============================================
      default:
        return _buildRoute(settings: settings, page: const SplashScreen());
    }
  }

  // ============================================
  // CONSTRUCTION DE ROUTE SIMPLE
  // ============================================

  static Route<dynamic> _buildRoute({
    required RouteSettings settings,
    required Widget page,
  }) {
    return PageRouteBuilder(
      settings: settings,
      pageBuilder: (context, animation, secondaryAnimation) {
        final routeName = settings.name;
        if (routeName != null &&
            routeName.startsWith('/admin') &&
            !_disabledLegacyRoutes.contains(routeName)) {
          return RoleRouteGuard.adminGate(routeName: routeName, child: page);
        }
        return page;
      },
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        return FadeTransition(
          opacity: animation,
          child: SlideTransition(
            position:
                Tween<Offset>(
                  begin: const Offset(0.02, 0),
                  end: Offset.zero,
                ).animate(
                  CurvedAnimation(parent: animation, curve: Curves.easeInOut),
                ),
            child: child,
          ),
        );
      },
      transitionDuration: const Duration(milliseconds: 250),
      reverseTransitionDuration: const Duration(milliseconds: 200),
    );
  }
}


/// Écran explicite pour les anciens liens de commerce qui ne font plus partie
/// du produit LogeFacile.
class _ModuleUnavailableScreen extends StatelessWidget {
  const _ModuleUnavailableScreen({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Module temporairement indisponible')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              message,
              textAlign: TextAlign.center,
            ),
          ),
        ),
      ),
    );
  }
}

class _LegacyCommerceDisabledScreen extends StatelessWidget {
  const _LegacyCommerceDisabledScreen();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Fonctionnalité indisponible')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.home_work_outlined,
                size: 48,
                color: Theme.of(context).colorScheme.primary,
              ),
              const SizedBox(height: 16),
              const Text(
                'Cette fonctionnalité commerciale héritée de SHOPPRO '
                'n’est pas disponible dans LogeFacile.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),
              FilledButton(
                onPressed: () => Navigator.of(
                  context,
                ).pushNamedAndRemoveUntil(AppRoutes.home, (route) => false),
                child: const Text('Retour à LogeFacile'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
