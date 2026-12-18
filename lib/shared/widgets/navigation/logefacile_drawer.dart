import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/navigation/navigation_config.dart';
import '../../../features/auth/presentation/providers/auth_provider.dart';
import '../../../features/auth/domain/entities/user_role.dart';
import '../../../routes/app_routes.dart';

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
    navigator.pushNamedAndRemoveUntil(
      route,
      (current) => current.isFirst,
    );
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
    Navigator.of(context).pushNamedAndRemoveUntil(
      AppRoutes.login,
      (route) => false,
    );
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
      padding: const EdgeInsets.fromLTRB(20, 22, 18, 20),
      decoration: const BoxDecoration(
        color: AppColors.black,
        borderRadius: BorderRadius.only(
          topRight: Radius.circular(22),
          bottomRight: Radius.circular(18),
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
                  color: Colors.white.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.home_work_outlined,
                  color: Colors.white,
                  size: 27,
                ),
              ),
              const SizedBox(width: 10),
              const Text(
                'LogeFacile',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
              const Spacer(),
              IconButton(
                tooltip: 'Fermer le menu',
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close, color: Colors.white),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              CircleAvatar(
                radius: 25,
                backgroundColor: Colors.white,
                child: avatar != null && avatar!.isNotEmpty
                    ? ClipOval(
                        child: Image.network(
                          avatar!,
                          width: 50,
                          height: 50,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => Center(
                            child: Text(
                              _initials(name),
                              style: const TextStyle(
                                color: AppColors.navigationPrimary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      )
                    : Text(
                        _initials(name),
                        style: const TextStyle(
                          color: AppColors.navigationPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
              ),
              const SizedBox(width: 12),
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
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                      ),
                    ),
                    if (email != null && email!.isNotEmpty)
                      Text(
                        email!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: 'Poppins',
                          color: Colors.white.withValues(alpha: 0.82),
                          fontSize: 11,
                        ),
                      ),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.17),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        roleLabel,
                        style: const TextStyle(
                          fontFamily: 'Poppins',
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                          fontSize: 10,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (onProfileTap != null)
                IconButton(
                  tooltip: 'Mon profil',
                  onPressed: onProfileTap,
                  icon: const Icon(
                    Icons.arrow_forward_ios,
                    color: Colors.white,
                    size: 15,
                  ),
                ),
            ],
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
    final hasActiveDestination =
        group.destinations.any((item) => item.matches(currentRoute));

    return Theme(
      data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
      child: ExpansionTile(
        key: PageStorageKey<String>('logefacile-drawer-${group.title}'),
        initiallyExpanded: group.initiallyExpanded || hasActiveDestination,
        tilePadding: const EdgeInsets.symmetric(horizontal: 10),
        childrenPadding: const EdgeInsets.only(left: 8, bottom: 6),
        leading: group.icon == null
            ? null
            : Icon(group.icon, size: 18, color: colors.onSurfaceVariant),
        title: Text(
          group.title,
          style: TextStyle(
            fontFamily: 'Poppins',
            fontSize: 10,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.15,
            color: colors.onSurfaceVariant,
          ),
        ),
        trailing: Icon(
          Icons.keyboard_arrow_down_rounded,
          color: colors.onSurfaceVariant,
          size: 20,
        ),
        children: [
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
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Material(
        color: selected
            ? colors.primaryContainer
            : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        child: ListTile(
          dense: true,
          minLeadingWidth: 28,
          contentPadding: const EdgeInsets.symmetric(horizontal: 12),
          leading: Icon(
            selected ? destination.selectedIcon : destination.icon,
            size: 20,
            color: selected ? AppColors.navigationPrimary : colors.onSurfaceVariant,
          ),
          title: Text(
            destination.label,
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 12,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              color: selected ? AppColors.navigationPrimary : colors.onSurface,
            ),
          ),
          trailing: selected
              ? const Icon(Icons.circle, size: 7, color: AppColors.navigationPrimary)
              : null,
          onTap: onTap,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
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
