import 'package:flutter/material.dart';

/// Barre d'en-tête partagée par toutes les pages du backoffice.
class AdminAppBar extends StatelessWidget implements PreferredSizeWidget {
  const AdminAppBar({
    super.key,
    required this.title,
    this.subtitle,
    this.notificationCount = 0,
    this.adminName = 'Administration LogeFacile',
    this.adminAvatar,
    this.onMenuTap,
    this.leading,
    this.onNotificationsTap,
    this.onProfileTap,
    this.actions,
    this.showMenuButton = true,
    this.showProfile = true,
    this.showNotifications = true,
  });

  static const double toolbarHeight = 72;

  final String title;
  final String? subtitle;
  final int notificationCount;
  final String adminName;
  final String? adminAvatar;
  final VoidCallback? onMenuTap;
  final Widget? leading;
  final VoidCallback? onNotificationsTap;
  final VoidCallback? onProfileTap;
  final List<Widget>? actions;
  final bool showMenuButton;
  final bool showProfile;
  final bool showNotifications;

  @override
  Size get preferredSize => const Size.fromHeight(toolbarHeight);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Material(
      color: colors.surface,
      child: Container(
        height: toolbarHeight,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: colors.outlineVariant)),
        ),
        child: Row(
          children: [
            if (leading != null) ...[
              leading!,
              const SizedBox(width: 8),
            ] else if (showMenuButton) ...[
              IconButton(
                onPressed: onMenuTap,
                tooltip: 'Ouvrir la navigation',
                style: IconButton.styleFrom(foregroundColor: colors.onSurface),
                icon: const Icon(Icons.menu_rounded),
              ),
              const SizedBox(width: 12),
            ],
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.25,
                    ),
                  ),
                  if (subtitle != null && subtitle!.trim().isNotEmpty)
                    Text(
                      subtitle!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
            ),
            ...?actions,
            if (showNotifications)
              IconButton(
                onPressed: onNotificationsTap,
                tooltip: notificationCount > 0
                    ? '$notificationCount notifications non lues'
                    : 'Notifications',
                style: IconButton.styleFrom(
                  minimumSize: const Size(48, 48),
                  foregroundColor: colors.onSurface,
                ),
                icon: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    const Icon(Icons.notifications_none_rounded, size: 23),
                    if (notificationCount > 0)
                      Positioned(
                        top: -5,
                        right: -7,
                        child: Container(
                          constraints: const BoxConstraints(
                            minWidth: 17,
                            minHeight: 17,
                          ),
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: theme.colorScheme.primary,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: colors.surface,
                              width: 1.5,
                            ),
                          ),
                          child: Text(
                            notificationCount > 99
                                ? '99+'
                                : '$notificationCount',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: theme.colorScheme.onPrimary,
                              fontSize: 9,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            if (showProfile) ...[
              const SizedBox(width: 8),
              InkWell(
                onTap: onProfileTap,
                borderRadius: BorderRadius.circular(24),
                child: Padding(
                  padding: const EdgeInsets.all(4),
                  child: CircleAvatar(
                    radius: 19,
                    backgroundColor: colors.primaryContainer,
                    foregroundImage: adminAvatar == null || adminAvatar!.isEmpty
                        ? null
                        : NetworkImage(adminAvatar!),
                    child: Text(
                      _initials(adminName),
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: colors.onPrimaryContainer,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  String _initials(String value) {
    final parts = value.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty);
    if (parts.isEmpty) return 'LF';
    return parts.take(2).map((p) => p[0].toUpperCase()).join();
  }
}
