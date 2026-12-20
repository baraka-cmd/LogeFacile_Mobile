// ============================================
// ROUTES DE L'APPLICATION LOGEFACILE
// ============================================
// Définition centralisée de tous les noms de routes.
// Les constantes commerciales historiques sont conservées uniquement pour compatibilité ;
// RouteGenerator les bloque dans LogeFacile.
// Convention : snake_case, hiérarchie claire.
// ============================================

class AppRoutes {
  // ============================================
  // 🚀 DÉMARRAGE
  // ============================================
  static const String splash = '/';
  static const String onboarding = '/onboarding';

  // ============================================
  // 🔐 AUTHENTIFICATION
  // ============================================
  static const String login = '/login';
  static const String register = '/register';
  static const String registerClient = '/register/client';
  static const String registerSeller = '/register/seller';
  static const String registerTenant = '/register/tenant';
  static const String registerOwner = '/register/owner';
  static const String forgotPassword = '/forgot-password';
  static const String resetPassword = '/reset-password';

  // ============================================
  // 🏠 NAVIGATION PRINCIPALE CLIENT
  // ============================================
  static const String home = '/home';
  static const String explore = '/explore';
  static const String favorites = '/favorites';
  static const String cart = '/cart';
  static const String profile = '/profile';

  // ============================================
  // 👤 PROFIL
  // ============================================
  static const String editProfile = '/profile/edit';
  static const String changePassword = '/profile/change-password';
  static const String preferences = '/profile/preferences';

  // ============================================
  // 🛒 COMMANDES
  // ============================================
  static const String checkout = '/checkout';
  static const String orders = '/orders';
  static const String orderDetail = '/order/detail';
  static const String orderTracking = '/order/tracking';

  // ============================================
  // 📍 ADRESSES
  // ============================================
  static const String addresses = '/addresses';
  static const String addressForm = '/address/form';

  // ============================================
  // 📦 PRODUITS & CATÉGORIES
  // ============================================
  static const String productList = '/product/list';
  static const String productDetail = '/product/detail';
  static const String productGrid = '/product/grid';
  static const String stores = '/stores';
  static const String storeDetail = '/stores/detail';
  static const String categoryDetail = '/category/detail';
  static const String categoryList = '/categories';

  // ============================================
  // 🔍 RECHERCHE
  // ============================================
  static const String search = '/search';

  // ============================================
  // 🏠 ANNONCES IMMOBILIÈRES
  // ============================================
  static const String listingList = '/listings';
  static const String listingDetail = '/listings/detail';
  static const String listingFavorites = '/listings/favorites';
  static const String listingReviews = '/listings/reviews';
  static const String owners = '/proprietaires';
  static const String ownerDetail = '/proprietaires/detail';
  static const String visits = '/visits';
  static const String ownerVisits = '/owner/visits';
  static const String visitDetail = '/visits/detail';

  // ============================================
  // 💳 PAIEMENT
  // ============================================
  static const String payment = '/payment';
  static const String paymentSuccess = '/payment/success';

  // ============================================
  // 🔔 NOTIFICATIONS
  // ============================================
  static const String notifications = '/notifications';

  // ============================================
  // 📦 STOCK
  // ============================================
  static const String stockDetail = '/stock/detail';

  // ============================================
  // 🎧 SUPPORT
  // ============================================
  static const String support = '/support';
  static const String faq = '/faq';
  static const String contactUs = '/contact-us';
  static const String myTickets = '/support/my-tickets';
  static const String ticketDetail = '/support/ticket-detail';

  // ============================================
  // ⚖️ DOCUMENTS LÉGAUX
  // ============================================
  static const String termsConditions = '/terms-conditions';
  static const String privacyPolicy = '/privacy-policy';
  static const String refundPolicy = '/refund-policy';
  static const String shippingPolicy = '/shipping-policy';
  static const String about = '/about';

  // ============================================
  // 👑 ROUTES ADMIN - DASHBOARD
  // ============================================
  static const String adminDashboard = '/admin/dashboard';
  static const String adminListingDetail = '/admin/listings/detail';
  static const String adminStats = '/admin/stats';
  static const String adminSalesReport = '/admin/stats/sales-report';
  static const String adminMarketplaceReports = '/admin/reports/marketplace';
  static const String adminListings = '/admin/listings';
  static const String adminListingReports = '/admin/listing-reports';
  static const String adminSupportInbox = '/admin/support';
  static const String adminSupportDetail = '/admin/support/ticket';
  static const String adminVisits = '/admin/visits';
  static const String adminVisitDetail = '/admin/visits/detail';
  static const String adminVisitDisputes = '/admin/visits/disputes';
  static const String adminVisitDisputeDetail = '/admin/visits/disputes/detail';
  static const String adminListingReviews = '/admin/listing-reviews';
  static const String adminListingReviewReports = '/admin/listing-review-reports';
  static const String adminListingReviewDetail = '/admin/listing-reviews/detail';
  static const String adminOwnerVerifications = '/admin/owner-verifications';
  static const String adminOwnerVerificationDetail = '/admin/owner-verifications/detail';
  static const String ownerVerification = '/owner/verification';
  static const String visitDisputes = '/visits/disputes';
  static const String visitDisputeDetail = '/visits/disputes/detail';
  static const String legalDocuments = '/legal/documents';
  static const String adminNotifications = '/admin/notifications';
  static const String adminNotificationCampaigns =
      '/admin/notifications/campaigns';
  static const String adminAudit = '/admin/audit';
  static const String adminLegal = '/admin/legal';
  static const String adminFaq = '/admin/faq';

  // ============================================
  // 👑 ROUTES ADMIN - PRODUITS
  // ============================================
  static const String adminProducts = '/admin/products';
  static const String adminProductForm = '/admin/products/form';

  // ============================================
  // 👑 ROUTES ADMIN - CATÉGORIES
  // ============================================
  static const String adminCategories = '/admin/categories';
  static const String adminCategoryForm = '/admin/categories/form';

  // ============================================
  // 👑 ROUTES ADMIN - MARQUES
  // ============================================
  static const String adminBrands = '/admin/brands';
  static const String adminBrandForm = '/admin/brands/form';

  // ============================================
  // 👑 ROUTES ADMIN - COMMANDES
  // ============================================
  static const String adminOrders = '/admin/orders';
  static const String adminOrderDetail = '/admin/orders/detail';

  // ============================================
  // 👑 ROUTES ADMIN - UTILISATEURS
  // ============================================
  static const String adminUsers = '/admin/users';
  static const String adminUserDetail = '/admin/users/detail';
  static const String adminAccess = '/admin/access';

  // ============================================
  // 👑 ROUTES ADMIN - VENDEURS ET KYC
  // ============================================
  static const String adminSellers = '/admin/sellers';
  static const String adminSellerDetail = '/admin/sellers/detail';
  static const String adminKyc = '/admin/kyc';
  static const String adminKycDetail = '/admin/kyc/detail';

  // ============================================
  // 👑 ROUTES ADMIN - STOCKS
  // ============================================
  static const String adminStocks = '/admin/stocks';
  static const String adminStockMovements = '/admin/stocks/movements';

  // ============================================
  // 👑 ROUTES ADMIN - PROMOTIONS
  // ============================================
  static const String adminPromotions = '/admin/promotions';
  static const String adminPromotionForm = '/admin/promotions/form';

  // ============================================
  // 👑 ROUTES ADMIN - AVIS
  // ============================================
  static const String adminReviews = '/admin/reviews';

  // ============================================
  // 👑 ROUTES ADMIN - BANNIÈRES
  // ============================================
  static const String adminBanners = '/admin/banners';
  static const String adminBannerForm = '/admin/banners/form';

  // ============================================
  // 👑 ROUTES ADMIN - PARAMÈTRES
  // ============================================
  static const String adminSettings = '/admin/settings';

  // ============================================
  // 🏪 VENDEUR
  // ============================================
  static const String sellerDashboard = '/seller/dashboard';
  static const String ownerDashboard = '/owner/dashboard';
  static const String ownerReviews = '/owner/reviews';
  static const String ownerReviewDetail = '/owner/reviews/detail';
  static const String sellerProducts = '/seller/products';
  static const String sellerProductDetail =
      '/seller/products/detail'; // 👈 NOUVEAU
  static const String sellerProductForm = '/seller/products/form';

  static const String sellerPayouts = '/seller/payouts';

  // 🏪 VENDEUR - COMMANDES
  static const String sellerOrders = '/seller/orders';
  static const String sellerOrderDetail = '/seller/orders/detail';
  // 🏪 VENDEUR - AVIS
  static const String sellerReviews = '/seller/reviews';
  static const String sellerStocks = '/seller/stocks';
  static const String sellerStats = '/seller/stats';
  static const String sellerAccountProfile = '/seller/account-profile';
  static const String sellerProfile = '/seller/profile';
  static const String sellerNotifications = '/seller/notifications';

  // 🏠 PROPRIÉTAIRE - ANNONCES IMMOBILIÈRES
  static const String myListings = '/owner/listings';
  static const String listingForm = '/owner/listings/form';

  // 🚚 LIVREUR
  static const String driverDashboard = '/driver/dashboard';

  static const String allReviews = '/product/reviews';

  static const String adminUserCreate = '/admin/users/create';

  static const String adminReviewDetail = '/admin/reviews/detail';
}
