import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_colors.dart';
import '../../../features/shared/auth/presentation/providers/auth_provider.dart';
import '../../../routes/app_routes.dart';

enum _ProfileMenuAction { profile, preferences, support, logout }

/// Menu de compte partagé par les AppBars LogeFacile.
class LogeFacileProfileMenu extends StatelessWidget {
  final Widget child;

  const LogeFacileProfileMenu({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<_ProfileMenuAction>(
      tooltip: 'Menu du compte',
      onSelected: (action) => _handleAction(context, action),
      itemBuilder: (context) => [
        const PopupMenuItem(
          value: _ProfileMenuAction.profile,
          child: _MenuItem(
            icon: Icons.person_outline_rounded,
            label: 'Mon profil',
          ),
        ),
        const PopupMenuItem(
          value: _ProfileMenuAction.preferences,
          child: _MenuItem(
            icon: Icons.settings_outlined,
            label: 'Paramètres',
          ),
        ),
        const PopupMenuItem(
          value: _ProfileMenuAction.support,
          child: _MenuItem(
            icon: Icons.help_outline_rounded,
            label: 'Aide et assistance',
          ),
        ),
        const PopupMenuDivider(),
        const PopupMenuItem(
          value: _ProfileMenuAction.logout,
          child: _MenuItem(
            icon: Icons.logout_rounded,
            label: 'Déconnexion',
            color: AppColors.error,
          ),
        ),
      ],
      child: child,
    );
  }

  void _handleAction(BuildContext context, _ProfileMenuAction action) {
    switch (action) {
      case _ProfileMenuAction.profile:
        Navigator.of(context).pushNamed(AppRoutes.profile);
        return;
      case _ProfileMenuAction.preferences:
        Navigator.of(context).pushNamed(AppRoutes.preferences);
        return;
      case _ProfileMenuAction.support:
        Navigator.of(context).pushNamed(AppRoutes.support);
        return;
      case _ProfileMenuAction.logout:
        _confirmLogout(context);
        return;
    }
  }

  Future<void> _confirmLogout(BuildContext context) async {
    final shouldLogout = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Déconnexion'),
        content: const Text('Voulez-vous vraiment vous déconnecter ?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.error,
            ),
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

class _MenuItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color? color;

  const _MenuItem({
    required this.icon,
    required this.label,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final textColor = color ?? Theme.of(context).colorScheme.onSurface;
    return Row(
      children: [
        Icon(icon, size: 19, color: textColor),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: textColor,
              fontFamily: 'Poppins',
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }
}
