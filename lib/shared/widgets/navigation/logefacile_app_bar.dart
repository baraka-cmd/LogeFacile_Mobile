import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_colors.dart';
import '../../../features/auth/presentation/providers/auth_provider.dart';
import '../../../features/notifications/presentation/providers/notification_provider.dart';
import '../../../routes/app_routes.dart';
import 'logefacile_profile_menu.dart';

/// AppBar commune aux écrans LogeFacile (propriétaire et locataire).
/// Le titre est fourni par l'écran courant ; les actions restent cohérentes.
class LogeFacileAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final Widget? titleWidget;
  final bool showMenuButton;
  final bool showNotifications;
  final bool showProfileMenu;
  final List<Widget>? actions;

  const LogeFacileAppBar({
    super.key,
    required this.title,
    this.titleWidget,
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
      title: titleWidget ??
          Text(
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
          LogeFacileProfileMenu(
            child: Padding(
              padding: const EdgeInsets.only(left: 4, right: 14),
              child: CircleAvatar(
                radius: 17,
                backgroundColor:
                    AppColors.navigationPrimary.withValues(alpha: 0.12),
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

