import '../../shared/auth/domain/entities/user.dart';
import '../../../routes/app_routes.dart';
import 'admin_navigation_config.dart';

/// Filtre les destinations à partir des capacités reçues de Laravel.
/// Ce résolveur améliore l'interface ; Laravel reste l'autorité d'autorisation.
abstract final class AdminNavigationResolver {
  /// Les rôles personnalisés ne sont valides que pour un membre du personnel.
  /// Une permission isolée ne transforme jamais un compte locataire/propriétaire
  /// en compte administratif.
  static bool isAdministrative(User user) => user.isAdmin || user.isAdminStaff;

  static List<AdminNavigationGroup> resolve(User? user) {
    if (user == null || !user.canAccess || !isAdministrative(user)) {
      return const [];
    }

    final visibleGroups = <AdminNavigationGroup>[];
    for (final group in AdminNavigationConfig.groups) {
      final visibleItems =
          group.items.where((item) => canAccessItem(user, item)).toList()
            ..sort((a, b) => a.order.compareTo(b.order));

      if (visibleItems.isNotEmpty) {
        visibleGroups.add(
          AdminNavigationGroup(
            title: group.title,
            icon: group.icon,
            items: visibleItems,
          ),
        );
      }
    }
    return visibleGroups;
  }

  static bool canAccessItem(User user, AdminNavigationItem item) {
    if (!user.canAccess || !isAdministrative(user)) return false;
    if (user.isAdmin) return true;
    if (item.requiresAdministrator) return false;

    final permissions = user.permissions.toSet();
    if (item.permission != null && permissions.contains(item.permission!)) {
      return true;
    }
    return item.anyPermissions.any(permissions.contains);
  }

  static bool canAccessRoute(User? user, String routeName) {
    if (user == null || !user.canAccess || !isAdministrative(user)) {
      return false;
    }
    if (user.isAdmin) return true;

    // La consultation des bannières ne donne pas accès au formulaire d'écriture.
    if (routeName == AppRoutes.adminBannerForm) {
      return user.permissions.contains('admin.banners.manage');
    }

    if (routeName == AppRoutes.adminListingReviewReports) {
      return user.permissions.contains('admin.listing_reviews.view_reports');
    }
    if (routeName == AppRoutes.adminListingReviewDetail) {
      return user.permissions.contains('admin.listing_reviews.view_details') ||
          user.permissions.contains('moderate-review');
    }

    // La création de comptes reste désactivée ; la consultation des détails
    // relève de la permission de lecture des utilisateurs.
    if (routeName == AppRoutes.adminUserCreate) {
      return false;
    }

    final matchingItems =
        AdminNavigationConfig.allItems
            .where((item) => item.matchesRoute(routeName))
            .toList()
          ..sort((a, b) => b.routeName.length.compareTo(a.routeName.length));

    // Une route enfant doit être évaluée avec sa permission propre avant
    // celle de sa route parente (ex. campagnes vs notifications).
    if (matchingItems.isEmpty) return false;
    return canAccessItem(user, matchingItems.first);
  }

  static List<AdminNavigationItem> bottomItems(User? user) => [
    for (final group in resolve(user))
      for (final item in group.items)
        if (item.showInBottomNavigation) item,
  ];

  static bool hasMoreItems(User? user) {
    final bottomIds = bottomItems(user).map((item) => item.id).toSet();
    return resolve(
      user,
    ).any((group) => group.items.any((item) => !bottomIds.contains(item.id)));
  }

  static String? firstAvailableRoute(User? user) {
    for (final group in resolve(user)) {
      if (group.items.isNotEmpty) return group.items.first.routeName;
    }
    return null;
  }
}
