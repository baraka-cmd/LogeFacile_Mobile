import 'package:flutter/material.dart';

import '../../features/auth/domain/entities/user_role.dart';
import '../../routes/app_routes.dart';

/// Source unique des destinations LogeFacile utilisées par le Drawer
/// et la navigation inférieure. Les rôles historiques ShopPro restent isolés.
class NavigationDestinationConfig {
  final String label;
  final String route;
  final String? bottomLabel;
  final IconData icon;
  final IconData selectedIcon;
  final bool showInBottomBar;
  final bool isPrimaryAction;
  final Set<String> activeRoutes;

  const NavigationDestinationConfig({
    required this.label,
    required this.route,
    this.bottomLabel,
    required this.icon,
    required this.selectedIcon,
    this.showInBottomBar = false,
    this.isPrimaryAction = false,
    this.activeRoutes = const {},
  });

  bool matches(String? routeName) =>
      routeName == route || activeRoutes.contains(routeName);
}

class NavigationGroupConfig {
  final String title;
  final IconData? icon;
  final List<NavigationDestinationConfig> destinations;
  final bool initiallyExpanded;

  const NavigationGroupConfig({
    required this.title,
    required this.destinations,
    this.icon,
    this.initiallyExpanded = false,
  });
}

class LogeFacileNavigationConfig {
  final UserRole role;
  final List<NavigationGroupConfig> groups;

  const LogeFacileNavigationConfig({required this.role, required this.groups});

  List<NavigationDestinationConfig> get bottomDestinations => [
    for (final group in groups)
      for (final destination in group.destinations)
        if (destination.showInBottomBar) destination,
  ];

  static LogeFacileNavigationConfig forRole(UserRole role) {
    if (role == UserRole.owner) return owner;
    if (role == UserRole.tenant || role == UserRole.client) return tenant;
    return guest;
  }

  static const owner = LogeFacileNavigationConfig(
    role: UserRole.owner,
    groups: [
      NavigationGroupConfig(
        title: 'PRINCIPAL',
        initiallyExpanded: true,
        destinations: [
          NavigationDestinationConfig(
            label: 'Tableau de bord',
            route: AppRoutes.ownerDashboard,
            icon: Icons.dashboard_outlined,
            selectedIcon: Icons.dashboard,
            showInBottomBar: true,
          ),
        ],
      ),
      NavigationGroupConfig(
        title: 'GESTION IMMOBILIÈRE',
        icon: Icons.apartment_outlined,
        initiallyExpanded: false,
        destinations: [
          NavigationDestinationConfig(
            label: 'Mes annonces',
            bottomLabel: 'Annonces',
            route: AppRoutes.myListings,
            icon: Icons.home_work_outlined,
            selectedIcon: Icons.home_work,
            showInBottomBar: true,
            activeRoutes: {AppRoutes.listingForm, AppRoutes.listingDetail},
          ),
          NavigationDestinationConfig(
            label: 'Ajouter une annonce',
            bottomLabel: 'Ajouter',
            route: AppRoutes.listingForm,
            icon: Icons.add_home_work_outlined,
            selectedIcon: Icons.add_home_work,
            showInBottomBar: true,
            isPrimaryAction: true,
          ),
        ],
      ),
      NavigationGroupConfig(
        title: 'RELATIONS AVEC LES LOCATAIRES',
        icon: Icons.people_alt_outlined,
        initiallyExpanded: false,
        destinations: [
          NavigationDestinationConfig(
            label: 'Messages',
            route: AppRoutes.conversations,
            icon: Icons.forum_outlined,
            selectedIcon: Icons.forum,
            activeRoutes: {
              AppRoutes.conversationChat,
              AppRoutes.conversationEmail,
            },
          ),
          NavigationDestinationConfig(
            label: 'Mes visites',
            bottomLabel: 'Visites',
            route: AppRoutes.ownerVisits,
            icon: Icons.event_note_outlined,
            selectedIcon: Icons.event_available,
            showInBottomBar: true,
            activeRoutes: {AppRoutes.visitDetail},
          ),
          NavigationDestinationConfig(
            label: 'Avis de mes logements',
            route: AppRoutes.ownerReviews,
            icon: Icons.star_outline,
            selectedIcon: Icons.star,
          ),
        ],
      ),
      NavigationGroupConfig(
        title: 'COMPTE ET APPLICATION',
        icon: Icons.manage_accounts_outlined,
        destinations: [
          NavigationDestinationConfig(
            label: 'Mon profil',
            bottomLabel: 'Profil',
            route: AppRoutes.profile,
            icon: Icons.person_outline,
            selectedIcon: Icons.person,
            showInBottomBar: true,
            activeRoutes: {
              AppRoutes.editProfile,
              AppRoutes.changePassword,
              AppRoutes.preferences,
              AppRoutes.notifications,
            },
          ),
          NavigationDestinationConfig(
            label: 'Notifications',
            route: AppRoutes.notifications,
            icon: Icons.notifications_none,
            selectedIcon: Icons.notifications,
          ),
          NavigationDestinationConfig(
            label: 'Paramètres',
            route: AppRoutes.preferences,
            icon: Icons.settings_outlined,
            selectedIcon: Icons.settings,
          ),
        ],
      ),
      NavigationGroupConfig(
        title: 'ASSISTANCE',
        icon: Icons.support_agent_outlined,
        destinations: [
          NavigationDestinationConfig(
            label: 'Aide et assistance',
            route: AppRoutes.support,
            icon: Icons.help_outline,
            selectedIcon: Icons.help,
          ),
          NavigationDestinationConfig(
            label: 'Nous contacter',
            route: AppRoutes.contactUs,
            icon: Icons.mail_outline,
            selectedIcon: Icons.mail,
          ),
        ],
      ),
    ],
  );

  static const tenant = LogeFacileNavigationConfig(
    role: UserRole.tenant,
    groups: [
      NavigationGroupConfig(
        title: 'PRINCIPAL',
        initiallyExpanded: true,
        destinations: [
          NavigationDestinationConfig(
            label: 'Accueil',
            route: AppRoutes.home,
            icon: Icons.home_outlined,
            selectedIcon: Icons.home,
            showInBottomBar: true,
          ),
        ],
      ),
      NavigationGroupConfig(
        title: 'RECHERCHE IMMOBILIÈRE',
        icon: Icons.search,
        initiallyExpanded: false,
        destinations: [
          NavigationDestinationConfig(
            label: 'Explorer les logements',
            bottomLabel: 'Explorer',
            route: AppRoutes.explore,
            icon: Icons.explore_outlined,
            selectedIcon: Icons.explore,
            showInBottomBar: true,
            activeRoutes: {
              AppRoutes.explore,
              AppRoutes.listingList,
              AppRoutes.listingDetail,
              AppRoutes.search,
              AppRoutes.owners,
              AppRoutes.ownerDetail,
            },
          ),
          NavigationDestinationConfig(
            label: 'Mes favoris',
            bottomLabel: 'Favoris',
            route: AppRoutes.listingFavorites,
            icon: Icons.favorite_outline,
            selectedIcon: Icons.favorite,
            showInBottomBar: true,
          ),
        ],
      ),
      NavigationGroupConfig(
        title: 'MES ACTIVITÉS',
        icon: Icons.event_note_outlined,
        initiallyExpanded: false,
        destinations: [
          NavigationDestinationConfig(
            label: 'Messages',
            route: AppRoutes.conversations,
            icon: Icons.forum_outlined,
            selectedIcon: Icons.forum,
            activeRoutes: {
              AppRoutes.conversationChat,
              AppRoutes.conversationEmail,
            },
          ),
          NavigationDestinationConfig(
            label: 'Mes visites',
            bottomLabel: 'Visites',
            route: AppRoutes.visits,
            icon: Icons.event_note_outlined,
            selectedIcon: Icons.event_available,
            showInBottomBar: true,
            activeRoutes: {AppRoutes.visitDetail},
          ),
        ],
      ),
      NavigationGroupConfig(
        title: 'COMPTE ET APPLICATION',
        icon: Icons.manage_accounts_outlined,
        destinations: [
          NavigationDestinationConfig(
            label: 'Mon profil',
            bottomLabel: 'Profil',
            route: AppRoutes.profile,
            icon: Icons.person_outline,
            selectedIcon: Icons.person,
            showInBottomBar: true,
            activeRoutes: {
              AppRoutes.editProfile,
              AppRoutes.changePassword,
              AppRoutes.preferences,
              AppRoutes.notifications,
            },
          ),
          NavigationDestinationConfig(
            label: 'Notifications',
            route: AppRoutes.notifications,
            icon: Icons.notifications_none,
            selectedIcon: Icons.notifications,
          ),
          NavigationDestinationConfig(
            label: 'Paramètres',
            route: AppRoutes.preferences,
            icon: Icons.settings_outlined,
            selectedIcon: Icons.settings,
          ),
        ],
      ),
      NavigationGroupConfig(
        title: 'ASSISTANCE',
        icon: Icons.support_agent_outlined,
        destinations: [
          NavigationDestinationConfig(
            label: 'Aide et assistance',
            route: AppRoutes.support,
            icon: Icons.help_outline,
            selectedIcon: Icons.help,
          ),
          NavigationDestinationConfig(
            label: 'Nous contacter',
            route: AppRoutes.contactUs,
            icon: Icons.mail_outline,
            selectedIcon: Icons.mail,
          ),
        ],
      ),
    ],
  );

  static const guest = LogeFacileNavigationConfig(
    role: UserRole.guest,
    groups: [
      NavigationGroupConfig(
        title: 'DÉCOUVRIR',
        initiallyExpanded: true,
        destinations: [
          NavigationDestinationConfig(
            label: 'Accueil',
            route: AppRoutes.home,
            icon: Icons.home_outlined,
            selectedIcon: Icons.home,
            showInBottomBar: true,
          ),
          NavigationDestinationConfig(
            label: 'Explorer les logements',
            bottomLabel: 'Explorer',
            route: AppRoutes.explore,
            icon: Icons.explore_outlined,
            selectedIcon: Icons.explore,
            showInBottomBar: true,
          ),
        ],
      ),
      NavigationGroupConfig(
        title: 'MON COMPTE',
        destinations: [
          NavigationDestinationConfig(
            label: 'Se connecter',
            bottomLabel: 'Connexion',
            route: AppRoutes.login,
            icon: Icons.login,
            selectedIcon: Icons.login,
            showInBottomBar: true,
          ),
          NavigationDestinationConfig(
            label: 'Créer un compte',
            route: AppRoutes.register,
            icon: Icons.person_add_alt_outlined,
            selectedIcon: Icons.person_add,
          ),
        ],
      ),
      NavigationGroupConfig(
        title: 'ASSISTANCE',
        destinations: [
          NavigationDestinationConfig(
            label: 'Aide et assistance',
            route: AppRoutes.support,
            icon: Icons.help_outline,
            selectedIcon: Icons.help,
          ),
        ],
      ),
    ],
  );
}
