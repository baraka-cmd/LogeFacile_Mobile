import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/navigation/navigation_config.dart';
import '../../../features/auth/domain/entities/user_role.dart';
import '../../../features/auth/presentation/providers/auth_provider.dart';
import '../../../routes/app_routes.dart';

/// Barre inférieure LogeFacile construite depuis la même configuration que
/// le Drawer. Les actions principales et les routes ne sont donc pas dupliquées.
class LogeFacileBottomNavigation extends StatelessWidget {
  const LogeFacileBottomNavigation({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider?>();
    final role = !(auth?.isAuthenticated ?? false)
        ? UserRole.guest
        : (auth?.user?.isOwner == true || auth?.isOwner == true)
            ? UserRole.owner
            : (auth?.user?.isTenant == true || auth?.isTenant == true)
                ? UserRole.tenant
                : UserRole.guest;
    final destinations =
        LogeFacileNavigationConfig.forRole(role).bottomDestinations;
    final currentRoute = ModalRoute.of(context)?.settings.name;
    final selectedIndex = destinations.indexWhere(
      (destination) => destination.matches(currentRoute),
    );

    if (destinations.isEmpty) return const SizedBox.shrink();

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
        child: Container(
          constraints: const BoxConstraints(minHeight: 68),
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 7),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: Theme.of(context).colorScheme.outlineVariant,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.07),
                blurRadius: 18,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Row(
            children: [
              for (var index = 0; index < destinations.length; index++)
                Expanded(
                  child: _BottomDestination(
                    destination: destinations[index],
                    selected: selectedIndex == index,
                    avatar: destinations[index].label == 'Profil'
                        ? auth?.user?.avatar
                        : null,
                    onTap: () => _navigate(context, destinations[index].route),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  void _navigate(BuildContext context, String route) {
    if (ModalRoute.of(context)?.settings.name == route) return;
    final navigator = Navigator.of(context);
    if (route == AppRoutes.home || route == AppRoutes.ownerDashboard) {
      navigator.popUntil((current) => current.isFirst);
      return;
    }
    navigator.pushNamedAndRemoveUntil(
      route,
      (current) => current.isFirst,
    );
  }
}

class _BottomDestination extends StatelessWidget {
  final NavigationDestinationConfig destination;
  final bool selected;
  final String? avatar;
  final VoidCallback onTap;

  const _BottomDestination({
    required this.destination,
    required this.selected,
    required this.avatar,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final accent = AppColors.navigationPrimary;

    if (destination.isPrimaryAction) {
      return Semantics(
        label: destination.label,
        button: true,
        child: SizedBox(
          height: 48,
          child: Center(
            child: Tooltip(
              message: destination.label,
              child: Material(
                color: accent,
                elevation: 2,
                shape: const CircleBorder(),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: onTap,
                  child: const SizedBox(
                    width: 48,
                    height: 48,
                    child: Icon(Icons.add_rounded, color: Colors.white, size: 29),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Semantics(
      label: destination.label,
      selected: selected,
      button: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(15),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 3, horizontal: 1),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                curve: Curves.easeOut,
                width: 40,
                height: 32,
                decoration: BoxDecoration(
                  color: selected
                      ? accent.withValues(alpha: 0.12)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(12),
                ),
                alignment: Alignment.center,
                child: avatar != null && avatar!.isNotEmpty
                    ? CircleAvatar(
                        radius: 11,
                        backgroundColor: accent.withValues(alpha: 0.12),
                        child: ClipOval(
                          child: Image.network(
                            avatar!,
                            width: 22,
                            height: 22,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => Icon(
                              selected ? Icons.person : Icons.person_outline,
                              size: 17,
                              color: accent,
                            ),
                          ),
                        ),
                      )
                    : Icon(
                        selected
                            ? destination.selectedIcon
                            : destination.icon,
                        size: 21,
                        color: selected ? accent : colors.onSurfaceVariant,
                      ),
              ),
              const SizedBox(height: 3),
              Text(
                destination.bottomLabel ?? destination.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 9.5,
                  height: 1.1,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: selected ? accent : colors.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
