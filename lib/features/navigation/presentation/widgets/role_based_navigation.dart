// ============================================
// NAVIGATION INFÉRIEURE FLOTTANTE SELON LE RÔLE
// ============================================
// Affiche les onglets adaptés au rôle de l'utilisateur.
// Design : Floating Bottom Navigation avec capsule
// coulissante, animations fluides et badges dynamiques.
// Supporte l'avatar de profil dans la navigation.
// ============================================

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../auth/domain/entities/user_role.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../../routes/app_routes.dart';

class RoleBasedNavigation extends StatefulWidget {
  final Map<UserRole, List<NavigationItem>> roleItems;
  final void Function(int index)? onItemSelected;

  const RoleBasedNavigation({
    super.key,
    required this.roleItems,
    this.onItemSelected,
  });

  @override
  State<RoleBasedNavigation> createState() => _RoleBasedNavigationState();
}

class _RoleBasedNavigationState extends State<RoleBasedNavigation> {
  int _currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    final currentRole = _getCurrentRole(authProvider);
    final avatarUrl = authProvider.user?.avatar;

    final items = widget.roleItems[currentRole] ?? [];
    final selectedIndex = _selectedIndex(items);

    if (items.isEmpty) {
      return const SizedBox.shrink();
    }

    return Container(
      margin: const EdgeInsets.fromLTRB(12, 6, 12, 8),
      padding: const EdgeInsets.fromLTRB(5, 8, 5, 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(25),
        border: Border.all(color: AppColors.borderColor),
        boxShadow: [
          BoxShadow(
            color: AppColors.black.withValues(alpha: 0.075),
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
      child: SafeArea(
        top: false,
        bottom: true,
        child: Row(
          children: List.generate(items.length, (index) {
            final item = items[index];
            final isSelected = selectedIndex == index;

            return Expanded(
              child: _buildNavItem(
                item: item,
                isSelected: isSelected,
                avatarUrl: avatarUrl,
                onTap: () {
                  if (item.routeName != null &&
                      item.routeName != AppRoutes.home) {
                    if (item.routeName ==
                        ModalRoute.of(context)?.settings.name) {
                      return;
                    }
                    Navigator.of(context).pushNamed(item.routeName!);
                    return;
                  }
                  setState(() {
                    _currentIndex = index;
                  });
                  widget.onItemSelected?.call(index);
                  item.onTap?.call();
                },
              ),
            );
          }),
        ),
      ),
    );
  }

  int _selectedIndex(List<NavigationItem> items) {
    final routeName = ModalRoute.of(context)?.settings.name;
    if (routeName != null) {
      for (var index = 0; index < items.length; index++) {
        if (items[index].routeName == routeName) return index;
      }

      final targetRoute = switch (routeName) {
        AppRoutes.listingForm => AppRoutes.myListings,
        AppRoutes.visitDetail => AppRoutes.ownerVisits,
        AppRoutes.preferences || AppRoutes.notifications => AppRoutes.profile,
        _ => null,
      };
      if (targetRoute != null) {
        final index = items.indexWhere((item) => item.routeName == targetRoute);
        if (index >= 0) return index;
      }
    }

    return _currentIndex.clamp(0, items.length - 1).toInt();
  }

  // ============================================
  // CONSTRUIRE UN ÉLÉMENT DE NAVIGATION
  // ============================================
  Widget _buildNavItem({
    required NavigationItem item,
    required bool isSelected,
    String? avatarUrl,
    required VoidCallback onTap,
  }) {
    final usesBrandAccent = item.selectedColor == AppColors.accentPressed;
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Semantics(
        label: item.label,
        selected: isSelected,
        button: true,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                // ============================================
                // CAPSULE DE SÉLECTION
                // ============================================
                AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOut,
                  width: isSelected ? 48 : 42,
                  height: 36,
                  padding: const EdgeInsets.all(5),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? AppColors.accentSoft
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(15),
                    border: isSelected
                        ? Border.all(
                            color: AppColors.accent.withValues(alpha: .24),
                          )
                        : null,
                  ),
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 200),
                    transitionBuilder: (child, animation) {
                      return ScaleTransition(scale: animation, child: child);
                    },
                    // ============================================
                    // AVATAR OU ICÔNE
                    // ============================================
                    child:
                        item.isProfile &&
                            avatarUrl != null &&
                            avatarUrl.isNotEmpty
                        ? _buildProfileAvatar(
                            avatarUrl: avatarUrl,
                            isSelected: isSelected,
                            selectedColor: item.selectedColor,
                          )
                        : Icon(
                            isSelected ? item.selectedIcon : item.icon,
                            key: ValueKey<bool>(isSelected),
                            size: isSelected ? 24 : 22,
                            color: isSelected
                                ? item.selectedColor
                                : usesBrandAccent
                                ? AppColors.accentPressed.withValues(alpha: .7)
                                : AppColors.textSecondary,
                          ),
                  ),
                ),

                // ============================================
                // BADGE
                // ============================================
                if (item.badgeCount != null && item.badgeCount! > 0)
                  Positioned(
                    right: -6,
                    top: -6,
                    child: TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0.8, end: 1.0),
                      duration: const Duration(milliseconds: 300),
                      curve: Curves.elasticOut,
                      builder: (context, scale, child) {
                        return Transform.scale(scale: scale, child: child);
                      },
                      child: Container(
                        padding: const EdgeInsets.all(3),
                        decoration: BoxDecoration(
                          color: AppColors.error,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 1.5),
                        ),
                        constraints: const BoxConstraints(
                          minWidth: 16,
                          minHeight: 16,
                        ),
                        child: Text(
                          item.badgeCount! > 99 ? '99+' : '${item.badgeCount}',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 8,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 3),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: Text(
                item.label,
                maxLines: 1,
                softWrap: false,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 11,
                  height: 1.1,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                  color: isSelected ? AppColors.black : AppColors.textSecondary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ============================================
  // AVATAR DE PROFIL DANS LA NAVIGATION
  // ============================================
  Widget _buildProfileAvatar({
    required String avatarUrl,
    required bool isSelected,
    required Color selectedColor,
  }) {
    return Container(
      key: ValueKey<String>(avatarUrl),
      width: 24,
      height: 24,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: isSelected ? selectedColor : Colors.transparent,
          width: 2,
        ),
      ),
      child: ClipOval(
        child: Image.network(
          avatarUrl,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) {
            return Icon(
              isSelected ? Icons.person : Icons.person_outline,
              size: 22,
              color: isSelected ? selectedColor : AppColors.textSecondary,
            );
          },
          loadingBuilder: (context, child, loadingProgress) {
            if (loadingProgress == null) return child;
            return const Center(
              child: SizedBox(
                width: 12,
                height: 12,
                child: CircularProgressIndicator(
                  strokeWidth: 1.5,
                  color: AppColors.primary,
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  // ============================================
  // RÉCUPÉRER LE RÔLE ACTUEL
  // ============================================
  UserRole _getCurrentRole(AuthProvider authProvider) {
    if (!authProvider.isAuthenticated) {
      return UserRole.guest;
    }
    final userRoles = authProvider.user?.roles ?? [];
    if (widget.roleItems.containsKey(UserRole.owner) &&
        userRoles.contains('owner')) {
      return UserRole.owner;
    }
    return UserRole.fromList(userRoles);
  }
}

// ============================================
// CLASSE NAVIGATION ITEM
// ============================================
class NavigationItem {
  final String label;
  final IconData icon;
  final IconData selectedIcon;
  final Color selectedColor;
  final Color unselectedColor;
  final int? badgeCount;
  final VoidCallback? onTap;
  final bool isProfile;
  final String? routeName;

  const NavigationItem({
    required this.label,
    required this.icon,
    required this.selectedIcon,
    this.selectedColor = AppColors.primary,
    this.unselectedColor = const Color(0xFF68756F),
    this.badgeCount,
    this.onTap,
    this.isProfile = false,
    this.routeName,
  });
}

// ============================================
// ITEMS PRÉDÉFINIS POUR CHAQUE RÔLE
// ============================================
class RoleNavigationItems {
  /// Items pour le client
  static List<NavigationItem> get clientItems => [
    const NavigationItem(
      label: 'Accueil',
      icon: Icons.home_outlined,
      selectedIcon: Icons.home,
      selectedColor: AppColors.accentPressed,
      unselectedColor: AppColors.textSecondary,
    ),
    const NavigationItem(
      label: 'Explorer',
      icon: Icons.grid_view_outlined,
      selectedIcon: Icons.grid_view,
      selectedColor: AppColors.accentPressed,
      unselectedColor: AppColors.textSecondary,
    ),
    const NavigationItem(
      label: 'Favoris',
      icon: Icons.favorite_outline,
      selectedIcon: Icons.favorite,
      selectedColor: AppColors.accentPressed,
      unselectedColor: AppColors.textSecondary,
    ),
    const NavigationItem(
      label: 'Panier',
      icon: Icons.shopping_bag_outlined,
      selectedIcon: Icons.shopping_bag,
      selectedColor: AppColors.accentPressed,
      unselectedColor: AppColors.textSecondary,
    ),
    const NavigationItem(
      label: 'Profil',
      icon: Icons.person_outline,
      selectedIcon: Icons.person,
      selectedColor: AppColors.accentPressed,
      unselectedColor: AppColors.textSecondary,
      isProfile: true,
    ),
  ];

  /// Items adaptés à la recherche immobilière du locataire.
  static List<NavigationItem> get tenantItems => [
    const NavigationItem(
      label: 'Accueil',
      icon: Icons.home_outlined,
      selectedIcon: Icons.home,
      selectedColor: AppColors.accentPressed,
      unselectedColor: AppColors.textSecondary,
      routeName: AppRoutes.home,
    ),
    const NavigationItem(
      label: 'Explorer',
      icon: Icons.search_outlined,
      selectedIcon: Icons.search,
      selectedColor: AppColors.accentPressed,
      unselectedColor: AppColors.textSecondary,
      routeName: AppRoutes.explore,
    ),
    const NavigationItem(
      label: 'Favoris',
      icon: Icons.favorite_outline,
      selectedIcon: Icons.favorite,
      selectedColor: AppColors.accentPressed,
      unselectedColor: AppColors.textSecondary,
      routeName: AppRoutes.listingFavorites,
    ),
    const NavigationItem(
      label: 'Visites',
      icon: Icons.event_note_outlined,
      selectedIcon: Icons.event_available,
      selectedColor: AppColors.accentPressed,
      unselectedColor: AppColors.textSecondary,
      routeName: AppRoutes.visits,
    ),
    const NavigationItem(
      label: 'Profil',
      icon: Icons.person_outline,
      selectedIcon: Icons.person,
      selectedColor: AppColors.accentPressed,
      unselectedColor: AppColors.textSecondary,
      isProfile: true,
      routeName: AppRoutes.profile,
    ),
  ];

  /// Items pour le vendeur
  static List<NavigationItem> get sellerItems => [
    const NavigationItem(
      label: 'Dashboard',
      icon: Icons.dashboard_outlined,
      selectedIcon: Icons.dashboard,
      selectedColor: AppColors.warning,
      unselectedColor: Color(0xFF68756F),
    ),
    const NavigationItem(
      label: 'Produits',
      icon: Icons.inventory_2_outlined,
      selectedIcon: Icons.inventory_2,
      selectedColor: AppColors.warning,
      unselectedColor: Color(0xFF68756F),
    ),
    const NavigationItem(
      label: 'Commandes',
      icon: Icons.receipt_long_outlined,
      selectedIcon: Icons.receipt_long,
      selectedColor: AppColors.warning,
      unselectedColor: Color(0xFF68756F),
    ),
    const NavigationItem(
      label: 'Stats',
      icon: Icons.bar_chart_outlined,
      selectedIcon: Icons.bar_chart,
      selectedColor: AppColors.warning,
      unselectedColor: Color(0xFF68756F),
    ),
    const NavigationItem(
      label: 'Profil',
      icon: Icons.person_outline,
      selectedIcon: Icons.person,
      selectedColor: AppColors.warning,
      unselectedColor: Color(0xFF68756F),
      isProfile: true,
    ),
  ];

  /// Items dédiés à la gestion immobilière du propriétaire.
  static List<NavigationItem> get ownerItems => [
    const NavigationItem(
      label: 'Accueil',
      icon: Icons.dashboard_outlined,
      selectedIcon: Icons.dashboard,
      selectedColor: AppColors.accentPressed,
      unselectedColor: AppColors.textSecondary,
      routeName: AppRoutes.ownerDashboard,
    ),
    const NavigationItem(
      label: 'Annonces',
      icon: Icons.home_work_outlined,
      selectedIcon: Icons.home_work,
      selectedColor: AppColors.accentPressed,
      unselectedColor: AppColors.textSecondary,
      routeName: AppRoutes.myListings,
    ),
    const NavigationItem(
      label: 'Visites',
      icon: Icons.event_note_outlined,
      selectedIcon: Icons.event_available,
      selectedColor: AppColors.accentPressed,
      unselectedColor: AppColors.textSecondary,
      routeName: AppRoutes.ownerVisits,
    ),
    const NavigationItem(
      label: 'Avis',
      icon: Icons.star_outline,
      selectedIcon: Icons.star,
      selectedColor: AppColors.accentPressed,
      unselectedColor: AppColors.textSecondary,
      routeName: AppRoutes.ownerReviews,
    ),
    const NavigationItem(
      label: 'Profil',
      icon: Icons.person_outline,
      selectedIcon: Icons.person,
      selectedColor: AppColors.accentPressed,
      unselectedColor: AppColors.textSecondary,
      routeName: AppRoutes.profile,
    ),
  ];

  /// Items pour l'admin
  static List<NavigationItem> get adminItems => [
    const NavigationItem(
      label: 'Dashboard',
      icon: Icons.dashboard_outlined,
      selectedIcon: Icons.dashboard,
      selectedColor: AppColors.primaryDark,
      unselectedColor: Color(0xFF68756F),
    ),
    const NavigationItem(
      label: 'Produits',
      icon: Icons.inventory_2_outlined,
      selectedIcon: Icons.inventory_2,
      selectedColor: AppColors.primaryDark,
      unselectedColor: Color(0xFF68756F),
    ),
    const NavigationItem(
      label: 'Commandes',
      icon: Icons.receipt_long_outlined,
      selectedIcon: Icons.receipt_long,
      selectedColor: AppColors.primaryDark,
      unselectedColor: Color(0xFF68756F),
    ),
    const NavigationItem(
      label: 'Utilisateurs',
      icon: Icons.people_outline,
      selectedIcon: Icons.people,
      selectedColor: AppColors.primaryDark,
      unselectedColor: Color(0xFF68756F),
    ),
    const NavigationItem(
      label: 'Paramètres',
      icon: Icons.settings_outlined,
      selectedIcon: Icons.settings,
      selectedColor: AppColors.primaryDark,
      unselectedColor: Color(0xFF68756F),
    ),
  ];

  /// Items pour l'invité
  static List<NavigationItem> get guestItems => [
    const NavigationItem(
      label: 'Accueil',
      icon: Icons.home_outlined,
      selectedIcon: Icons.home,
      selectedColor: AppColors.accentPressed,
      unselectedColor: AppColors.textSecondary,
      routeName: AppRoutes.home,
    ),
    const NavigationItem(
      label: 'Explorer',
      icon: Icons.grid_view_outlined,
      selectedIcon: Icons.grid_view,
      selectedColor: AppColors.accentPressed,
      unselectedColor: AppColors.textSecondary,
      routeName: AppRoutes.explore,
    ),
    const NavigationItem(
      label: 'Favoris',
      icon: Icons.favorite_outline,
      selectedIcon: Icons.favorite,
      selectedColor: AppColors.accentPressed,
      unselectedColor: AppColors.textSecondary,
      routeName: AppRoutes.listingFavorites,
    ),
    const NavigationItem(
      label: 'Connexion',
      icon: Icons.person_outline,
      selectedIcon: Icons.person,
      selectedColor: AppColors.accentPressed,
      unselectedColor: AppColors.textSecondary,
      routeName: AppRoutes.login,
    ),
  ];

  /// Récupérer les items selon le rôle
  static List<NavigationItem> getItemsForRole(UserRole role) {
    switch (role) {
      case UserRole.admin:
      case UserRole.adminStaff:
        return adminItems;
      case UserRole.seller:
        return sellerItems;
      case UserRole.owner:
        return ownerItems;
      case UserRole.tenant:
        return tenantItems;
      case UserRole.deliveryDriver:
        return const [
          NavigationItem(
            icon: Icons.delivery_dining_outlined,
            selectedIcon: Icons.delivery_dining,
            label: 'Colis',
          ),
        ];
      case UserRole.client:
        return tenantItems;
      case UserRole.guest:
        return guestItems;
    }
  }
}
