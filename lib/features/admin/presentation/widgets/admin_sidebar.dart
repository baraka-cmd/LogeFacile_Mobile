import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../routes/app_routes.dart';
import '../../../auth/presentation/providers/auth_provider.dart';

class AdminMenuItem {
  const AdminMenuItem({
    required this.label,
    required this.icon,
    required this.route,
    this.permission,
    this.adminOnly = false,
  });

  final String label;
  final IconData icon;
  final String route;
  final String? permission;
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

  static const List<_AdminMenuSection> _sections = [
    _AdminMenuSection('PILOTAGE', [
      AdminMenuItem(
        label: 'Tableau de bord',
        icon: Icons.space_dashboard_outlined,
        route: AppRoutes.adminDashboard,
        permission: 'admin.dashboard.view',
      ),
    ]),
    _AdminMenuSection('UTILISATEURS', [
      AdminMenuItem(
        label: 'Comptes et profils',
        icon: Icons.people_alt_outlined,
        route: AppRoutes.adminUsers,
        permission: 'admin.users.view',
      ),
      AdminMenuItem(
        label: 'Vérifications',
        icon: Icons.verified_user_outlined,
        route: AppRoutes.adminKyc,
        permission: 'admin.kyc.view',
      ),
    ]),
    _AdminMenuSection('COMMUNICATION', [
      AdminMenuItem(
        label: 'Notifications',
        icon: Icons.notifications_none_rounded,
        route: AppRoutes.adminNotifications,
        permission: 'admin.notifications.view',
      ),
      AdminMenuItem(
        label: 'Campagnes',
        icon: Icons.campaign_outlined,
        route: AppRoutes.adminNotificationCampaigns,
        permission: 'admin.notifications.campaigns.view',
      ),
      AdminMenuItem(
        label: 'FAQ et assistance',
        icon: Icons.support_agent_outlined,
        route: AppRoutes.adminFaq,
        permission: 'admin.content.faq.view',
      ),
    ]),
    _AdminMenuSection('CONTENUS', [
      AdminMenuItem(
        label: 'Bannières',
        icon: Icons.image_outlined,
        route: AppRoutes.adminBanners,
        permission: 'admin.content.banners.view',
      ),
      AdminMenuItem(
        label: 'Documents légaux',
        icon: Icons.policy_outlined,
        route: AppRoutes.adminLegal,
        permission: 'admin.content.legal.view',
      ),
    ]),
    _AdminMenuSection('GOUVERNANCE', [
      AdminMenuItem(
        label: 'Droits du personnel',
        icon: Icons.admin_panel_settings_outlined,
        route: AppRoutes.adminAccess,
        adminOnly: true,
      ),
      AdminMenuItem(
        label: 'Journal d’audit',
        icon: Icons.history_rounded,
        route: AppRoutes.adminAudit,
        permission: 'admin.audit.view',
      ),
      AdminMenuItem(
        label: 'Paramètres',
        icon: Icons.settings_outlined,
        route: AppRoutes.adminSettings,
        permission: 'admin.settings.view',
      ),
    ]),
  ];

  List<_AdminMenuSection> _visibleSections(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    final sections = <_AdminMenuSection>[];
    for (final section in _sections) {
      final items = section.items.where((item) {
        if (user == null) return item.route == AppRoutes.adminDashboard;
        if (user.isAdmin) return true;
        if (item.adminOnly) return false;
        final permission = item.permission;
        return permission != null && user.permissions.contains(permission);
      }).toList();
      if (items.isNotEmpty) sections.add(_AdminMenuSection(section.title, items));
    }
    return sections;
  }

  bool _isActive(String route) =>
      currentRoute == route || currentRoute.startsWith('$route/');

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final sections = _visibleSections(context);
    return Container(
      width: compact ? 76 : width,
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        border: Border(
          right: BorderSide(color: theme.colorScheme.outlineVariant),
        ),
      ),
      child: Column(
        children: [
          _buildBrand(context),
          Divider(height: 1, color: theme.colorScheme.outlineVariant),
          Expanded(
            child: ListView(
              padding: EdgeInsets.symmetric(
                horizontal: compact ? 10 : 14,
                vertical: 16,
              ),
              children: [
                for (final section in sections) ...[
                  if (!compact)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(10, 12, 8, 8),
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
  }

  Widget _buildBrand(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(compact ? 12 : 20, 22, compact ? 12 : 20, 20),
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
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          color: AppColors.accent,
          borderRadius: BorderRadius.circular(13),
        ),
        child: const Icon(
          Icons.apartment_rounded,
          color: AppColors.black,
          size: 23,
        ),
      );

  Widget _buildItem(BuildContext context, AdminMenuItem item) {
    final theme = Theme.of(context);
    final active = _isActive(item.route);
    final foreground = active
        ? theme.colorScheme.onSurface
        : theme.colorScheme.onSurfaceVariant;
    final tile = AnimatedContainer(
      duration: const Duration(milliseconds: 160),
      curve: Curves.easeOut,
      margin: const EdgeInsets.only(bottom: 4),
      decoration: BoxDecoration(
        color: active ? AppColors.accentSoft : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        border: active
            ? Border.all(color: AppColors.accent.withValues(alpha: 0.35))
            : null,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => onNavigate?.call(item.route),
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: compact ? 12 : 13,
              vertical: 12,
            ),
            child: Row(
              mainAxisAlignment:
                  compact ? MainAxisAlignment.center : MainAxisAlignment.start,
              children: [
                Icon(
                  item.icon,
                  size: 21,
                  color: active ? AppColors.black : foreground,
                ),
                if (!compact) ...[
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      item.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: foreground,
                        fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                      ),
                    ),
                  ),
                  if (active)
                    Container(
                      width: 6,
                      height: 6,
                      decoration: const BoxDecoration(
                        color: AppColors.black,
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
    final parts = value.trim().split(RegExp(r'\\s+')).where((p) => p.isNotEmpty);
    if (parts.isEmpty) return 'LF';
    return parts.take(2).map((p) => p[0].toUpperCase()).join();
  }
}

class _AdminMenuSection {
  const _AdminMenuSection(this.title, this.items);
  final String title;
  final List<AdminMenuItem> items;
}
