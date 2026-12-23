import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../shared/auth/presentation/providers/auth_provider.dart';
import '../../navigation/admin_navigation_resolver.dart';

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

  List<AdminNavItem> _visibleItems(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    final items = AdminNavigationResolver.bottomItems(user)
        .map(
          (item) => AdminNavItem(
            label: switch (item.id) {
              'dashboard' => 'Accueil',
              'users' => 'Comptes',
              'notifications' => 'Alertes',
              'property_reports' => 'Analyses',
              _ => item.label,
            },
            icon: item.icon,
            activeIcon: item.icon,
            route: item.routeName,
          ),
        )
        .toList();

    if (user != null && (user.isAdmin || user.isAdminStaff)) {
      items.add(
        const AdminNavItem(
          label: 'Plus',
          icon: Icons.grid_view_rounded,
          activeIcon: Icons.grid_view_rounded,
          route: '',
        ),
      );
    }
    return items;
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
      margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: theme.colorScheme.outlineVariant),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 4,
            offset: const Offset(0, 1),
          ),
        ],
      ),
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
                  width: 42,
                  height: 34,
                  decoration: BoxDecoration(
                    color: active ? AppColors.accentSoft : Colors.transparent,
                    borderRadius: BorderRadius.circular(14),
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
