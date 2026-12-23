import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/navigation/navigation_config.dart';
import '../../../features/shared/auth/presentation/providers/auth_provider.dart';
import '../../../features/shared/auth/domain/entities/user_role.dart';
import '../../../routes/app_routes.dart';
import '../../../features/shared/messaging/presentation/providers/messaging_provider.dart';

/// Drawer partagé entre locataires et propriétaires.
/// Les groupes et routes proviennent de NavigationConfig (source unique).
class LogeFacileDrawer extends StatelessWidget {
  const LogeFacileDrawer({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider?>();
    final user = auth?.user;
    final role = !(auth?.isAuthenticated ?? false)
        ? UserRole.guest
        : (user?.isOwner == true || auth?.isOwner == true)
        ? UserRole.owner
        : (user?.isTenant == true || auth?.isTenant == true)
        ? UserRole.tenant
        : UserRole.guest;
    final config = LogeFacileNavigationConfig.forRole(role);
    final currentRoute = ModalRoute.of(context)?.settings.name;

    return Drawer(
      width: MediaQuery.sizeOf(context).width * 0.84,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.horizontal(right: Radius.circular(22)),
      ),
      child: SafeArea(
        child: Column(
          children: [
            _DrawerHeader(
              name: user?.fullName ?? 'Bienvenue sur LogeFacile',
              email: user?.email,
              avatar: user?.avatar,
              roleLabel: role == UserRole.owner
                  ? 'Espace propriétaire'
                  : role == UserRole.tenant
                  ? 'Espace locataire'
                  : 'Visiteur',
              onProfileTap: user == null
                  ? null
                  : () => _navigate(context, AppRoutes.profile),
            ),
            Expanded(
              child: ListView(
                key: const ValueKey('logefacile-drawer-list'),
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 14),
                children: [
                  for (final group in config.groups)
                    _NavigationGroup(
                      group: group,
                      currentRoute: currentRoute,
                      onDestinationTap: (destination) =>
                          _navigate(context, destination.route),
                    ),
                ],
              ),
            ),
            if (auth?.isAuthenticated == true)
              _DrawerFooter(onLogout: () => _confirmLogout(context)),
          ],
        ),
      ),
    );
  }

  void _navigate(BuildContext context, String route) {
    final currentRoute = ModalRoute.of(context)?.settings.name;
    final navigator = Navigator.of(context);
    navigator.pop();
    if (currentRoute == route) return;
    if (route == AppRoutes.home || route == AppRoutes.ownerDashboard) {
      navigator.popUntil((current) => current.isFirst);
      return;
    }
    navigator.pushNamedAndRemoveUntil(route, (current) => current.isFirst);
  }

  Future<void> _confirmLogout(BuildContext context) async {
    final shouldLogout = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Se déconnecter ?'),
        content: const Text(
          'Votre session LogeFacile sera fermée sur cet appareil.',
        ),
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

    if (shouldLogout != true || !context.mounted) return;
    await context.read<AuthProvider>().logout();
    if (!context.mounted) return;
    Navigator.of(
      context,
    ).pushNamedAndRemoveUntil(AppRoutes.login, (route) => false);
  }
}

class _DrawerHeader extends StatelessWidget {
  final String name;
  final String? email;
  final String? avatar;
  final String roleLabel;
  final VoidCallback? onProfileTap;

  const _DrawerHeader({
    required this.name,
    required this.email,
    required this.avatar,
    required this.roleLabel,
    required this.onProfileTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(18, 18, 14, 18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Theme.of(context).colorScheme.surface,
            Theme.of(context).colorScheme.surfaceContainerHigh,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: Border(
          bottom: BorderSide(
            color: Theme.of(context).colorScheme.outlineVariant,
          ),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.accent,
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.accentPressed.withValues(alpha: .2),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Icon(
                  Icons.home_work_rounded,
                  color: AppColors.black,
                  size: 27,
                ),
              ),
              const SizedBox(width: 10),
              Text(
                'LogeFacile',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: AppColors.black,
                ),
              ),
              const Spacer(),
              IconButton(
                tooltip: 'Fermer le menu',
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close, color: AppColors.textSecondary),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Material(
            color: Theme.of(context).colorScheme.surfaceContainerHigh,
            borderRadius: BorderRadius.circular(17),
            child: InkWell(
              borderRadius: BorderRadius.circular(17),
              onTap: onProfileTap,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: AppColors.accent.withValues(alpha: .75),
                          width: 2,
                        ),
                      ),
                      child: ClipOval(
                        child: avatar != null && avatar!.isNotEmpty
                            ? Image.network(
                                avatar!,
                                fit: BoxFit.cover,
                                errorBuilder: (_, _, _) =>
                                    _AvatarInitials(value: _initials(name)),
                              )
                            : _AvatarInitials(value: _initials(name)),
                      ),
                    ),
                    const SizedBox(width: 11),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontFamily: 'Poppins',
                              color: AppColors.black,
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                            ),
                          ),
                          if (email != null && email!.isNotEmpty)
                            Text(
                              email!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontFamily: 'Poppins',
                                color: AppColors.textSecondary,
                                fontSize: 10,
                              ),
                            ),
                          const SizedBox(height: 5),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.accentSoft,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              roleLabel,
                              style: const TextStyle(
                                fontFamily: 'Poppins',
                                color: AppColors.accentPressed,
                                fontWeight: FontWeight.w700,
                                fontSize: 9,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (onProfileTap != null)
                      const Icon(
                        Icons.chevron_right_rounded,
                        color: AppColors.textMuted,
                      ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _initials(String value) {
    final parts = value.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty);
    if (parts.isEmpty) return 'LF';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return '${parts.first.substring(0, 1)}${parts.last.substring(0, 1)}'
        .toUpperCase();
  }
}

class _AvatarInitials extends StatelessWidget {
  const _AvatarInitials({required this.value});

  final String value;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: AppColors.accentSoft,
    child: Center(
      child: Text(
        value,
        style: const TextStyle(
          color: AppColors.accentPressed,
          fontWeight: FontWeight.w700,
        ),
      ),
    ),
  );
}

class _NavigationGroup extends StatelessWidget {
  final NavigationGroupConfig group;
  final String? currentRoute;
  final ValueChanged<NavigationDestinationConfig> onDestinationTap;

  const _NavigationGroup({
    required this.group,
    required this.currentRoute,
    required this.onDestinationTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 6),
            child: Text(
              group.title,
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 10,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.15,
                color: colors.onSurfaceVariant,
              ),
            ),
          ),
          for (final destination in group.destinations)
            _DrawerDestination(
              destination: destination,
              selected: destination.matches(currentRoute),
              onTap: () => onDestinationTap(destination),
            ),
        ],
      ),
    );
  }
}

class _DrawerDestination extends StatelessWidget {
  final NavigationDestinationConfig destination;
  final bool selected;
  final VoidCallback onTap;

  const _DrawerDestination({
    required this.destination,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final unreadCount = destination.route == AppRoutes.conversations
        ? context.watch<MessagingProvider?>()?.totalUnreadCount ?? 0
        : 0;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Material(
        color: selected
            ? Theme.of(context).colorScheme.primaryContainer
            : Colors.transparent,
        borderRadius: BorderRadius.circular(15),
        child: ListTile(
          minLeadingWidth: 42,
          contentPadding: const EdgeInsets.symmetric(horizontal: 10),
          leading: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: selected
                  ? Theme.of(context).colorScheme.primary.withValues(alpha: .24)
                  : Theme.of(context).colorScheme.surfaceContainerHigh,
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(
              selected ? destination.selectedIcon : destination.icon,
              size: 20,
              color: AppColors.accentPressed,
            ),
          ),
          title: Text(
            destination.label,
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 12,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
              color: colors.onSurface,
            ),
          ),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (unreadCount > 0) ...[
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.accent,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    unreadCount > 99 ? '99+' : '$unreadCount',
                    style: const TextStyle(
                      color: AppColors.black,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
              ],
              selected
                  ? const Icon(
                      Icons.circle,
                      size: 7,
                      color: AppColors.accentPressed,
                    )
                  : const Icon(
                      Icons.chevron_right_rounded,
                      size: 20,
                      color: AppColors.textMuted,
                    ),
            ],
          ),
          onTap: onTap,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
        ),
      ),
    );
  }
}

class _DrawerFooter extends StatelessWidget {
  final VoidCallback onLogout;

  const _DrawerFooter({required this.onLogout});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: colors.outlineVariant)),
      ),
      child: SizedBox(
        width: double.infinity,
        child: TextButton.icon(
          onPressed: onLogout,
          icon: const Icon(Icons.logout_rounded, size: 18),
          label: const Text('Se déconnecter'),
          style: TextButton.styleFrom(
            foregroundColor: colors.error,
            backgroundColor: colors.error.withValues(alpha: 0.07),
            padding: const EdgeInsets.symmetric(vertical: 13),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
      ),
    );
  }
}
