// ============================================
// MENU LATÉRAL (DRAWER) SELON LE RÔLE
// ============================================
// Affiche les options adaptées au rôle de l'utilisateur.
// Design moderne, cohérent avec la palette ShopPro.
// ============================================

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../routes/app_routes.dart';
import '../../../auth/domain/entities/user_role.dart';
import '../../../auth/presentation/providers/auth_provider.dart';

class RoleBasedDrawer extends StatelessWidget {
  const RoleBasedDrawer({super.key});

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    final currentRole = _getCurrentRole(authProvider);
    final user = authProvider.user;

    return Drawer(
      backgroundColor: AppTheme.surfaceOf(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.horizontal(right: Radius.circular(25)),
      ),
      child: SafeArea(
        child: Column(
          children: [
            // En-tête du drawer
            _buildDrawerHeader(context, currentRole, user),

            const SizedBox(height: 10),

            // Menu selon le rôle
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                children: _buildMenuItems(context, currentRole),
              ),
            ),

            // Pied du drawer
            _buildDrawerFooter(context, currentRole),
          ],
        ),
      ),
    );
  }

  // ============================================
  // EN-TÊTE DU DRAWER
  // ============================================
  Widget _buildDrawerHeader(BuildContext context, UserRole role, dynamic user) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
      decoration: BoxDecoration(
        color: AppTheme.surfaceOf(context),
        border: Border(bottom: BorderSide(color: AppTheme.borderOf(context))),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppTheme.accentSurfaceOf(context),
                  border: Border.all(color: AppTheme.borderOf(context)),
                ),
                clipBehavior: Clip.antiAlias,
                child: user?.avatar != null && user!.avatar!.isNotEmpty
                    ? Image.network(
                        user.avatar!,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => _buildInitials(context, user.fullName ?? '?'),
                        loadingBuilder: (context, child, progress) =>
                            progress == null ? child : _buildInitials(context, user.fullName ?? '?'),
                      )
                    : _buildInitials(context, user?.fullName ?? '?'),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'LogeFacile',
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.textPrimaryOf(context),
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      user?.fullName ?? role.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.textSecondaryOf(context),
                      ),
                    ),
                    if (user?.email != null && user.email!.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        user.email!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 10,
                          color: AppTheme.textSecondaryOf(context),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: AppTheme.accentSurfaceOf(context),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(role.icon, size: 13, color: AppTheme.textPrimaryOf(context)),
                const SizedBox(width: 6),
                Text(
                  role.label,
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textPrimaryOf(context),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ============================================
  // ITEMS DU MENU SELON LE RÔLE
  // ============================================
  List<Widget> _buildMenuItems(BuildContext context, UserRole role) {
    switch (role) {
      case UserRole.admin:
        return _buildAdminMenu(context);
      case UserRole.adminStaff:
        return _buildAdminStaffMenu(context);
      case UserRole.seller:
        return _buildSellerMenu(context);
      case UserRole.owner:
        return _buildOwnerMenu(context);
      case UserRole.tenant:
        return _buildClientMenu(
          context,
          favoritesRoute: AppRoutes.listingFavorites,
        );
      case UserRole.deliveryDriver:
        return [
          _buildSectionLabel(context, 'LIVRAISONS'),
          _buildDrawerItem(
            context: context,
            icon: Icons.delivery_dining,
            title: 'Colis affectés',
            route: AppRoutes.driverDashboard,
            color: AppColors.primary,
          ),
        ];
      case UserRole.client:
        return _buildClientMenu(
          context,
          favoritesRoute: AppRoutes.listingFavorites,
        );
      case UserRole.guest:
        return _buildGuestMenu(context);
    }
  }

  // Menu Admin
  List<Widget> _buildAdminMenu(BuildContext context) {
    return [
      _buildSectionLabel(context, 'GESTION'),
      _buildDrawerItem(
        context: context,
        icon: Icons.dashboard_outlined,
        title: 'Dashboard',
        route: AppRoutes.adminDashboard,
        color: AppColors.primaryDark,
      ),
      _buildDrawerItem(
        context: context,
        icon: Icons.inventory_2_outlined,
        title: 'Produits',
        route: AppRoutes.adminProducts,
        color: AppColors.primaryDark,
      ),
      _buildDrawerItem(
        context: context,
        icon: Icons.receipt_long_outlined,
        title: 'Commandes',
        route: AppRoutes.adminOrders,
        color: AppColors.primaryDark,
        badge: '12',
      ),
      _buildDrawerItem(
        context: context,
        icon: Icons.people_outline,
        title: 'Utilisateurs',
        route: AppRoutes.adminUsers,
        color: AppColors.primaryDark,
      ),
      _buildDrawerItem(
        context: context,
        icon: Icons.storefront_outlined,
        title: 'Marques',
        route: AppRoutes.adminBrands,
        color: AppColors.primaryDark,
      ),
      _buildDrawerItem(
        context: context,
        icon: Icons.category_outlined,
        title: 'Catégories',
        route: AppRoutes.adminCategories,
        color: AppColors.primaryDark,
      ),
      _buildDrawerItem(
        context: context,
        icon: Icons.local_offer_outlined,
        title: 'Promotions',
        route: AppRoutes.adminPromotions,
        color: AppColors.primaryDark,
      ),

      _buildSectionLabel(context, 'SYSTÈME'),
      _buildDrawerItem(
        context: context,
        icon: Icons.star_outline,
        title: 'Avis clients',
        route: AppRoutes.adminReviews,
        color: AppColors.warning,
      ),
      _buildDrawerItem(
        context: context,
        icon: Icons.image_outlined,
        title: 'Bannières',
        route: AppRoutes.adminBanners,
        color: AppColors.info,
      ),
      _buildDrawerItem(
        context: context,
        icon: Icons.settings_outlined,
        title: 'Paramètres',
        route: AppRoutes.adminSettings,
        color: AppTheme.textSecondaryOf(context),
      ),
      if (context.watch<AuthProvider>().isDeliveryDriver)
        _buildDrawerItem(
          context: context,
          icon: Icons.delivery_dining,
          title: 'Espace livreur',
          route: AppRoutes.driverDashboard,
          color: AppColors.primary,
        ),
    ];
  }

  List<Widget> _buildAdminStaffMenu(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    final permissions = user?.permissions ?? const <String>[];
    return [
      _buildSectionLabel(context, 'GESTION AUTORISÉE'),
      if (permissions.contains('admin.sellers.view'))
        _buildDrawerItem(
          context: context,
          icon: Icons.store_mall_directory_outlined,
          title: 'Vendeurs et boutiques',
          route: AppRoutes.adminSellers,
          color: AppColors.primary,
        ),
      if (permissions.contains('admin.kyc.view'))
        _buildDrawerItem(
          context: context,
          icon: Icons.verified_user_outlined,
          title: 'Vérifications KYC',
          route: AppRoutes.adminKyc,
          color: AppColors.primary,
        ),
      if (permissions.contains('admin.users.view'))
        _buildDrawerItem(
          context: context,
          icon: Icons.people_outline,
          title: 'Utilisateurs',
          route: AppRoutes.adminUsers,
          color: AppColors.primary,
        ),
    ];
  }

  // Menu Vendeur
  List<Widget> _buildSellerMenu(BuildContext context) {
    return [
      _buildSectionLabel(context, 'MA BOUTIQUE'),
      _buildDrawerItem(
        context: context,
        icon: Icons.dashboard_outlined,
        title: 'Dashboard',
        route: AppRoutes.sellerDashboard,
        color: AppColors.warning,
      ),
      _buildDrawerItem(
        context: context,
        icon: Icons.inventory_2_outlined,
        title: 'Mes Produits',
        route: AppRoutes.sellerProducts,
        color: AppColors.warning,
      ),
      _buildDrawerItem(
        context: context,
        icon: Icons.receipt_long_outlined,
        title: 'Commandes',
        route: AppRoutes.sellerOrders,
        color: AppColors.warning,
        badge: '5',
      ),
      if (context.watch<AuthProvider>().isDeliveryDriver)
        _buildDrawerItem(
          context: context,
          icon: Icons.delivery_dining,
          title: 'Mes livraisons',
          route: AppRoutes.driverDashboard,
          color: AppColors.primary,
        ),

      _buildSectionLabel(context, 'ANALYSE'),
      _buildDrawerItem(
        context: context,
        icon: Icons.bar_chart_outlined,
        title: 'Statistiques',
        route: AppRoutes.sellerStats,
        color: AppColors.warning,
      ),
    ];
  }

  List<Widget> _buildOwnerMenu(BuildContext context) {
    return [
      _buildSectionLabel(context, 'GESTION IMMOBILIÈRE'),
      _buildDrawerItem(
        context: context,
        icon: Icons.dashboard_outlined,
        title: 'Tableau de bord',
        route: AppRoutes.ownerDashboard,
        color: AppColors.primary,
      ),
      _buildDrawerItem(
        context: context,
        icon: Icons.home_work_outlined,
        title: 'Mes logements',
        route: AppRoutes.myListings,
        color: AppColors.primary,
      ),
      _buildDrawerItem(
        context: context,
        icon: Icons.add_home_outlined,
        title: 'Ajouter un logement',
        route: AppRoutes.listingForm,
        color: AppColors.primary,
      ),
      _buildDrawerItem(
        context: context,
        icon: Icons.event_note_outlined,
        title: 'Visites reçues',
        route: AppRoutes.ownerVisits,
        color: AppColors.primary,
      ),
      _buildDrawerItem(
        context: context,
        icon: Icons.star_outline,
        title: 'Avis de mes logements',
        route: AppRoutes.ownerReviews,
        color: AppColors.warning,
      ),
      _buildSectionLabel(context, 'MON COMPTE'),
      _buildDrawerItem(
        context: context,
        icon: Icons.person_outline,
        title: 'Mon profil',
        route: AppRoutes.profile,
        color: AppColors.primary,
      ),
      _buildDrawerItem(
        context: context,
        icon: Icons.notifications_none,
        title: 'Notifications',
        route: AppRoutes.notifications,
        color: AppColors.info,
      ),
      _buildDrawerItem(
        context: context,
        icon: Icons.settings_outlined,
        title: 'Paramètres',
        route: AppRoutes.preferences,
        color: AppTheme.textSecondaryOf(context),
      ),
      _buildSectionLabel(context, 'ASSISTANCE'),
      _buildDrawerItem(
        context: context,
        icon: Icons.help_outline,
        title: 'Aide & support',
        route: AppRoutes.support,
        color: AppTheme.textSecondaryOf(context),
      ),
      _buildDrawerItem(
        context: context,
        icon: Icons.description_outlined,
        title: 'Conditions d’utilisation',
        route: AppRoutes.termsConditions,
        color: AppTheme.textSecondaryOf(context),
      ),
    ];
  }

  // Menu Client
  List<Widget> _buildClientMenu(
    BuildContext context, {
    String favoritesRoute = AppRoutes.favorites,
  }) {
    return [
      _buildSectionLabel(context, 'MES ACTIVITÉS'),
      _buildDrawerItem(
        context: context,
        icon: Icons.event_note_outlined,
        title: 'Mes visites',
        route: AppRoutes.visits,
        color: AppColors.primary,
      ),
      _buildDrawerItem(
        context: context,
        icon: Icons.favorite_outline,
        title: 'Mes favoris',
        route: favoritesRoute,
        color: AppColors.error,
      ),
      _buildDrawerItem(
        context: context,
        icon: Icons.star_outline,
        title: 'Mes avis',
        route: AppRoutes.home,
        color: AppColors.warning,
      ),
      _buildDrawerItem(
        context: context,
        icon: Icons.location_on_outlined,
        title: 'Mes adresses',
        route: AppRoutes.addresses,
        color: AppColors.info,
      ),

      _buildSectionLabel(context, 'PARAMÈTRES'),
      _buildDrawerItem(
        context: context,
        icon: Icons.person_outline,
        title: 'Mon profil',
        route: AppRoutes.profile,
        color: AppColors.primary,
      ),
      _buildDrawerItem(
        context: context,
        icon: Icons.notifications_none,
        title: 'Notifications',
        route: AppRoutes.notifications,
        color: AppColors.info,
      ),
      _buildDrawerItem(
        context: context,
        icon: Icons.help_outline,
        title: 'Aide & Support',
        route: AppRoutes.home,
        color: AppTheme.textSecondaryOf(context),
      ),
    ];
  }

  // Menu Invité
  List<Widget> _buildGuestMenu(BuildContext context) {
    return [
      _buildDrawerItem(
        context: context,
        icon: Icons.login,
        title: 'Se connecter',
        route: AppRoutes.login,
        color: AppColors.primary,
      ),
      _buildDrawerItem(
        context: context,
        icon: Icons.person_add_alt,
        title: 'S\'inscrire',
        route: AppRoutes.register,
        color: AppColors.success,
      ),
      _buildDrawerItem(
        context: context,
        icon: Icons.home_outlined,
        title: 'Accueil',
        route: AppRoutes.home,
        color: AppTheme.textSecondaryOf(context),
      ),
      _buildDrawerItem(
        context: context,
        icon: Icons.help_outline,
        title: 'Aide & Support',
        route: AppRoutes.home,
        color: AppTheme.textSecondaryOf(context),
      ),
    ];
  }

  // ============================================
  // PIED DU DRAWER
  // ============================================
  Widget _buildDrawerFooter(BuildContext context, UserRole role) {
    if (role == UserRole.guest) {
      return const SizedBox.shrink();
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 12),
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(color: AppTheme.borderOf(context).withValues(alpha: 0.5)),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: TextButton.icon(
              onPressed: () {
                _showLogoutDialog(context);
              },
              icon: const Icon(Icons.logout, size: 18, color: AppColors.error),
              label: Text(
                'Se déconnecter',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: AppColors.error,
                ),
              ),
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 12),
                backgroundColor: AppColors.error.withValues(alpha: 0.05),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ============================================
  // ITEM DE MENU
  // ============================================
  Widget _buildDrawerItem({
    required BuildContext context,
    required IconData icon,
    required String title,
    required String route,
    required Color color,
    String? badge,
  }) {
    return ListTile(
      leading: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: AppTheme.mutedSurfaceOf(context),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, size: 18, color: AppTheme.textSecondaryOf(context)),
      ),
      title: Text(
        title,
        style: TextStyle(
          fontFamily: 'Poppins',
          fontSize: 13,
          fontWeight: FontWeight.w500,
          color: AppTheme.textPrimaryOf(context),
        ),
      ),
      trailing: badge != null
          ? Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: AppTheme.accentSurfaceOf(context),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                badge,
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textPrimaryOf(context),
                ),
              ),
            )
          : const Icon(
              Icons.chevron_right,
              size: 18,
              color: AppColors.textLight,
            ),
      onTap: () {
        Navigator.of(context).pop();
        Navigator.of(context).pushNamed(route);
      },
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      hoverColor: color == AppColors.primary || color == AppColors.warning
          ? AppTheme.accentSurfaceOf(context)
          : AppTheme.mutedSurfaceOf(context),
    );
  }

  // ============================================
  // LABEL DE SECTION
  // ============================================
  Widget _buildSectionLabel(BuildContext context, String label) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      child: Text(
        label,
        style: TextStyle(
          fontFamily: 'Poppins',
          fontSize: 10,
          fontWeight: FontWeight.bold,
          color: AppColors.textTertiary,
          letterSpacing: 1.8,
        ),
      ),
    );
  }

  // ============================================
  // INITIALES
  // ============================================
  Widget _buildInitials(BuildContext context, String name) {
    final initials = _getInitials(name);
    return Container(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: AppTheme.accentSurfaceOf(context),
      ),
      child: Center(
        child: Text(
          initials,
          style: TextStyle(
            fontFamily: 'Poppins',
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: AppTheme.textPrimaryOf(context),
          ),
        ),
      ),
    );
  }

  String _getInitials(String fullName) {
    final parts = fullName.trim().split(' ');
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    if (parts.isNotEmpty && parts[0].isNotEmpty) {
      return parts[0][0].toUpperCase();
    }
    return '?';
  }

  // ============================================
  // DIALOG DÉCONNEXION
  // ============================================
  void _showLogoutDialog(BuildContext context) {
    final authProvider = context.read<AuthProvider>();

    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: AppTheme.surfaceOf(context),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: Text(
            'Se déconnecter ?',
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: AppTheme.textPrimaryOf(context),
            ),
          ),
          content: Text(
            'Vous devrez vous reconnecter pour accéder à votre compte.',
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 14,
              color: AppTheme.textSecondaryOf(context),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(
                'Annuler',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  color: AppTheme.textSecondaryOf(context),
                ),
              ),
            ),
            ElevatedButton(
              onPressed: () async {
                Navigator.of(dialogContext).pop();
                Navigator.of(context).pop();
                await authProvider.logout();
                if (context.mounted) {
                  Navigator.of(context).pushReplacementNamed(AppRoutes.login);
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.error,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Text(
                'Déconnexion',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        );
      },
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
    if (userRoles.contains('owner')) {
      return UserRole.owner;
    }
    return UserRole.fromList(userRoles);
  }

}
