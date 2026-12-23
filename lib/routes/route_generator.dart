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
import 'package:flutter/services.dart';

// ============================================
// IMPORTS ROUTES
// ============================================
import 'app_routes.dart';
import 'role_route_guard.dart';
import '../core/theme/app_theme.dart';

// ============================================
// IMPORTS AUTH
// ============================================
import '../features/shared/auth/presentation/pages/splash_screen.dart';
import '../features/shared/auth/presentation/pages/onboarding_screen.dart';
import '../features/shared/auth/presentation/pages/login_screen.dart';
import '../features/shared/auth/presentation/pages/register_screen.dart';
import '../features/shared/auth/presentation/pages/registration_type_screen.dart';
import '../features/shared/auth/presentation/pages/forgot_password_screen.dart';

// ============================================
// IMPORTS HOME
// ============================================
import '../features/shared/home/presentation/pages/home_screen.dart';

// ============================================
// IMPORTS PRODUITS
// ============================================

// ============================================
// IMPORTS BOUTIQUES
// ============================================
import '../features/locataire/owners/presentation/pages/owner_detail_screen.dart';
import '../features/locataire/owners/presentation/pages/owners_screen.dart';

// ============================================
// IMPORTS CATÉGORIES
// ============================================
import '../features/locataire/discovery/categories/presentation/pages/category_list_screen.dart';

// ============================================
// IMPORTS RECHERCHE
// ============================================
import '../features/locataire/discovery/search/presentation/pages/search_screen.dart';

// ============================================
// IMPORTS PANIER & COMMANDES
// ============================================

// ============================================
// IMPORTS PROFIL
// ============================================
import '../features/shared/account/profile/presentation/pages/profile_screen.dart';
import '../features/shared/account/profile/presentation/pages/edit_profile_screen.dart';
import '../features/shared/account/profile/presentation/pages/change_password_screen.dart';
import '../features/shared/account/preferences/presentation/pages/preferences_screen.dart';

// ============================================
// IMPORTS ADRESSES & PAIEMENT
// ============================================

// ============================================
// IMPORTS NOTIFICATIONS & STOCK
// ============================================
import '../features/shared/notifications/presentation/pages/notifications_screen.dart';

// ============================================
// IMPORTS ADMIN - DASHBOARD
// ============================================
import '../features/admin/presentation/pages/logefacile_admin_dashboard_screen.dart';
import '../features/admin/presentation/pages/admin_listings_screen.dart';
import '../features/admin/presentation/pages/admin_users_screen.dart';
import '../features/admin/presentation/pages/admin_listing_detail_screen.dart';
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
import '../features/admin/presentation/pages/admin_notifications_screen.dart';
import '../features/admin/presentation/pages/admin_notification_campaigns_screen.dart';
import '../features/admin/presentation/pages/admin_audit_screen.dart';
import '../features/admin/presentation/pages/admin_legal_screen.dart';
import '../features/admin/presentation/pages/admin_faq_screen.dart';

// ============================================
// IMPORTS ADMIN - UTILISATEURS
// ============================================
import '../features/admin/presentation/pages/admin_user_detail_screen.dart';

// ============================================
// IMPORTS ADMIN - AVIS & BANNIÈRES & PARAMÈTRES
// ============================================
import '../features/admin/presentation/pages/admin_banners_screen.dart';
import '../features/admin/presentation/pages/admin_banner_form_screen.dart';
import '../features/admin/presentation/pages/admin_settings_screen.dart';
import '../features/admin/backups/presentation/pages/admin_backups_screen.dart';

// ============================================
// IMPORTS SUPPORT & DOCUMENTS LÉGAUX
// ============================================
import '../features/shared/legal/presentation/pages/about_screen.dart';
import '../features/shared/legal/presentation/pages/privacy_policy_screen.dart';
import '../features/shared/legal/presentation/pages/terms_conditions_screen.dart';

import '../features/shared/support/presentation/pages/support_screen.dart';
import '../features/shared/support/presentation/pages/faq_screen.dart';
import '../features/shared/support/presentation/pages/contact_us_screen.dart';
import '../features/shared/support/presentation/pages/my_tickets_screen.dart';
import '../features/shared/support/presentation/pages/ticket_detail_screen.dart';

import '../features/admin/presentation/pages/admin_user_create_screen.dart';
import '../features/admin/presentation/pages/admin_access_screen.dart';

import '../features/proprietaire/listings/presentation/pages/my_listings_screen.dart';
import '../features/proprietaire/listings/presentation/pages/listing_form_screen.dart';
import '../features/shared/listings/domain/entities/listing.dart';
import '../features/locataire/listings/presentation/pages/listing_detail_screen.dart';
import '../features/locataire/listings/presentation/pages/listing_favorites_screen.dart';
import '../features/locataire/listings/presentation/pages/listing_search_screen.dart';
import '../features/proprietaire/dashboard/presentation/pages/owner_dashboard_screen.dart';
import '../features/shared/visits/presentation/pages/visit_list_screen.dart';
import '../features/shared/visits/presentation/pages/visit_detail_screen.dart';
import '../features/shared/messaging/presentation/pages/conversation_chat_screen.dart';
import '../features/shared/messaging/presentation/pages/conversation_inbox_screen.dart';
import '../features/proprietaire/reviews/presentation/pages/owner_reviews_screen.dart';
import '../features/proprietaire/reviews/presentation/pages/owner_review_detail_screen.dart';
import '../features/locataire/reviews/presentation/pages/listing_reviews_screen.dart';

// ============================================
// CLASSE PRINCIPALE
// ============================================

class RouteGenerator {
  static const Set<String> _lightAppearanceRoutes = {
    AppRoutes.splash,
    AppRoutes.onboarding,
    AppRoutes.login,
    AppRoutes.register,
    AppRoutes.registerClient,
    AppRoutes.registerTenant,
    AppRoutes.registerOwner,
    AppRoutes.forgotPassword,
  };

  // ============================================
  // GÉNÉRATION DES ROUTES
  // ============================================

  static Route<dynamic>? generate(RouteSettings settings) {
    final routeName = settings.name;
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

      case AppRoutes.explore:
        return _buildRoute(
          settings: settings,
          page: const CategoryListScreen(),
        );

      // ============================================
      // 🛒 ROUTE PANIER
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
      case AppRoutes.notifications:
        return _buildRoute(
          settings: settings,
          page: const NotificationsScreen(),
        );

      // ============================================
      // 📦 ROUTE STOCK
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

      case AppRoutes.termsConditions:
        return _buildRoute(
          settings: settings,
          page: const TermsConditionsScreen(),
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
      case AppRoutes.adminRealEstateReports:
        return _buildRoute(
          settings: settings,
          page: const AdminRealEstateReportsScreen(),
        );

      case AppRoutes.adminListings:
        return _buildRoute(
          settings: settings,
          page: const AdminListingsScreen(),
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

      case AppRoutes.adminUsers:
        return _buildRoute(settings: settings, page: const AdminUsersScreen());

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

      case AppRoutes.adminVisits:
        return _buildRoute(settings: settings, page: const AdminVisitsScreen());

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

      case AppRoutes.adminBackups:
        return _buildRoute(
          settings: settings,
          page: const AdminBackupsScreen(),
        );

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

      case AppRoutes.conversations:
        return RoleRouteGuard.messagingRoute(
          settings: settings,
          page: const ConversationInboxScreen(),
        );

      case AppRoutes.conversationChat:
        final conversationUuid = arguments?['conversation_uuid'] as String?;
        if (conversationUuid == null || conversationUuid.isEmpty) {
          return _buildRoute(
            settings: settings,
            page: const Scaffold(
              body: Center(child: Text('Conversation invalide')),
            ),
          );
        }
        return RoleRouteGuard.messagingRoute(
          settings: settings,
          page: ConversationChatScreen(conversationUuid: conversationUuid),
        );

      case AppRoutes.conversationEmail:
        final conversationUuid = arguments?['conversation_uuid'] as String?;
        final recipientName = arguments?['recipient_name'] as String?;
        final recipientEmail = arguments?['recipient_email'] as String?;
        if (conversationUuid == null ||
            conversationUuid.isEmpty ||
            recipientName == null ||
            recipientEmail == null ||
            recipientEmail.isEmpty) {
          return _buildRoute(
            settings: settings,
            page: const Scaffold(
              body: Center(child: Text('Contact indisponible')),
            ),
          );
        }
        return RoleRouteGuard.messagingRoute(
          settings: settings,
          page: ContactEmailScreen(
            conversationUuid: conversationUuid,
            recipientName: recipientName,
            recipientEmail: recipientEmail,
          ),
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
        final routePage = _lightAppearanceRoutes.contains(routeName)
            ? Theme(
                data: AppTheme.lightTheme,
                child: AnnotatedRegion<SystemUiOverlayStyle>(
                  value:
                      AppTheme.lightTheme.appBarTheme.systemOverlayStyle ??
                      SystemUiOverlayStyle.dark,
                  child: page,
                ),
              )
            : page;
        if (routeName != null && routeName.startsWith('/admin')) {
          return RoleRouteGuard.adminGate(
            routeName: routeName,
            child: routePage,
          );
        }
        return routePage;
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
