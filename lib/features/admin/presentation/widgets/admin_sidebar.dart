import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../navigation/admin_navigation_config.dart';
import '../../navigation/admin_navigation_resolver.dart';

/// Navigation latérale du backoffice.
/// Elle consomme le même catalogue que le Drawer et la barre inférieure.
class AdminSidebar extends StatelessWidget {
  final String currentRoute;
  final ValueChanged<String>? onNavigate;
  final VoidCallback? onLogout;
  final double width;
  final bool isCompact;

  const AdminSidebar({
    super.key,
    required this.currentRoute,
    this.onNavigate,
    this.onLogout,
    this.width = 260,
    this.isCompact = false,
  });

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    final groups = AdminNavigationResolver.resolve(user);

    return Container(
      width: width,
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        border: Border(
          right: BorderSide(
            color: Theme.of(context).colorScheme.outlineVariant,
            width: 0.7,
          ),
        ),
      ),
      child: Column(
        children: [
          Padding(
            padding: EdgeInsets.symmetric(
              horizontal: isCompact ? 12 : 20,
              vertical: 22,
            ),
            child: Row(
              mainAxisAlignment: isCompact
                  ? MainAxisAlignment.center
                  : MainAxisAlignment.start,
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.home_work_outlined,
                    color: AppColors.black,
                    size: 22,
                  ),
                ),
                if (!isCompact) ...[
                  const SizedBox(width: 11),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'LogeFacile',
                          style: TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          'ADMINISTRATION',
                          style: TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 9,
                            letterSpacing: 1,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          Divider(height: 1, color: Theme.of(context).colorScheme.outlineVariant),
          Expanded(
            child: ListView(
              padding: EdgeInsets.symmetric(
                horizontal: isCompact ? 8 : 12,
                vertical: 12,
              ),
              children: [
                for (final group in groups) ...[
                  if (!isCompact)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(10, 14, 10, 7),
                      child: Text(
                        group.title.toUpperCase(),
                        style: TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 9,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.8,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  for (final item in group.items)
                    _buildItem(context, item),
                ],
              ],
            ),
          ),
          Divider(height: 1, color: Theme.of(context).colorScheme.outlineVariant),
          if (onLogout != null)
            Padding(
              padding: EdgeInsets.all(isCompact ? 8 : 14),
              child: Tooltip(
                message: 'Déconnexion',
                child: InkWell(
                  onTap: onLogout,
                  borderRadius: BorderRadius.circular(12),
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: isCompact ? 10 : 12,
                      vertical: 12,
                    ),
                    child: Row(
                      mainAxisAlignment: isCompact
                          ? MainAxisAlignment.center
                          : MainAxisAlignment.start,
                      children: [
                        const Icon(Icons.logout_rounded, color: AppColors.error),
                        if (!isCompact) ...[
                          const SizedBox(width: 10),
                          const Text(
                            'Déconnexion',
                            style: TextStyle(
                              fontFamily: 'Poppins',
                              fontWeight: FontWeight.w600,
                              color: AppColors.error,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildItem(BuildContext context, AdminNavigationItem item) {
    final isActive = item.matchesRoute(currentRoute);
    final colorScheme = Theme.of(context).colorScheme;
    final tile = InkWell(
      onTap: () => onNavigate?.call(item.routeName),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        constraints: const BoxConstraints(minHeight: 46),
        padding: EdgeInsets.symmetric(
          horizontal: isCompact ? 0 : 11,
          vertical: 8,
        ),
        decoration: BoxDecoration(
          color: isActive ? colorScheme.primaryContainer : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisAlignment: isCompact
              ? MainAxisAlignment.center
              : MainAxisAlignment.start,
          children: [
            Icon(
              item.icon,
              size: 20,
              color: isActive
                  ? colorScheme.onPrimaryContainer
                  : colorScheme.onSurfaceVariant,
            ),
            if (!isCompact) ...[
              const SizedBox(width: 11),
              Expanded(
                child: Text(
                  item.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 12,
                    fontWeight: isActive ? FontWeight.w600 : FontWeight.w500,
                    color: isActive
                        ? colorScheme.onPrimaryContainer
                        : colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: isCompact ? Tooltip(message: item.label, child: tile) : tile,
    );
  }
}
