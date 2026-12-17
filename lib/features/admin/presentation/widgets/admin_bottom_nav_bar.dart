// ============================================
// WIDGET : AdminBottomNavBar
// ============================================
// Barre de navigation inférieure du backoffice admin mobile.
// Design moderne avec 5 icônes principales.
//
// Structure :
// - 5 onglets avec icônes et labels
// - Indicateur d'onglet actif
// - Badge de notification sur l'onglet Plus
// ============================================

// ============================================
// IMPORTS
// ============================================

// Flutter
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

// Core
import '../../../../core/constants/app_colors.dart';
import '../../../../routes/app_routes.dart';
import '../../../auth/presentation/providers/auth_provider.dart';

// ============================================
// MODÈLE D'ONGLET
// ============================================

/// Définition d'un onglet de la barre inférieure
class AdminNavItem {
  final String label;
  final IconData icon;
  final IconData activeIcon;
  final String route;

  const AdminNavItem({
    required this.label,
    required this.icon,
    required this.activeIcon,
    required this.route,
  });
}

// ============================================
// WIDGET PRINCIPAL
// ============================================

/// Barre de navigation inférieure mobile.
///
/// Affiche :
/// - 5 onglets principaux
/// - L'onglet actif en surbrillance
/// - Un badge sur l'onglet Plus
class AdminBottomNavBar extends StatelessWidget {
  // ============================================
  // PROPRIÉTÉS
  // ============================================

  /// Route actuellement active
  final String currentRoute;

  /// Callback quand un onglet est sélectionné
  final ValueChanged<String>? onNavigate;

  /// Nombre de notifications non lues (badge sur Plus)
  final int notificationCount;

  // ============================================
  // CONSTRUCTEUR
  // ============================================

  const AdminBottomNavBar({
    super.key,
    required this.currentRoute,
    this.onNavigate,
    this.notificationCount = 0,
  });

  // ============================================
  // ONGLETS
  // ============================================

  static final List<AdminNavItem> _navItems = [
    const AdminNavItem(
      label: 'Accueil',
      icon: Icons.dashboard_outlined,
      activeIcon: Icons.dashboard,
      route: AppRoutes.adminDashboard,
    ),
    const AdminNavItem(
      label: 'Produits',
      icon: Icons.inventory_2_outlined,
      activeIcon: Icons.inventory_2,
      route: AppRoutes.adminProducts,
    ),
    const AdminNavItem(
      label: 'Commandes',
      icon: Icons.receipt_long_outlined,
      activeIcon: Icons.receipt_long,
      route: AppRoutes.adminOrders,
    ),
    const AdminNavItem(
      label: 'Avis',
      icon: Icons.star_outline,
      activeIcon: Icons.star,
      route: AppRoutes.adminReviews,
    ),
    const AdminNavItem(
      label: 'Plus',
      icon: Icons.more_horiz,
      activeIcon: Icons.more_horiz,
      route: '', // Route vide = ouvre le Drawer
    ),
  ];

  // ============================================
  // BUILD
  // ============================================

  @override
  Widget build(BuildContext context) {
    final navItems = _visibleNavItems(context);
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(25),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 4,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Row(
        children: navItems.asMap().entries.map((entry) {
          final item = entry.value;
          return Expanded(child: _buildNavItem(context, item));
        }).toList(),
      ),
    );
  }

  List<AdminNavItem> _visibleNavItems(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    if (user == null || user.isAdmin) return _navItems;
    final permissions = {
      AppRoutes.adminProducts: 'admin.products.view',
      AppRoutes.adminOrders: 'admin.orders.view',
      AppRoutes.adminReviews: 'admin.reviews.view',
    };
    return _navItems.where((item) {
      if (item.route == AppRoutes.adminDashboard) return true;
      if (item.route.isEmpty) return true;
      final permission = permissions[item.route];
      return permission != null && user.permissions.contains(permission);
    }).toList();
  }

  // ============================================
  // ÉLÉMENT D'ONGLET
  // ============================================

  Widget _buildNavItem(BuildContext context, AdminNavItem item) {
    final isActive = item.route.isEmpty
        ? !_navItems.any(
            (navItem) =>
                navItem.route.isNotEmpty &&
                _matchesRoute(currentRoute, navItem.route),
          )
        : _matchesRoute(currentRoute, item.route);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () {
          if (item.route.isNotEmpty) {
            onNavigate?.call(item.route);
          } else {
            // Onglet "Plus" : ouvre le Drawer
            onNavigate?.call('');
          }
        },
        child: Semantics(
          button: true,
          selected: isActive,
          label: item.label,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // ============================================
              // ICÔNE AVEC BADGE POSSIBLE
              // ============================================
              Stack(
                clipBehavior: Clip.none,
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeOut,
                    width: isActive ? 48 : 40,
                    height: 34,
                    decoration: BoxDecoration(
                      color: isActive
                          ? Theme.of(context).colorScheme.primaryContainer
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Icon(
                      isActive ? item.activeIcon : item.icon,
                      size: 21,
                      color: isActive
                          ? (Theme.of(context).brightness == Brightness.dark
                              ? const Color(0xFFFFD477)
                              : const Color(0xFF79520A))
                          : Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                  // Badge notifications sur l'onglet Plus
                  if (item.route.isEmpty && notificationCount > 0)
                    Positioned(
                      top: -6,
                      right: -10,
                      child: Container(
                        padding: const EdgeInsets.all(3),
                        decoration: BoxDecoration(
                          color: AppColors.error,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: Theme.of(context).colorScheme.surface,
                            width: 2,
                          ),
                        ),
                        constraints: const BoxConstraints(
                          minWidth: 16,
                          minHeight: 16,
                        ),
                        child: Text(
                          notificationCount > 99 ? '99+' : '$notificationCount',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 9,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                ],
              ),

              const SizedBox(height: 2),

              // ============================================
              // LABEL
              // ============================================
              Text(
                item.label,
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 9,
                  fontWeight: isActive ? FontWeight.w600 : FontWeight.w400,
                  color: isActive
                      ? (Theme.of(context).brightness == Brightness.dark
                          ? const Color(0xFFFFD477)
                          : const Color(0xFF79520A))
                      : Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),

              // ============================================
              // INDICATEUR ACTIF (point)
              // ============================================
            ],
          ),
        ),
      ),
    );
  }

  bool _matchesRoute(String currentRoute, String itemRoute) =>
      currentRoute == itemRoute || currentRoute.startsWith('$itemRoute/');
}
