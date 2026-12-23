import 'package:flutter/material.dart';

import '../../../routes/app_routes.dart';

/// Métadonnées d'une destination administrative.
/// Cette classe ne contient aucune règle métier ni appel réseau.
class AdminNavigationItem {
  final String id;
  final String label;
  final String routeName;
  final Set<String> routeAliases;
  final IconData icon;
  final String group;
  final String? permission;
  final Set<String> anyPermissions;
  final bool showInBottomNavigation;
  final bool requiresAdministrator;
  final int order;

  const AdminNavigationItem({
    required this.id,
    required this.label,
    required this.routeName,
    this.routeAliases = const {},
    required this.icon,
    required this.group,
    this.permission,
    this.anyPermissions = const {},
    this.showInBottomNavigation = false,
    this.requiresAdministrator = false,
    this.order = 0,
  });

  bool matchesRoute(String route) =>
      _matches(route, routeName) ||
      routeAliases.any((alias) => _matches(route, alias));

  bool _matches(String route, String baseRoute) =>
      route == baseRoute || route.startsWith('$baseRoute/');
}

class AdminNavigationGroup {
  final String title;
  final IconData icon;
  final List<AdminNavigationItem> items;

  const AdminNavigationGroup({
    required this.title,
    required this.icon,
    required this.items,
  });
}

/// Catalogue unique des destinations administratives réellement disponibles.
/// Les modules sans écran/API administrative opérationnelle ne sont pas exposés.
abstract final class AdminNavigationConfig {
  static const List<AdminNavigationGroup> groups = [
    AdminNavigationGroup(
      title: 'Pilotage',
      icon: Icons.space_dashboard_outlined,
      items: [
        AdminNavigationItem(
          id: 'dashboard',
          label: 'Tableau de bord',
          routeName: AppRoutes.adminDashboard,
          icon: Icons.dashboard_outlined,
          group: 'Pilotage',
          anyPermissions: {'admin.dashboard.view', 'admin.reports.view'},
          showInBottomNavigation: true,
          order: 1,
        ),
        AdminNavigationItem(
          id: 'users',
          label: 'Comptes et profils',
          routeName: AppRoutes.adminUsers,
          icon: Icons.people_outline,
          group: 'Pilotage',
          permission: 'admin.users.view',
          showInBottomNavigation: true,
          order: 2,
        ),
        AdminNavigationItem(
          id: 'listings',
          label: 'Annonces',
          routeName: AppRoutes.adminListings,
          icon: Icons.home_work_outlined,
          group: 'Pilotage',
          permission: 'admin.listings.view',
          showInBottomNavigation: false,
          order: 3,
        ),
        AdminNavigationItem(
          id: 'owner_verifications',
          label: 'Vérification des propriétaires',
          routeName: AppRoutes.adminOwnerVerifications,
          icon: Icons.verified_user_outlined,
          group: 'Pilotage',
          permission: 'admin.owners.verification.view',
          order: 5,
        ),
        AdminNavigationItem(
          id: 'listing_reports',
          label: 'Signalements d’annonces',
          routeName: AppRoutes.adminListingReports,
          icon: Icons.flag_outlined,
          group: 'Pilotage',
          anyPermissions: {
            'admin.listings.reports.view',
            'admin.listings.manage',
          },
          order: 6,
        ),
        AdminNavigationItem(
          id: 'listing_reviews',
          label: 'Avis sur les logements',
          routeName: AppRoutes.adminListingReviews,
          routeAliases: {AppRoutes.adminListingReviewReports},
          icon: Icons.rate_review_outlined,
          group: 'Pilotage',
          anyPermissions: {
            'admin.listing_reviews.view',
            'admin.listing_reviews.view_reports',
          },
          order: 9,
        ),
        AdminNavigationItem(
          id: 'visits',
          label: 'Visites',
          routeName: AppRoutes.adminVisits,
          icon: Icons.event_available_outlined,
          group: 'Pilotage',
          permission: 'admin.visits.view',
          order: 7,
        ),
        AdminNavigationItem(
          id: 'visit_disputes',
          label: 'Contestations de visites',
          routeName: AppRoutes.adminVisitDisputes,
          icon: Icons.gavel_outlined,
          group: 'Pilotage',
          permission: 'admin.visit_disputes.view',
          order: 8,
        ),
        AdminNavigationItem(
          id: 'support',
          label: 'Support et assistance',
          routeName: AppRoutes.adminSupportInbox,
          icon: Icons.support_agent_outlined,
          group: 'Assistance et communication',
          permission: 'admin.support.view',
          order: 12,
        ),
        AdminNavigationItem(
          id: 'property_reports',
          label: 'Analyses immobilières',
          routeName: AppRoutes.adminRealEstateReports,
          icon: Icons.analytics_outlined,
          group: 'Pilotage',
          permission: 'admin.reports.view',
          showInBottomNavigation: true,
          order: 4,
        ),
      ],
    ),
    AdminNavigationGroup(
      title: 'Assistance et communication',
      icon: Icons.campaign_outlined,
      items: [
        AdminNavigationItem(
          id: 'notifications',
          label: 'Notifications',
          routeName: AppRoutes.adminNotifications,
          icon: Icons.notifications_outlined,
          group: 'Assistance et communication',
          anyPermissions: {
            'admin.notifications.view',
            'admin.notifications.manage',
          },
          showInBottomNavigation: true,
          order: 3,
        ),
        AdminNavigationItem(
          id: 'campaigns',
          label: 'Campagnes',
          routeName: AppRoutes.adminNotificationCampaigns,
          icon: Icons.campaign_outlined,
          group: 'Assistance et communication',
          anyPermissions: {
            'admin.notifications.campaigns.view',
            'admin.notifications.campaigns.manage',
            'admin.notifications.manage',
          },
          order: 11,
        ),
      ],
    ),
    AdminNavigationGroup(
      title: 'Contenu de la plateforme',
      icon: Icons.article_outlined,
      items: [
        AdminNavigationItem(
          id: 'faq',
          label: 'Questions fréquentes',
          routeName: AppRoutes.adminFaq,
          icon: Icons.help_outline,
          group: 'Contenu de la plateforme',
          anyPermissions: {'admin.content.view', 'admin.faq.manage'},
          order: 20,
        ),
        AdminNavigationItem(
          id: 'banners',
          label: 'Bannières',
          routeName: AppRoutes.adminBanners,
          icon: Icons.image_outlined,
          group: 'Contenu de la plateforme',
          anyPermissions: {
            'admin.banners.view',
            'admin.banners.manage',
            'admin.content.view',
          },
          order: 21,
        ),
        AdminNavigationItem(
          id: 'legal',
          label: 'Documents légaux',
          routeName: AppRoutes.adminLegal,
          icon: Icons.gavel_outlined,
          group: 'Contenu de la plateforme',
          anyPermissions: {
            'admin.content.view',
            'admin.legal.manage',
            'admin.legal.approve',
            'admin.legal.publish',
          },
          order: 22,
        ),
      ],
    ),
    AdminNavigationGroup(
      title: 'Administration et sécurité',
      icon: Icons.admin_panel_settings_outlined,
      items: [
        AdminNavigationItem(
          id: 'staff_access',
          label: 'Personnel et accès',
          routeName: AppRoutes.adminAccess,
          icon: Icons.admin_panel_settings_outlined,
          group: 'Administration et sécurité',
          requiresAdministrator: true,
          order: 30,
        ),
        AdminNavigationItem(
          id: 'audit',
          label: 'Journaux d’audit',
          routeName: AppRoutes.adminAudit,
          icon: Icons.history,
          group: 'Administration et sécurité',
          permission: 'admin.audit.view',
          order: 31,
        ),
        AdminNavigationItem(
          id: 'settings',
          label: 'Paramètres',
          routeName: AppRoutes.adminSettings,
          icon: Icons.settings_outlined,
          group: 'Administration et sécurité',
          permission: 'admin.settings.view',
          order: 32,
        ),
        AdminNavigationItem(
          id: 'backups',
          label: 'Sauvegardes',
          routeName: AppRoutes.adminBackups,
          icon: Icons.backup_outlined,
          group: 'Administration et sécurité',
          permission: 'admin.backups.view',
          order: 33,
        ),
      ],
    ),
  ];

  static List<AdminNavigationItem> get allItems => [
    for (final group in groups) ...group.items,
  ];
}
