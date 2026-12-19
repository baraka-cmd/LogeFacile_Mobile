import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../routes/app_routes.dart';
import '../../../auth/presentation/providers/auth_provider.dart';

class AdminNavItem {
  const AdminNavItem({
    required this.label,
    required this.icon,
    required this.activeIcon,
    required this.route,
    this.permissions = const {},
  });

  final String label;
  final IconData icon;
  final IconData activeIcon;
  final String route;
  final Set<String> permissions;
}

/// Navigation inférieure mobile limitée à cinq destinations.
class AdminBottomNavBar extends StatelessWidget {
  const AdminBottomNavBar({
    super.key,
    required this.currentRoute,
    this.onNavigate,
    this.notificationCount = 0,
  });

  final String currentRoute;
  final ValueChanged<String>? onNavigate;
  final int notificationCount;

  static const List<AdminNavItem> _items = [
    AdminNavItem(
      label: 'Accueil',
      icon: Icons.space_dashboard_outlined,
      activeIcon: Icons.space_dashboard_rounded,
      route: AppRoutes.adminDashboard,
      permissions: {'admin.dashboard.view', 'admin.reports.view'},
    ),
    AdminNavItem(
      label: 'Comptes',
      icon: Icons.people_alt_outlined,
      activeIcon: Icons.people_alt_rounded,
      route: AppRoutes.adminUsers,
      permissions: {'admin.users.view', 'admin.sellers.view', 'admin.kyc.view'},
    ),
    AdminNavItem(
      label: 'Analyses',
      icon: Icons.query_stats_outlined,
      activeIcon: Icons.query_stats_rounded,
      route: AppRoutes.adminMarketplaceReports,
      permissions: {
        'admin.dashboard.view',
        'admin.users.view',
        'admin.listings.view',
        'admin.visits.view',
        'admin.listing_reviews.view',
        'admin.support.view',
      },
    ),
    AdminNavItem(
      label: 'Alertes',
      icon: Icons.notifications_none_rounded,
      activeIcon: Icons.notifications_rounded,
      route: AppRoutes.adminNotifications,
      permissions: {'admin.notifications.manage'},
    ),
    AdminNavItem(
      label: 'Plus',
      icon: Icons.grid_view_rounded,
      activeIcon: Icons.grid_view_rounded,
      route: '',
    ),
  ];

  List<AdminNavItem> _visibleItems(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    if (user == null) return [_items.first, _items.last];
    if (user.isAdmin) return _items;
    final visible = _items.where((item) {
      if (item.route.isEmpty) return false;
      return item.permissions.any(user.permissions.contains);
    }).take(4).toList();
    return [...visible, _items.last];
  }

  bool _isActive(String route) =>
      route.isNotEmpty &&
      (currentRoute == route || currentRoute.startsWith('$route/'));

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final items = _visibleItems(context);
    final activeRouteIsVisible = items.any(
      (item) => item.route.isNotEmpty && _isActive(item.route),
    );
    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        border: Border(
          top: BorderSide(color: theme.colorScheme.outlineVariant),
        ),
      ),
      padding: const EdgeInsets.fromLTRB(8, 7, 8, 7),
      child: Row(
        children: [
          for (final item in items)
            Expanded(
              child: _buildItem(
                context,
                item,
                item.route.isEmpty
                    ? !activeRouteIsVisible
                    : _isActive(item.route),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildItem(
    BuildContext context,
    AdminNavItem item,
    bool active,
  ) {
    final theme = Theme.of(context);
    return Semantics(
      button: true,
      selected: active,
      label: item.label,
      child: Tooltip(
        message: item.label,
        child: InkWell(
          onTap: () => onNavigate?.call(item.route),
          borderRadius: BorderRadius.circular(14),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  width: 44,
                  height: 32,
                  decoration: BoxDecoration(
                    color: active ? AppColors.accentSoft : Colors.transparent,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Stack(
                    clipBehavior: Clip.none,
                    alignment: Alignment.center,
                    children: [
                      Icon(
                        active ? item.activeIcon : item.icon,
                        size: 21,
                        color: active
                            ? AppColors.black
                            : theme.colorScheme.onSurfaceVariant,
                      ),
                      if (item.route == '' && notificationCount > 0)
                        Positioned(
                          top: 0,
                          right: 2,
                          child: Container(
                            width: 8,
                            height: 8,
                            decoration: const BoxDecoration(
                              color: AppColors.accent,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  item.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelSmall?.copyWith(
                    fontSize: 10,
                    fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                    color: active
                        ? theme.colorScheme.onSurface
                        : theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
