import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:provider/provider.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../shared/auth/presentation/providers/auth_provider.dart';
import '../../navigation/admin_navigation_config.dart';
import '../../navigation/admin_navigation_resolver.dart';
import '../../../../routes/app_routes.dart';

class AdminMenuItem {
  const AdminMenuItem({
    required this.label,
    required this.icon,
    required this.route,
    this.permissions = const {},
    this.adminOnly = false,
  });

  final String label;
  final IconData icon;
  final String route;
  final Set<String> permissions;
  final bool adminOnly;
}

/// Navigation persistante du backoffice, alimentée par les permissions du profil.
class AdminSidebar extends StatelessWidget {
  const AdminSidebar({
    super.key,
    required this.currentRoute,
    this.onNavigate,
    this.onLogout,
    this.width = 264,
    this.compact = false,
    this.adminName = 'Administration LogeFacile',
    this.adminEmail = '',
    this.adminAvatar,
  });

  final String currentRoute;
  final ValueChanged<String>? onNavigate;
  final VoidCallback? onLogout;
  final double width;
  final bool compact;
  final String adminName;
  final String adminEmail;
  final String? adminAvatar;

  List<_AdminMenuSection> _visibleSections(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    return AdminNavigationResolver.resolve(user)
        .map(
          (group) => _AdminMenuSection(
            group.title,
            group.items
                .map(
                  (item) => AdminMenuItem(
                    label: item.label,
                    icon: item.icon,
                    route: item.routeName,
                  ),
                )
                .toList(growable: false),
          ),
        )
        .toList(growable: false);
  }

  bool _isActive(String route) =>
      currentRoute == route ||
      currentRoute.startsWith('$route/') ||
      AdminNavigationConfig.allItems.any(
        (item) => item.routeName == route && item.matchesRoute(currentRoute),
      );

  void _showMoreModules(BuildContext context, List<AdminMenuItem> items) {
    if (items.isEmpty) return;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 18, 20, 8),
              child: Text(
                'Autres modules administratifs',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
              ),
            ),
            for (final item in items)
              ListTile(
                leading: Icon(item.icon),
                title: Text(item.label),
                onTap: () {
                  Navigator.pop(sheetContext);
                  onNavigate?.call(item.route);
                },
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    var searchQuery = '';
    return StatefulBuilder(
      builder: (context, setLocalState) {
        final sections = _visibleSections(context)
            .map(
              (section) => _AdminMenuSection(
                section.title,
                section.items
                    .where(
                      (item) => item.label.toLowerCase().contains(
                        searchQuery.trim().toLowerCase(),
                      ),
                    )
                    .toList(),
              ),
            )
            .where((section) => section.items.isNotEmpty)
            .toList();
        final itemCount = sections.fold<int>(
          0,
          (total, section) => total + section.items.length,
        );
        final theme = Theme.of(context);
        if (compact) {
          final allRailItems = sections
              .expand((section) => section.items)
              .toList(growable: false);
          const priorityRoutes = [
            AppRoutes.adminDashboard,
            AppRoutes.adminUsers,
            AppRoutes.adminListings,
            AppRoutes.adminVisits,
            AppRoutes.adminRealEstateReports,
          ];
          final prioritizedRailItems = [
            for (final route in priorityRoutes)
              for (final item in allRailItems)
                if (item.route == route) item,
          ];
          final railItems = prioritizedRailItems.isEmpty
              ? allRailItems.take(4).toList(growable: false)
              : prioritizedRailItems;
          if (railItems.isEmpty) return const SizedBox.shrink();
          final additionalItems = allRailItems
              .where(
                (item) =>
                    !railItems.any((railItem) => railItem.route == item.route),
              )
              .toList(growable: false);
          final activeIndex = railItems.indexWhere(
            (item) => _isActive(item.route),
          );
          return NavigationRail(
            minWidth: 76,
            selectedIndex: activeIndex < 0 ? null : activeIndex,
            labelType: NavigationRailLabelType.none,
            onDestinationSelected: (index) {
              if (index >= 0 && index < railItems.length) {
                onNavigate?.call(railItems[index].route);
              }
            },
            leading: Padding(
              padding: const EdgeInsets.symmetric(vertical: 18),
              child: Tooltip(
                message: 'LogeFacile — Administration',
                child: _brandMark(context),
              ),
            ),
            trailing: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (additionalItems.isNotEmpty)
                  IconButton(
                    onPressed: () => _showMoreModules(context, additionalItems),
                    tooltip: 'Plus de modules',
                    icon: const Icon(Icons.more_horiz),
                  ),
                IconButton(
                  onPressed: onLogout,
                  tooltip: 'Déconnexion',
                  icon: const Icon(Icons.logout_rounded),
                  color: AppColors.danger,
                ),
              ],
            ),
            destinations: [
              for (final item in railItems)
                NavigationRailDestination(
                  icon: Tooltip(message: item.label, child: Icon(item.icon)),
                  selectedIcon: Tooltip(
                    message: item.label,
                    child: Icon(item.icon),
                  ),
                  label: Text(item.label),
                ),
            ],
          );
        }
        return Container(
          width: width,
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            border: Border(
              right: BorderSide(color: theme.colorScheme.outlineVariant),
            ),
          ),
          child: Column(
            children: [
              _buildBrand(context),
              if (!compact) ...[
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                  child: TextField(
                    onChanged: (value) =>
                        setLocalState(() => searchQuery = value),
                    textInputAction: TextInputAction.search,
                    decoration: InputDecoration(
                      hintText: 'Rechercher un espace',
                      prefixIcon: const Icon(Icons.search_rounded, size: 19),
                      suffixText: searchQuery.isEmpty ? null : '$itemCount',
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
              ],
              Divider(height: 1, color: theme.colorScheme.outlineVariant),
              Expanded(
                child: sections.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: Text(
                            'Aucun résultat',
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      )
                    : ListView(
                        padding: EdgeInsets.symmetric(
                          horizontal: compact ? 10 : 14,
                          vertical: 16,
                        ),
                        children: [
                          for (final section in sections) ...[
                            if (!compact)
                              Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  10,
                                  12,
                                  8,
                                  8,
                                ),
                                child: Text(
                                  section.title,
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.9,
                                  ),
                                ),
                              ),
                            for (final item in section.items)
                              _buildItem(context, item),
                          ],
                        ],
                      ),
              ),
              Divider(height: 1, color: theme.colorScheme.outlineVariant),
              _buildAccountFooter(context),
            ],
          ),
        );
      },
    );
  }

  Widget _buildBrand(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(
        compact ? 12 : 20,
        18,
        compact ? 12 : 20,
        20,
      ),
      child: compact
          ? Tooltip(
              message: 'LogeFacile — Administration',
              child: _brandMark(context),
            )
          : Row(
              children: [
                _brandMark(context),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'LogeFacile',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.3,
                        ),
                      ),
                      Text(
                        'Administration',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }

  Widget _brandMark(BuildContext context) => Container(
    width: 44,
    height: 44,
    decoration: BoxDecoration(
      color: AppColors.accent,
      borderRadius: BorderRadius.circular(14),
    ),
    child: Padding(
      padding: const EdgeInsets.all(6),
      child: SvgPicture.asset('assets/images/logefacile_symbol.svg'),
    ),
  );

  Widget _buildItem(BuildContext context, AdminMenuItem item) {
    final theme = Theme.of(context);
    final active = _isActive(item.route);
    final tile = AnimatedContainer(
      duration: const Duration(milliseconds: 160),
      curve: Curves.easeOut,
      margin: const EdgeInsets.symmetric(vertical: 2),
      decoration: BoxDecoration(
        color: active ? AppColors.accentSoft : Colors.transparent,
        borderRadius: BorderRadius.circular(15),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => onNavigate?.call(item.route),
          borderRadius: BorderRadius.circular(15),
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: compact ? 10 : 10,
              vertical: 8,
            ),
            child: Row(
              mainAxisAlignment: compact
                  ? MainAxisAlignment.center
                  : MainAxisAlignment.start,
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: active
                        ? AppColors.accent.withValues(alpha: .34)
                        : AppColors.accentSoft.withValues(alpha: .68),
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Icon(
                    item.icon,
                    size: 20,
                    color: AppColors.accentPressed,
                  ),
                ),
                if (!compact) ...[
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      item.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: theme.colorScheme.onSurface,
                        fontFamily: 'Poppins',
                        fontSize: 12,
                        fontWeight: active ? FontWeight.w700 : FontWeight.w600,
                      ),
                    ),
                  ),
                  if (active)
                    Container(
                      width: 6,
                      height: 6,
                      decoration: const BoxDecoration(
                        color: AppColors.accentPressed,
                        shape: BoxShape.circle,
                      ),
                    ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
    return compact ? Tooltip(message: item.label, child: tile) : tile;
  }

  Widget _buildAccountFooter(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: EdgeInsets.all(compact ? 10 : 16),
      child: compact
          ? Tooltip(
              message: 'Déconnexion',
              child: IconButton(
                onPressed: onLogout,
                tooltip: 'Déconnexion',
                icon: const Icon(Icons.logout_rounded),
                color: AppColors.danger,
              ),
            )
          : Row(
              children: [
                CircleAvatar(
                  radius: 18,
                  backgroundColor: AppColors.accentSoft,
                  foregroundImage: adminAvatar == null || adminAvatar!.isEmpty
                      ? null
                      : NetworkImage(adminAvatar!),
                  child: Text(
                    _initials(adminName),
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: AppColors.black,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        adminName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (adminEmail.isNotEmpty)
                        Text(
                          adminEmail,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: onLogout,
                  tooltip: 'Déconnexion',
                  icon: const Icon(Icons.logout_rounded),
                  color: AppColors.danger,
                ),
              ],
            ),
    );
  }

  String _initials(String value) {
    final parts = value.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty);
    if (parts.isEmpty) return 'LF';
    return parts.take(2).map((p) => p[0].toUpperCase()).join();
  }
}

class _AdminMenuSection {
  const _AdminMenuSection(this.title, this.items);
  final String title;
  final List<AdminMenuItem> items;
}
