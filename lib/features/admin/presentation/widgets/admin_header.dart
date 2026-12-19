import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';

/// En-tête administratif historique conservé pour les écrans qui l'utilisent.
/// Les couleurs, la typographie et les états proviennent du thème LogeFacile.
class AdminHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final int notificationCount;
  final String adminName;
  final String? adminAvatar;
  final VoidCallback? onNotificationsTap;
  final VoidCallback? onProfileTap;
  final ValueChanged<String>? onSearch;
  final String searchPlaceholder;

  const AdminHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.notificationCount = 0,
    this.adminName = 'Admin',
    this.adminAvatar,
    this.onNotificationsTap,
    this.onProfileTap,
    this.onSearch,
    this.searchPlaceholder = 'Rechercher...',
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 760;
        final colors = Theme.of(context).colorScheme;
        return Container(
          padding: EdgeInsets.symmetric(
            horizontal: compact ? 16 : 24,
            vertical: compact ? 12 : 16,
          ),
          decoration: BoxDecoration(
            color: colors.surface,
            border: Border(
              bottom: BorderSide(color: colors.outlineVariant),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                        ),
                        if (subtitle != null) ...[
                          const SizedBox(height: 3),
                          Text(
                            subtitle!,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                  color: colors.onSurfaceVariant,
                                ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  _buildNotificationButton(context),
                  const SizedBox(width: 8),
                  _buildAdminProfile(context),
                ],
              ),
              if (onSearch != null) ...[
                SizedBox(height: compact ? 12 : 14),
                _buildSearchBar(context),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _buildSearchBar(BuildContext context) {
    return TextField(
      onChanged: onSearch,
      textInputAction: TextInputAction.search,
      style: Theme.of(context).textTheme.bodyMedium,
      decoration: InputDecoration(
        hintText: searchPlaceholder,
        prefixIcon: const Icon(Icons.search_rounded),
        isDense: true,
        filled: true,
        fillColor: Theme.of(context).colorScheme.surfaceContainerLow,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
        ),
      ),
    );
  }

  Widget _buildNotificationButton(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        IconButton(
          onPressed: onNotificationsTap,
          tooltip: 'Notifications',
          icon: Icon(Icons.notifications_outlined, color: colors.onSurface),
        ),
        if (notificationCount > 0)
          Positioned(
            top: 3,
            right: 3,
            child: Container(
              constraints: const BoxConstraints(minWidth: 17, minHeight: 17),
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
              decoration: BoxDecoration(
                color: AppColors.danger,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: colors.surface, width: 1.5),
              ),
              child: Text(
                notificationCount > 99 ? '99+' : '$notificationCount',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 9,
                  fontWeight: FontWeight.w700,
                  color: AppColors.white,
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildAdminProfile(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return InkWell(
      onTap: onProfileTap,
      borderRadius: BorderRadius.circular(24),
      child: CircleAvatar(
        radius: 18,
        backgroundColor: colors.primaryContainer,
        foregroundColor: colors.onPrimaryContainer,
        child: ClipOval(
          child: adminAvatar != null && adminAvatar!.trim().isNotEmpty
              ? Image.network(
                  adminAvatar!,
                  width: 36,
                  height: 36,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) =>
                      _buildInitials(context),
                )
              : _buildInitials(context),
        ),
      ),
    );
  }

  Widget _buildInitials(BuildContext context) {
    return Center(
      child: Text(
        _getInitials(adminName),
        style: TextStyle(
          fontFamily: 'Poppins',
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: Theme.of(context).colorScheme.onPrimaryContainer,
        ),
      ),
    );
  }

  String _getInitials(String name) {
    final parts = name.trim().split(RegExp(r'\\s+')).where((part) => part.isNotEmpty);
    final values = parts.take(2).map((part) => part.characters.first.toUpperCase()).toList();
    return values.isEmpty ? 'A' : values.join();
  }
}
