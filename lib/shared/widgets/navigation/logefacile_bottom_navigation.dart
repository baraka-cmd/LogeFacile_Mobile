import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/navigation/navigation_config.dart';
import '../../../features/shared/auth/domain/entities/user_role.dart';
import '../../../features/shared/auth/presentation/providers/auth_provider.dart';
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
    final destinations = LogeFacileNavigationConfig.forRole(
      role,
    ).bottomDestinations;
    final currentRoute = ModalRoute.of(context)?.settings.name;
    final selectedIndex = destinations.indexWhere(
      (destination) => destination.matches(currentRoute),
    );

    if (destinations.isEmpty) return const SizedBox.shrink();

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 6, 12, 8),
        child: Container(
          padding: const EdgeInsets.fromLTRB(5, 8, 5, 8),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            borderRadius: BorderRadius.circular(25),
            border: Border.all(
              color: Theme.of(context).colorScheme.outlineVariant,
            ),
            boxShadow: [
              BoxShadow(
                color: Theme.of(
                  context,
                ).colorScheme.shadow.withValues(alpha: 0.075),
                blurRadius: 18,
                offset: const Offset(0, 5),
              ),
              BoxShadow(
                color: AppColors.accent.withValues(alpha: 0.08),
                blurRadius: 12,
                offset: const Offset(0, 2),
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
    navigator.pushNamedAndRemoveUntil(route, (current) => current.isFirst);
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
    final accent = AppColors.navigationPrimary;

    if (destination.isPrimaryAction) {
      return Semantics(
        label: destination.label,
        selected: selected,
        button: true,
        child: SizedBox(
          height: 48,
          child: Center(
            child: Tooltip(
              message: destination.label,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                width: selected ? 52 : 48,
                height: selected ? 52 : 48,
                decoration: BoxDecoration(
                  color: selected ? AppColors.accentPressed : accent,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: accent.withValues(alpha: selected ? .28 : .18),
                      blurRadius: selected ? 12 : 7,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Material(
                  color: Colors.transparent,
                  shape: const CircleBorder(),
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: onTap,
                    child: Icon(
                      selected ? destination.selectedIcon : destination.icon,
                      color: AppColors.black,
                      size: 29,
                    ),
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
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 1),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeOut,
                    width: selected ? 48 : 42,
                    height: 36,
                    padding: const EdgeInsets.all(5),
                    decoration: BoxDecoration(
                      color: selected
                          ? AppColors.accentSoft
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(15),
                      border: selected
                          ? Border.all(
                              color: AppColors.accent.withValues(alpha: .24),
                            )
                          : null,
                    ),
                    alignment: Alignment.center,
                    child: avatar != null && avatar!.isNotEmpty
                        ? Container(
                            width: 25,
                            height: 25,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: selected
                                    ? AppColors.accentPressed
                                    : Colors.transparent,
                                width: 2,
                              ),
                            ),
                            child: ClipOval(
                              child: Image.network(
                                avatar!,
                                width: 22,
                                height: 22,
                                fit: BoxFit.cover,
                                errorBuilder: (_, _, _) => Icon(
                                  selected
                                      ? Icons.person
                                      : Icons.person_outline,
                                  size: 20,
                                  color: selected
                                      ? AppColors.accentPressed
                                      : AppColors.accentPressed.withValues(
                                          alpha: .7,
                                        ),
                                ),
                              ),
                            ),
                          )
                        : AnimatedSwitcher(
                            duration: const Duration(milliseconds: 200),
                            transitionBuilder: (child, animation) =>
                                ScaleTransition(scale: animation, child: child),
                            child: Icon(
                              selected
                                  ? destination.selectedIcon
                                  : destination.icon,
                              key: ValueKey<bool>(selected),
                              size: selected ? 24 : 22,
                              color: selected
                                  ? AppColors.accentPressed
                                  : AppColors.accentPressed.withValues(
                                      alpha: .7,
                                    ),
                            ),
                          ),
                  ),
                ],
              ),
              const SizedBox(height: 3),
              Text(
                destination.bottomLabel ?? destination.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 11,
                  height: 1.1,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                  color: selected ? AppColors.black : AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
