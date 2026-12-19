import 'package:flutter/material.dart';

/// En-tête administratif historique conservé pour compatibilité.
/// Utilise exclusivement les tokens du thème LogeFacile.
class AdminHeader extends StatelessWidget {
  const AdminHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.notificationCount = 0,
    this.adminName = 'Administration LogeFacile',
    this.adminAvatar,
    this.onNotificationsTap,
    this.onProfileTap,
    this.onSearch,
    this.searchPlaceholder = 'Rechercher...',
  });

  final String title;
  final String? subtitle;
  final int notificationCount;
  final String adminName;
  final String? adminAvatar;
  final VoidCallback? onNotificationsTap;
  final VoidCallback? onProfileTap;
  final ValueChanged<String>? onSearch;
  final String searchPlaceholder;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 760;
        final heading = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
                letterSpacing: -0.3,
              ),
            ),
            if (subtitle != null && subtitle!.isNotEmpty)
              Text(
                subtitle!,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
          ],
        );
        final search = ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: TextField(
            onChanged: onSearch,
            decoration: InputDecoration(
              hintText: searchPlaceholder,
              prefixIcon: const Icon(Icons.search_rounded),
              filled: true,
              fillColor: colors.surfaceContainerHigh,
              contentPadding: const EdgeInsets.symmetric(vertical: 10),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: colors.outlineVariant),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: colors.outlineVariant),
              ),
            ),
          ),
        );
        final actions = Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              onPressed: onNotificationsTap,
              tooltip: 'Notifications',
              icon: Badge(
                isLabelVisible: notificationCount > 0,
                label: Text(notificationCount > 99 ? '99+' : '$notificationCount'),
                child: const Icon(Icons.notifications_none_rounded),
              ),
            ),
            const SizedBox(width: 8),
            InkWell(
              onTap: onProfileTap,
              borderRadius: BorderRadius.circular(24),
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
          ],
        );

        return Container(
          width: double.infinity,
          padding: EdgeInsets.all(compact ? 16 : 22),
          decoration: BoxDecoration(
            color: colors.surface,
            border: Border(
              bottom: BorderSide(color: colors.outlineVariant),
            ),
          ),
          child: compact
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [Expanded(child: heading), actions]),
                    if (onSearch != null) ...[
                      const SizedBox(height: 14),
                      search,
                    ],
                  ],
                )
              : Row(
                  children: [
                    Expanded(flex: 2, child: heading),
                    if (onSearch != null) ...[
                      const SizedBox(width: 24),
                      Expanded(flex: 2, child: search),
                    ],
                    const SizedBox(width: 20),
                    actions,
                  ],
                ),
        );
      },
    );
  }

  String _initials(String value) {
    final parts = value.trim().split(RegExp(r'\s+')).where((part) => part.isNotEmpty);
    if (parts.isEmpty) return 'LF';
    return parts.take(2).map((part) => part[0].toUpperCase()).join();
  }
}
