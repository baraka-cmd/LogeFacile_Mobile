// ============================================
// MENU LATÉRAL (DRAWER) SELON LE RÔLE
// ============================================
// Affiche les options adaptées au rôle de l'utilisateur.
// Design moderne, cohérent avec l'identité LogeFacile.
// ============================================

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../core/constants/app_colors.dart';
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
      backgroundColor: Theme.of(context).colorScheme.surface,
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
    if (role == UserRole.owner) {
      return _buildOwnerDrawerHeader(context, user);
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 25),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF292929), Color(0xFF121212)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Avatar
          Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: Theme.of(context).colorScheme.surface, width: 2),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.15),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: user?.avatar != null && user!.avatar!.isNotEmpty
                ? ClipOval(
                    child: Image.network(
                      user.avatar!,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) {
                        return _buildInitials(user.fullName ?? '?');
                      },
                      loadingBuilder: (context, child, loadingProgress) {
                        if (loadingProgress == null) return child;
                        return _buildInitials(user.fullName ?? '?');
                      },
                    ),
                  )
                : _buildInitials(user?.fullName ?? '?'),
          ),

          const SizedBox(height: 12),

          // Nom
          Text(
            user?.fullName ?? 'Utilisateur',
            style: const TextStyle(
              fontFamily: 'Poppins',
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),

          const SizedBox(height: 3),

          // Email
          Text(
            user?.email ?? 'email@example.com',
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 12,
              fontWeight: FontWeight.w400,
              color: Colors.white.withValues(alpha: 0.8),
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),

          const SizedBox(height: 10),

          // Badge rôle
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(15),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.3),
                width: 1,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(role.icon, size: 12, color: Colors.white),
                const SizedBox(width: 4),
                Text(
                  role.label,
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOwnerDrawerHeader(BuildContext context, dynamic user) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 28, 20, 24),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF292929), Color(0xFF121212)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              borderRadius: BorderRadius.circular(18),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.14),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: user?.avatar != null && user!.avatar!.isNotEmpty
                ? ClipRRect(
                    borderRadius: BorderRadius.circular(18),
                    child: Image.network(
                      user.avatar!,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => Icon(
                        Icons.home_work_outlined,
                        color: Theme.of(context).colorScheme.onPrimaryContainer,
                        size: 30,
                      ),
                    ),
                  )
                 : Icon(
                    Icons.home_work_outlined,
                    color: Theme.of(context).colorScheme.onPrimaryContainer,
                    size: 30,
                  ),
          ),
          const SizedBox(height: 16),
          const Text(
            'LogeFacile',
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 21,
              fontWeight: FontWeight.w800,
              color: Colors.white,
              letterSpacing: 0.2,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            user?.fullName ?? 'Propriétaire',
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: Colors.white.withValues(alpha: 0.86),
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          if (user?.email != null && user.email!.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(
              user.email!,
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 11,
                color: Colors.white.withValues(alpha: 0.78),
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.white.withValues(alpha: 0.3)),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.home_work_outlined, size: 14, color: Colors.white),
                SizedBox(width: 6),
                Text(
                  'Espace propriétaire',
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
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
        return _buildGuestMenu(context);
      case UserRole.owner:
        return _buildOwnerMenu(context);
      case UserRole.tenant:
        return _buildClientMenu(
          context,
          favoritesRoute: AppRoutes.listingFavorites,
        );
      case UserRole.deliveryDriver:
        return _buildGuestMenu(context);
      case UserRole.client:
        return _buildClientMenu(
          context,
          favoritesRoute: AppRoutes.listingFavorites,
        );
      case UserRole.guest:
        return _buildGuestMenu(context);
    }
  }

  // Menu administrateur LogeFacile.
  List<Widget> _buildAdminMenu(BuildContext context) {
    return [
      _buildSectionLabel('PILOTAGE'),
      _buildDrawerItem(context: context, icon: Icons.dashboard_outlined, title: 'Tableau de bord', route: AppRoutes.adminDashboard, color: AppColors.primary),
      _buildDrawerItem(context: context, icon: Icons.people_outline, title: 'Comptes et profils', route: AppRoutes.adminUsers, color: AppColors.primary),
      _buildDrawerItem(context: context, icon: Icons.home_work_outlined, title: 'Annonces', route: AppRoutes.adminListings, color: AppColors.primary),
      _buildDrawerItem(context: context, icon: Icons.verified_user_outlined, title: 'Vérification des propriétaires', route: AppRoutes.adminOwnerVerifications, color: AppColors.primary),
      _buildDrawerItem(context: context, icon: Icons.flag_outlined, title: 'Signalements d’annonces', route: AppRoutes.adminListingReports, color: AppColors.warning),
      _buildDrawerItem(context: context, icon: Icons.event_available_outlined, title: 'Visites', route: AppRoutes.adminVisits, color: AppColors.primary),
      _buildDrawerItem(context: context, icon: Icons.gavel_outlined, title: 'Contestations de visites', route: AppRoutes.adminVisitDisputes, color: AppColors.warning),
      _buildDrawerItem(context: context, icon: Icons.rate_review_outlined, title: 'Avis sur les logements', route: AppRoutes.adminListingReviews, color: AppColors.warning),
      _buildDrawerItem(context: context, icon: Icons.analytics_outlined, title: 'Analyses immobilières', route: AppRoutes.adminMarketplaceReports, color: AppColors.info),
      _buildSectionLabel('COMMUNICATION'),
      _buildDrawerItem(context: context, icon: Icons.notifications_outlined, title: 'Notifications', route: AppRoutes.adminNotifications, color: AppColors.info),
      _buildDrawerItem(context: context, icon: Icons.campaign_outlined, title: 'Campagnes', route: AppRoutes.adminNotificationCampaigns, color: AppColors.info),
      _buildDrawerItem(context: context, icon: Icons.quiz_outlined, title: 'FAQ et assistance', route: AppRoutes.adminFaq, color: AppColors.info),
      _buildDrawerItem(context: context, icon: Icons.image_outlined, title: 'Bannières', route: AppRoutes.adminBanners, color: AppColors.info),
      _buildDrawerItem(context: context, icon: Icons.description_outlined, title: 'Documents légaux', route: AppRoutes.adminLegal, color: AppColors.info),
      _buildDrawerItem(context: context, icon: Icons.support_agent_outlined, title: 'Centre de support', route: AppRoutes.adminSupportInbox, color: AppColors.info),
      _buildSectionLabel('GOUVERNANCE'),
      _buildDrawerItem(context: context, icon: Icons.admin_panel_settings_outlined, title: 'Droits du personnel', route: AppRoutes.adminAccess, color: AppColors.primary),
      _buildDrawerItem(context: context, icon: Icons.history_outlined, title: 'Journal d’audit', route: AppRoutes.adminAudit, color: AppColors.primary),
      _buildDrawerItem(context: context, icon: Icons.settings_outlined, title: 'Paramètres', route: AppRoutes.adminSettings, color: AppColors.primary),
    ];
  }

  List<Widget> _buildAdminStaffMenu(BuildContext context) {
    final permissions = context.watch<AuthProvider>().user?.permissions ?? const <String>[];
    final items = <Widget>[_buildSectionLabel('GESTION AUTORISÉE')];

    if (permissions.contains('admin.dashboard.view')) {
      items.add(_buildDrawerItem(context: context, icon: Icons.dashboard_outlined, title: 'Tableau de bord', route: AppRoutes.adminDashboard, color: AppColors.primary));
    }
    if (permissions.contains('admin.users.view')) {
      items.add(_buildDrawerItem(context: context, icon: Icons.people_outline, title: 'Comptes et profils', route: AppRoutes.adminUsers, color: AppColors.primary));
    }
    if (permissions.contains('admin.listings.view')) {
      items.add(_buildDrawerItem(context: context, icon: Icons.home_work_outlined, title: 'Annonces', route: AppRoutes.adminListings, color: AppColors.primary));
    }
    if (permissions.contains('admin.owners.verification.view')) {
      items.add(_buildDrawerItem(context: context, icon: Icons.verified_user_outlined, title: 'Vérification des propriétaires', route: AppRoutes.adminOwnerVerifications, color: AppColors.primary));
    }
    if (permissions.contains('admin.listings.reports.view') || permissions.contains('admin.listings.manage')) {
      items.add(_buildDrawerItem(context: context, icon: Icons.flag_outlined, title: 'Signalements d’annonces', route: AppRoutes.adminListingReports, color: AppColors.warning));
    }
    if (permissions.contains('admin.visit_disputes.view')) {
      items.add(_buildDrawerItem(context: context, icon: Icons.gavel_outlined, title: 'Contestations de visites', route: AppRoutes.adminVisitDisputes, color: AppColors.warning));
    }
    if (permissions.contains('admin.visits.view')) {
      items.add(_buildDrawerItem(context: context, icon: Icons.event_available_outlined, title: 'Visites', route: AppRoutes.adminVisits, color: AppColors.primary));
    }
    if (permissions.contains('admin.listing_reviews.view')) {
      items.add(_buildDrawerItem(context: context, icon: Icons.rate_review_outlined, title: 'Avis sur les logements', route: AppRoutes.adminListingReviews, color: AppColors.warning));
    }
    if (permissions.contains('admin.reports.view')) {
      items.add(_buildDrawerItem(context: context, icon: Icons.analytics_outlined, title: 'Analyses immobilières', route: AppRoutes.adminMarketplaceReports, color: AppColors.info));
    }
    if (permissions.contains('admin.support.view')) {
      items.add(_buildDrawerItem(context: context, icon: Icons.support_agent_outlined, title: 'Centre de support', route: AppRoutes.adminSupportInbox, color: AppColors.info));
    }
    if (permissions.contains('admin.notifications.view') || permissions.contains('admin.notifications.manage')) {
      items.add(_buildDrawerItem(context: context, icon: Icons.notifications_outlined, title: 'Notifications', route: AppRoutes.adminNotifications, color: AppColors.info));
    }
    if (permissions.contains('admin.notifications.campaigns.view') ||
        permissions.contains('admin.notifications.campaigns.manage') ||
        permissions.contains('admin.notifications.manage')) {
      items.add(_buildDrawerItem(context: context, icon: Icons.campaign_outlined, title: 'Campagnes', route: AppRoutes.adminNotificationCampaigns, color: AppColors.info));
    }
    if (permissions.contains('admin.content.view') || permissions.contains('admin.faq.manage')) {
      items.add(_buildDrawerItem(context: context, icon: Icons.quiz_outlined, title: 'FAQ', route: AppRoutes.adminFaq, color: AppColors.info));
    }
    if (permissions.contains('admin.content.view') || permissions.contains('admin.banners.view') || permissions.contains('admin.banners.manage')) {
      items.add(_buildDrawerItem(context: context, icon: Icons.image_outlined, title: 'Bannières', route: AppRoutes.adminBanners, color: AppColors.info));
    }
    if (permissions.contains('admin.content.view') || permissions.contains('admin.legal.manage') || permissions.contains('admin.legal.approve') || permissions.contains('admin.legal.publish')) {
      items.add(_buildDrawerItem(context: context, icon: Icons.description_outlined, title: 'Documents légaux', route: AppRoutes.adminLegal, color: AppColors.info));
    }
    if (permissions.contains('admin.audit.view')) {
      items.add(_buildDrawerItem(context: context, icon: Icons.history_outlined, title: 'Journal d’audit', route: AppRoutes.adminAudit, color: AppColors.primary));
    }
    if (permissions.contains('admin.settings.view')) {
      items.add(_buildDrawerItem(context: context, icon: Icons.settings_outlined, title: 'Paramètres', route: AppRoutes.adminSettings, color: AppColors.primary));
    }
    return items;
  }

  // Compatibilité temporaire : vendeur historique = propriétaire.
  List<Widget> _buildSellerMenu(BuildContext context) => _buildOwnerMenu(context);

  List<Widget> _buildOwnerMenu(BuildContext context) {
    return [
      _buildSectionLabel('GESTION IMMOBILIÈRE'),
      _buildDrawerItem(context: context, icon: Icons.dashboard_outlined, title: 'Tableau de bord', route: AppRoutes.ownerDashboard, color: AppColors.primary),
      _buildDrawerItem(context: context, icon: Icons.verified_user_outlined, title: 'Vérification du compte', route: AppRoutes.ownerVerification, color: AppColors.primary),
      _buildDrawerItem(context: context, icon: Icons.home_work_outlined, title: 'Mes logements', route: AppRoutes.myListings, color: AppColors.primary),
      _buildDrawerItem(context: context, icon: Icons.add_home_outlined, title: 'Ajouter un logement', route: AppRoutes.listingForm, color: AppColors.primary),
      _buildDrawerItem(context: context, icon: Icons.event_note_outlined, title: 'Visites reçues', route: AppRoutes.ownerVisits, color: AppColors.primary),
      _buildDrawerItem(context: context, icon: Icons.star_outline, title: 'Avis de mes logements', route: AppRoutes.ownerReviews, color: AppColors.warning),
      _buildSectionLabel('MON COMPTE'),
      _buildDrawerItem(context: context, icon: Icons.person_outline, title: 'Mon profil', route: AppRoutes.profile, color: AppColors.primary),
      _buildDrawerItem(context: context, icon: Icons.notifications_none, title: 'Notifications', route: AppRoutes.notifications, color: AppColors.info),
      _buildDrawerItem(context: context, icon: Icons.settings_outlined, title: 'Paramètres', route: AppRoutes.preferences, color: AppColors.textSecondary),
      _buildSectionLabel('ASSISTANCE'),
      _buildDrawerItem(context: context, icon: Icons.help_outline, title: 'Aide et support', route: AppRoutes.support, color: AppColors.textSecondary),
      _buildDrawerItem(context: context, icon: Icons.description_outlined, title: 'Conditions d’utilisation', route: AppRoutes.termsConditions, color: AppColors.textSecondary),
    ];
  }

  // Menu Locataire (ancien rôle client conservé en compatibilité).
  List<Widget> _buildClientMenu(
    BuildContext context, {
    String favoritesRoute = AppRoutes.listingFavorites,
  }) {
    return [
      _buildSectionLabel('MES ACTIVITÉS'),
      _buildDrawerItem(context: context, icon: Icons.event_note_outlined, title: 'Mes visites', route: AppRoutes.visits, color: AppColors.primary),
      _buildDrawerItem(context: context, icon: Icons.favorite_outline, title: 'Mes favoris', route: favoritesRoute, color: AppColors.error),
      _buildDrawerItem(context: context, icon: Icons.search_outlined, title: 'Explorer les logements', route: AppRoutes.listingList, color: AppColors.primary),
      _buildSectionLabel('MON COMPTE'),
      _buildDrawerItem(context: context, icon: Icons.person_outline, title: 'Mon profil', route: AppRoutes.profile, color: AppColors.primary),
      _buildDrawerItem(context: context, icon: Icons.notifications_none, title: 'Notifications', route: AppRoutes.notifications, color: AppColors.info),
      _buildDrawerItem(context: context, icon: Icons.settings_outlined, title: 'Paramètres', route: AppRoutes.preferences, color: AppColors.textSecondary),
      _buildSectionLabel('ASSISTANCE'),
      _buildDrawerItem(context: context, icon: Icons.help_outline, title: 'Aide et support', route: AppRoutes.support, color: AppColors.textSecondary),
      _buildDrawerItem(context: context, icon: Icons.description_outlined, title: 'Conditions d’utilisation', route: AppRoutes.termsConditions, color: AppColors.textSecondary),
    ];
  }

  // Menu visiteur.
  List<Widget> _buildGuestMenu(BuildContext context) {
    return [
      _buildDrawerItem(context: context, icon: Icons.home_outlined, title: 'Accueil', route: AppRoutes.home, color: AppColors.textSecondary),
      _buildDrawerItem(context: context, icon: Icons.search_outlined, title: 'Explorer les logements', route: AppRoutes.listingList, color: AppColors.primary),
      _buildDrawerItem(context: context, icon: Icons.login, title: 'Se connecter', route: AppRoutes.login, color: AppColors.primary),
      _buildDrawerItem(context: context, icon: Icons.person_add_alt, title: 'S’inscrire', route: AppRoutes.register, color: AppColors.success),
      _buildDrawerItem(context: context, icon: Icons.help_outline, title: 'Aide et support', route: AppRoutes.support, color: AppColors.textSecondary),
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
          top: BorderSide(color: AppColors.borderColor.withValues(alpha: 0.5)),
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
              label: const Text(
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
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, size: 18, color: color),
      ),
      title: Text(
        title,
        style: TextStyle(
          fontFamily: 'Poppins',
          fontSize: 13,
          fontWeight: FontWeight.w500,
          color: Theme.of(context).colorScheme.onSurface,
        ),
      ),
      trailing: badge != null
          ? Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                badge,
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  color: color,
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
      hoverColor: color.withValues(alpha: 0.05),
    );
  }

  // ============================================
  // LABEL DE SECTION
  // ============================================
  Widget _buildSectionLabel(String label) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      child: Text(
        label,
        style: const TextStyle(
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
  Widget _buildInitials(String name) {
    final initials = _getInitials(name);
    return Container(
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white,
      ),
      child: Center(
        child: Text(
          initials,
          style: const TextStyle(
            fontFamily: 'Poppins',
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: AppColors.primary,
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
          backgroundColor: Theme.of(dialogContext).colorScheme.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: const Text(
            'Se déconnecter ?',
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          content: const Text(
            'Vous devrez vous reconnecter pour accéder à votre compte.',
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 14,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text(
                'Annuler',
                style: TextStyle(
                  fontFamily: 'Poppins',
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
              child: const Text(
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
    if (userRoles.contains('tenant') || userRoles.contains('client')) {
      return UserRole.tenant;
    }
    return UserRole.fromList(userRoles);
  }

}
