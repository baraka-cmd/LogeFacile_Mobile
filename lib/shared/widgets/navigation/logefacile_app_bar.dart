import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_colors.dart';
import '../../../features/auth/presentation/providers/auth_provider.dart';
import '../../../features/notifications/presentation/providers/notification_provider.dart';
import '../../../routes/app_routes.dart';

enum _ProfileAction { profile, settings, help, logout }

/// AppBar commune aux écrans LogeFacile (propriétaire et locataire).
/// Le titre est fourni par l'écran courant ; les actions restent cohérentes.
class LogeFacileAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final bool showMenuButton;
  final bool showNotifications;
  final bool showProfileMenu;
  final List<Widget>? actions;

  const LogeFacileAppBar({
    super.key,
    required this.title,
    this.showMenuButton = true,
    this.showNotifications = true,
    this.showProfileMenu = true,
    this.actions,
  });

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    AuthProvider? auth;
    try {
      auth = context.watch<AuthProvider>();
    } on ProviderNotFoundException {
      // L'AppBar peut aussi être utilisée dans un écran de présentation isolé.
    }
    final user = auth?.user;
    var unreadCount = 0;
    try {
      unreadCount = context.watch<NotificationProvider>().unreadCount;
    } on ProviderNotFoundException {
      // Certains écrans isolés et tests n'injectent pas le centre de notifications.
    }
    final theme = Theme.of(context);

    return AppBar(
      backgroundColor: theme.colorScheme.surface,
      foregroundColor: theme.colorScheme.onSurface,
      elevation: 0,
      scrolledUnderElevation: 1,
      titleSpacing: showMenuButton ? 4 : null,
      leading: showMenuButton
          ? Builder(
              builder: (context) => IconButton(
                tooltip: 'Ouvrir le menu',
                onPressed: () => Scaffold.of(context).openDrawer(),
                icon: const Icon(Icons.menu_rounded, size: 25),
              ),
            )
          : null,
      title: Text(
        title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: theme.textTheme.titleMedium?.copyWith(
          fontFamily: 'Poppins',
          fontWeight: FontWeight.w700,
          color: theme.colorScheme.onSurface,
        ),
      ),
      actions: [
        if (showNotifications)
          IconButton(
            tooltip: 'Notifications',
            onPressed: () => Navigator.of(context).pushNamed(
              AppRoutes.notifications,
            ),
            icon: _NotificationIcon(count: unreadCount),
          ),
        if (showProfileMenu && user != null)
          PopupMenuButton<_ProfileAction>(
            tooltip: 'Menu du compte',
            onSelected: (action) => _handleProfileAction(context, action),
            offset: const Offset(0, 48),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
            itemBuilder: (context) => const [
              PopupMenuItem(
                value: _ProfileAction.profile,
                child: _ProfileMenuLabel(
                  icon: Icons.person_outline,
                  label: 'Mon profil',
                ),
              ),
              PopupMenuItem(
                value: _ProfileAction.settings,
                child: _ProfileMenuLabel(
                  icon: Icons.settings_outlined,
                  label: 'Paramètres',
                ),
              ),
              PopupMenuItem(
                value: _ProfileAction.help,
                child: _ProfileMenuLabel(
                  icon: Icons.help_outline,
                  label: 'Aide et assistance',
                ),
              ),
              PopupMenuDivider(),
              PopupMenuItem(
                value: _ProfileAction.logout,
                child: _ProfileMenuLabel(
                  icon: Icons.logout,
                  label: 'Se déconnecter',
                  destructive: true,
                ),
              ),
            ],
            child: Padding(
              padding: const EdgeInsets.only(left: 4, right: 14),
              child: CircleAvatar(
                radius: 17,
                backgroundColor: AppColors.navigationPrimary.withValues(alpha: 0.12),
                child: user.avatar != null && user.avatar!.isNotEmpty
                    ? ClipOval(
                        child: Image.network(
                          user.avatar!,
                          width: 34,
                          height: 34,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => Text(
                            user.initials,
                            style: const TextStyle(
                              color: AppColors.navigationPrimary,
                              fontFamily: 'Poppins',
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      )
                    : Text(
                        user.initials,
                        style: const TextStyle(
                          color: AppColors.navigationPrimary,
                          fontFamily: 'Poppins',
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
              ),
            ),
          ),
        ...?actions,
      ],
    );
  }

  void _handleProfileAction(BuildContext context, _ProfileAction action) {
    switch (action) {
      case _ProfileAction.profile:
        Navigator.of(context).pushNamed(AppRoutes.profile);
        break;
      case _ProfileAction.settings:
        Navigator.of(context).pushNamed(AppRoutes.preferences);
        break;
      case _ProfileAction.help:
        Navigator.of(context).pushNamed(AppRoutes.support);
        break;
      case _ProfileAction.logout:
        _confirmLogout(context);
        break;
    }
  }

  Future<void> _confirmLogout(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Se déconnecter ?'),
        content: const Text('Votre session sera fermée sur cet appareil.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Déconnexion'),
          ),
        ],
      ),
    );

    if (confirmed != true || !context.mounted) return;
    await context.read<AuthProvider>().logout();
    if (!context.mounted) return;
    Navigator.of(context).pushNamedAndRemoveUntil(
      AppRoutes.login,
      (route) => false,
    );
  }
}

class _NotificationIcon extends StatelessWidget {
  final int count;

  const _NotificationIcon({required this.count});

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        const Icon(Icons.notifications_none_rounded, size: 24),
        if (count > 0)
          Positioned(
            right: -5,
            top: -5,
            child: Container(
              constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
              padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 1),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.error,
                shape: BoxShape.circle,
                border: Border.all(
                  color: Theme.of(context).colorScheme.surface,
                  width: 1.5,
                ),
              ),
              child: Text(
                count > 99 ? '99+' : '$count',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 8,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _ProfileMenuLabel extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool destructive;

  const _ProfileMenuLabel({
    required this.icon,
    required this.label,
    this.destructive = false,
  });

  @override
  Widget build(BuildContext context) {
    final color = destructive
        ? Theme.of(context).colorScheme.error
        : Theme.of(context).colorScheme.onSurface;
    return Row(
      children: [
        Icon(icon, size: 19, color: color),
        const SizedBox(width: 12),
        Text(
          label,
          style: TextStyle(
            fontFamily: 'Poppins',
            fontSize: 12,
            color: color,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}
