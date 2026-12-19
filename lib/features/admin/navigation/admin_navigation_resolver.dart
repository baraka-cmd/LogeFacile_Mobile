import '../../auth/domain/entities/user.dart';
import '../../../routes/app_routes.dart';
import 'admin_navigation_config.dart';

/// Filtre les destinations à partir des capacités reçues de Laravel.
/// Ce résolveur améliore l'interface ; Laravel reste l'autorité d'autorisation.
abstract final class AdminNavigationResolver {
  static List<AdminNavigationGroup> resolve(User? user) {
    if (user == null || !user.canAccess || (!user.isAdmin && !user.isAdminStaff)) {
      return const [];
    }

    final visibleGroups = <AdminNavigationGroup>[];
    for (final group in AdminNavigationConfig.groups) {
      final visibleItems = group.items
          .where((item) => canAccessItem(user, item))
          .toList()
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
    if (!user.canAccess || (!user.isAdmin && !user.isAdminStaff)) return false;
    if (user.isAdmin) return true;
    if (item.requiresAdministrator) return false;

    final permissions = user.permissions.toSet();
    if (item.permission != null && permissions.contains(item.permission!)) {
      return true;
    }
    return item.anyPermissions.any(permissions.contains);
  }

  static bool canAccessRoute(User? user, String routeName) {
    if (user == null || !user.canAccess || (!user.isAdmin && !user.isAdminStaff)) {
      return false;
    }
    if (user.isAdmin) return true;

    // Les routes d'action ne doivent pas hériter d'une simple permission de lecture.
    if (routeName == AppRoutes.adminUserCreate) {
      return user.permissions.contains('admin.users.create');
    }
    if (routeName == AppRoutes.adminUserDetail) {
      return user.permissions.contains('admin.users.view');
    }

    for (final item in AdminNavigationConfig.allItems) {
      if (item.matchesRoute(routeName)) {
        return canAccessItem(user, item);
      }
    }
    return false;
  }

  static List<AdminNavigationItem> bottomItems(User? user) => [
    for (final group in resolve(user))
      for (final item in group.items)
        if (item.showInBottomNavigation) item,
  ];

  static bool hasMoreItems(User? user) {
    final bottomIds = bottomItems(user).map((item) => item.id).toSet();
    return resolve(user).any(
      (group) => group.items.any((item) => !bottomIds.contains(item.id)),
    );
  }

  static String? firstAvailableRoute(User? user) {
    for (final group in resolve(user)) {
      if (group.items.isNotEmpty) return group.items.first.routeName;
    }
    return null;
  }
}
