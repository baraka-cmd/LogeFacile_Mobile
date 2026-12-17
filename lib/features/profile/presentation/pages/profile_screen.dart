// ============================================
// ÉCRAN DE PROFIL UTILISATEUR - VERSION PREMIUM
// ============================================
// Affiche les informations, statistiques, menu
// et déconnexion. Design ShopPro.
// ============================================

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../routes/app_routes.dart';
import '../../../auth/domain/entities/user_role.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../notifications/presentation/providers/notification_provider.dart';
import '../providers/profile_summary_provider.dart';
import '../widgets/profile_stats_card.dart';
import '../widgets/profile_header.dart';
import '../widgets/profile_menu_item.dart';
import '../../../navigation/presentation/widgets/role_based_drawer.dart';
import '../../../navigation/presentation/widgets/role_based_navigation.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final user = context.read<AuthProvider>().user;
      if (user?.isTenant == true || user?.isOwner == true) {
        context.read<ProfileSummaryProvider>().load(force: true);
      }
      context.read<NotificationProvider>().refreshUnreadCount();
    });
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    final notificationProvider = context.watch<NotificationProvider>();
    final profileSummaryProvider = context.watch<ProfileSummaryProvider>();
    final summary = profileSummaryProvider.summary;

    final user = authProvider.user;
    final ownerMode = user?.isOwner == true;
    final tenantMode = user?.isTenant == true;

    return Scaffold(
      backgroundColor: AppColors.cream,
      drawer: ownerMode ? const RoleBasedDrawer() : null,
      bottomNavigationBar: ownerMode
          ? RoleBasedNavigation(
              roleItems: {UserRole.owner: RoleNavigationItems.ownerItems},
            )
          : null,

      // ============================================
      // APP BAR
      // ============================================
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,

        leading: ownerMode
            ? Builder(
                builder: (context) => IconButton(
                  tooltip: 'Ouvrir le menu',
                  onPressed: () => Scaffold.of(context).openDrawer(),
                  icon: const Icon(Icons.menu),
                ),
              )
            : IconButton(
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(
                  Icons.arrow_back_ios,
                  color: AppColors.textPrimary,
                  size: 20,
                ),
              ),

        title: const Text(
          'Mon Profil',
          style: TextStyle(
            fontFamily: 'Poppins',
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: AppColors.textPrimary,
          ),
        ),

        // ============================================
        // NOTIFICATIONS
        // ============================================
        actions: [
          IconButton(
            onPressed: () {
              _navigateToActivity(AppRoutes.notifications);
            },
            icon: Stack(
              clipBehavior: Clip.none,
              children: [
                const Icon(
                  Icons.notifications_none,
                  color: AppColors.textPrimary,
                  size: 22,
                ),

                if (notificationProvider.unreadCount > 0)
                  Positioned(
                    right: -3,
                    top: -3,
                    child: Container(
                      padding: const EdgeInsets.all(2),
                      decoration: BoxDecoration(
                        color: AppColors.error,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 1.5),
                      ),
                      constraints: const BoxConstraints(
                        minWidth: 14,
                        minHeight: 14,
                      ),
                      child: Text(
                        notificationProvider.unreadCount > 9
                            ? '9+'
                            : '${notificationProvider.unreadCount}',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 7,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),

      // ============================================
      // CONTENU
      // ============================================
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ============================================
            // EN-TÊTE DU PROFIL
            // ============================================
            ProfileHeader(
              name: user?.fullName ?? 'Utilisateur',
              email: user?.email ?? 'email@example.com',
              phone: user?.phone,
              emailVerified: user?.emailVerified ?? false,
              avatarUrl: user?.avatar,
              role: user?.roleName ?? 'Invité',

              onEdit: () {
                Navigator.of(context).pushNamed(AppRoutes.editProfile);
              },

              onAvatarTap: () {
                _showAvatarDialog(context, user?.avatar, user?.fullName ?? '');
              },
            ),

            const SizedBox(height: 20),

            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  Icon(
                    ownerMode
                        ? Icons.vpn_key_outlined
                        : tenantMode
                            ? Icons.house_outlined
                            : Icons.person_outline,
                    color: AppColors.primary,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      ownerMode
                          ? 'Espace propriétaire'
                          : tenantMode
                              ? 'Espace locataire'
                              : 'Espace personnel',
                      style: const TextStyle(
                        fontFamily: 'Poppins',
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            if (profileSummaryProvider.isLoading && summary == null)
              const SizedBox(
                height: 112,
                child: Center(child: CircularProgressIndicator()),
              )
            else if (profileSummaryProvider.hasError && summary == null)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      profileSummaryProvider.errorMessage ??
                          'Impossible de charger votre activité.',
                      style: const TextStyle(
                        fontFamily: 'Poppins',
                        color: AppColors.error,
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () =>
                          profileSummaryProvider.load(force: true),
                      icon: const Icon(Icons.refresh),
                      label: const Text('Réessayer'),
                    ),
                  ],
                ),
              )
            else if (summary != null && (ownerMode || tenantMode))
              Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: ownerMode
                    ? [
                        Expanded(
                          child: ProfileStatsCard(
                            icon: Icons.home_work_outlined,
                            value: '${summary.listingsTotal}',
                            label: 'Logements',
                            iconColor: AppColors.primary,
                            iconBackgroundColor:
                                AppColors.primary.withValues(alpha: 0.1),
                            onTap: () => Navigator.of(context)
                                _navigateToActivity(AppRoutes.myListings),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: ProfileStatsCard(
                            icon: Icons.event_available_outlined,
                            value: '${summary.visitsReceived}',
                            label: 'Visites reçues',
                            iconColor: AppColors.info,
                            iconBackgroundColor:
                                AppColors.info.withValues(alpha: 0.1),
                            onTap: () => Navigator.of(context)
                                _navigateToActivity(AppRoutes.ownerVisits),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: ProfileStatsCard(
                            icon: Icons.star_outline,
                            value: '${summary.reviewsReceived}',
                            label: 'Avis reçus',
                            iconColor: AppColors.warning,
                            iconBackgroundColor:
                                AppColors.warning.withValues(alpha: 0.1),
                            onTap: () => Navigator.of(context)
                                _navigateToActivity(AppRoutes.ownerReviews),
                          ),
                        ),
                      ]
                    : [
                        Expanded(
                          child: ProfileStatsCard(
                            icon: Icons.event_note_outlined,
                            value: '${summary.visitsTotal}',
                            label: 'Visites',
                            iconColor: AppColors.primary,
                            iconBackgroundColor:
                                AppColors.primary.withValues(alpha: 0.1),
                            onTap: () => Navigator.of(context)
                                _navigateToActivity(AppRoutes.visits),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: ProfileStatsCard(
                            icon: Icons.favorite_outline,
                            value: '${summary.favoritesTotal}',
                            label: 'Favoris',
                            iconColor: AppColors.error,
                            iconBackgroundColor:
                                AppColors.error.withValues(alpha: 0.1),
                            onTap: () => Navigator.of(context)
                                _navigateToActivity(AppRoutes.listingFavorites),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: ProfileStatsCard(
                            icon: Icons.hourglass_bottom,
                            value: '${summary.visitsPending}',
                            label: 'En attente',
                            iconColor: AppColors.warning,
                            iconBackgroundColor:
                                AppColors.warning.withValues(alpha: 0.1),
                            onTap: () => Navigator.of(context)
                                _navigateToActivity(AppRoutes.visits),
                          ),
                        ),
                      ],
              ),

            const SizedBox(height: 25),

            // ============================================
            // SECTION MES ACTIVITÉS
            // ============================================
            const Text(
              'MES ACTIVITÉS',
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: AppColors.textSecondary,
                letterSpacing: 1.5,
              ),
            ),

            const SizedBox(height: 12),

            if (user?.isOwner == true)
              ProfileMenuItem(
                icon: Icons.home_work_outlined,
                title: 'Mes logements',
                subtitle: 'Gérer vos logements',
                iconColor: AppColors.primary,
                iconBackgroundColor: AppColors.primary.withValues(alpha: 0.1),
                badge: summary == null ? null : '${summary.listingsTotal}',
                onTap: () {
                  _navigateToActivity(AppRoutes.myListings);
                },
              )
            else if (tenantMode)
              ProfileMenuItem(
                icon: Icons.favorite_outline,
                title: 'Mes favoris',
                subtitle: 'Vos logements sauvegardés',
                iconColor: AppColors.error,
                iconBackgroundColor: AppColors.error.withValues(alpha: 0.1),
                badge: summary == null ? null : '${summary.favoritesTotal}',
                onTap: () {
                  _navigateToActivity(AppRoutes.listingFavorites);
                },
              ),

            if (ownerMode || tenantMode) ...[
              const SizedBox(height: 10),
              ProfileMenuItem(
                icon: Icons.event_note_outlined,
                title: ownerMode ? 'Visites reçues' : 'Mes visites',
                subtitle: ownerMode
                    ? 'Consulter les demandes de vos logements'
                    : 'Suivre vos demandes de visite',
                iconColor: AppColors.primary,
                iconBackgroundColor: AppColors.primary.withValues(alpha: 0.1),
                badge: summary == null
                    ? null
                    : '${ownerMode ? summary.visitsReceived : summary.visitsTotal}',
                onTap: () {
                  Navigator.of(context).pushNamed(
                    ownerMode ? AppRoutes.ownerVisits : AppRoutes.visits,
                  );
                },
              ),
            ],

            if (ownerMode) ...[
              const SizedBox(height: 10),
              ProfileMenuItem(
                icon: Icons.star_outline,
                title: 'Avis reçus',
                subtitle: 'Consulter les avis par logement',
                iconColor: AppColors.warning,
                iconBackgroundColor:
                    AppColors.warning.withValues(alpha: 0.1),
                badge: summary == null
                    ? null
                    : '${summary.reviewsReceived}',
                onTap: () {
                  _navigateToActivity(AppRoutes.ownerReviews);
                },
              ),
            ],

            const SizedBox(height: 25),

            const Text(
              'PRÉFÉRENCES',
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: AppColors.textSecondary,
                letterSpacing: 1.5,
              ),
            ),
            const SizedBox(height: 12),
            ProfileMenuItem(
              icon: Icons.tune,
              title: 'Préférences',
              subtitle: 'Thème et notifications',
              iconColor: AppColors.primary,
              iconBackgroundColor: AppColors.primary.withValues(alpha: 0.1),
              onTap: () {
                Navigator.of(context).pushNamed(AppRoutes.preferences);
              },
            ),

            const SizedBox(height: 25),

            // ============================================
            // SECTION SÉCURITÉ
            // ============================================
            const Text(
              'SÉCURITÉ',
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: AppColors.textSecondary,
                letterSpacing: 1.5,
              ),
            ),

            const SizedBox(height: 12),

            // ============================================
            // CHANGER MOT DE PASSE
            // ============================================
            ProfileMenuItem(
              icon: Icons.lock_outline,
              title: 'Changer mot de passe',
              subtitle: 'Modifier votre mot de passe',
              iconColor: AppColors.primary,
              iconBackgroundColor: AppColors.primary.withValues(alpha: 0.1),
              onTap: () {
                Navigator.of(context).pushNamed(AppRoutes.changePassword);
              },
            ),

            const SizedBox(height: 10),

            // ============================================
            // NOTIFICATIONS
            // ============================================
            ProfileMenuItem(
              icon: Icons.notifications_none,
              title: 'Notifications',
              subtitle: notificationProvider.unreadCount > 0
                  ? '${notificationProvider.unreadCount} non lue(s)'
                  : 'Gérer vos notifications',
              iconColor: AppColors.info,
              iconBackgroundColor: AppColors.info.withValues(alpha: 0.1),
              badge: notificationProvider.unreadCount > 0
                  ? '${notificationProvider.unreadCount}'
                  : null,
              onTap: () {
                _navigateToActivity(AppRoutes.notifications);
              },
            ),

            const SizedBox(height: 25),

            // ============================================
            // SECTION SUPPORT
            // ============================================
            const Text(
              'SUPPORT',
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: AppColors.textSecondary,
                letterSpacing: 1.5,
              ),
            ),

            const SizedBox(height: 12),

            // ============================================
            // AIDE & SUPPORT
            // ============================================
            ProfileMenuItem(
              icon: Icons.help_outline,
              title: 'Aide & Support',
              subtitle: 'FAQ, assistance et contact',
              iconColor: AppColors.info,
              iconBackgroundColor: AppColors.info.withValues(alpha: 0.1),
              onTap: () {
                Navigator.of(context).pushNamed(AppRoutes.support);
              },
            ),

            const SizedBox(height: 10),

            // ============================================
            // CONDITIONS D'UTILISATION
            // ============================================
            ProfileMenuItem(
              icon: Icons.description_outlined,
              title: 'Conditions d\'utilisation',
              subtitle: 'Consultez les conditions de LogeFacile',
              iconColor: AppColors.textSecondary,
              iconBackgroundColor: AppColors.surface,
              onTap: () {
                Navigator.of(context).pushNamed(AppRoutes.termsConditions);
              },
            ),

            const SizedBox(height: 10),

            // ============================================
            // POLITIQUE DE CONFIDENTIALITÉ
            // ============================================
            ProfileMenuItem(
              icon: Icons.privacy_tip_outlined,
              title: 'Politique de confidentialité',
              subtitle: 'Comment vos données sont utilisées',
              iconColor: AppColors.textSecondary,
              iconBackgroundColor: AppColors.surface,
              onTap: () {
                Navigator.of(context).pushNamed(AppRoutes.privacyPolicy);
              },
            ),

            const SizedBox(height: 10),

            // ============================================
            // À PROPOS
            // ============================================
            ProfileMenuItem(
              icon: Icons.info_outline,
              title: 'À propos de LogeFacile',
              subtitle: 'Version 1.0.0',
              iconColor: AppColors.textSecondary,
              iconBackgroundColor: AppColors.surface,
              onTap: () {
                Navigator.of(context).pushNamed(AppRoutes.about);
              },
            ),

            const SizedBox(height: 30),

            // ============================================
            // BOUTON DÉCONNEXION
            // ============================================
            ProfileMenuItem(
              icon: Icons.logout,
              title: 'Se déconnecter',
              iconColor: AppColors.error,
              iconBackgroundColor: AppColors.error.withValues(alpha: 0.1),
              isDestructive: true,
              showArrow: false,
              onTap: () {
                _showLogoutDialog(context, authProvider);
              },
            ),

            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }

  // ============================================
  // DIALOG AVATAR
  // ============================================

  Future<void> _navigateToActivity(String routeName) async {
    await Navigator.of(context).pushNamed(routeName);
    if (!mounted) return;

    final user = context.read<AuthProvider>().user;
    if (user?.isOwner == true || user?.isTenant == true) {
      await context.read<ProfileSummaryProvider>().load(force: true);
    }
    await context.read<NotificationProvider>().refreshUnreadCount();
  }

  void _showAvatarDialog(BuildContext context, String? avatarUrl, String name) {
    showDialog(
      context: context,
      builder: (dialogContext) {
        return Dialog(
          backgroundColor: Colors.transparent,
          child: Stack(
            children: [
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // ========================================
                  // AVATAR AGRANDI
                  // ========================================
                  Container(
                    width: 200,
                    height: 200,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 3),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.2),
                          blurRadius: 20,
                        ),
                      ],
                    ),
                    child: avatarUrl != null && avatarUrl.isNotEmpty
                        ? ClipOval(
                            child: Image.network(
                              avatarUrl,
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stackTrace) {
                                return _buildAvatarFallback(name);
                              },
                            ),
                          )
                        : _buildAvatarFallback(name),
                  ),

                  const SizedBox(height: 15),

                  // ========================================
                  // NOM
                  // ========================================
                  Text(
                    name,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),

              // ============================================
              // BOUTON FERMER
              // ============================================
              Positioned(
                top: 5,
                right: 5,
                child: GestureDetector(
                  onTap: () {
                    Navigator.of(dialogContext).pop();
                  },
                  child: Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.5),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.close,
                      size: 18,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // ============================================
  // FALLBACK POUR L'AVATAR
  // ============================================

  Widget _buildAvatarFallback(String name) {
    return Container(
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white,
      ),
      child: Center(
        child: Text(
          name.isNotEmpty ? name[0].toUpperCase() : '?',
          style: const TextStyle(
            fontFamily: 'Poppins',
            fontSize: 60,
            fontWeight: FontWeight.bold,
            color: AppColors.primary,
          ),
        ),
      ),
    );
  }

  // ============================================
  // DIALOG DÉCONNEXION
  // ============================================

  void _showLogoutDialog(BuildContext context, AuthProvider authProvider) {
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),

          // ==========================================
          // TITRE
          // ==========================================
          title: const Text(
            'Se déconnecter ?',
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),

          // ==========================================
          // MESSAGE
          // ==========================================
          content: const Text(
            'Vous devrez vous reconnecter pour accéder à votre compte.',
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 14,
              fontWeight: FontWeight.w400,
              color: AppColors.textSecondary,
              height: 1.5,
            ),
          ),

          // ==========================================
          // ACTIONS
          // ==========================================
          actions: [
            // ========================================
            // ANNULER
            // ========================================
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop();
              },
              child: const Text(
                'Annuler',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textSecondary,
                ),
              ),
            ),

            // ========================================
            // DÉCONNEXION
            // ========================================
            ElevatedButton(
              onPressed: () async {
                Navigator.of(dialogContext).pop();

                await authProvider.logout();

                if (context.mounted) {
                  context.read<ProfileSummaryProvider>().clear();
                  Navigator.of(
                    context,
                  ).pushNamedAndRemoveUntil(AppRoutes.login, (route) => false);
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
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
