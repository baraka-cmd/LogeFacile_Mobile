// ============================================
// ÉCRAN DE PROFIL UTILISATEUR - VERSION PREMIUM
// ============================================
// Affiche les informations, statistiques, menu
// et déconnexion. Design LogeFacile.
// ============================================

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../../../core/constants/app_colors.dart';
import '../../../../../../routes/app_routes.dart';
import '../../../../auth/presentation/providers/auth_provider.dart';
import '../../../../notifications/presentation/providers/notification_provider.dart';
import '../../../../../locataire/listings/presentation/providers/listing_favorite_provider.dart';
import '../widgets/profile_header.dart';
import '../providers/profile_summary_provider.dart';
import '../widgets/profile_menu_item.dart';
import '../../../../../../shared/widgets/navigation/logefacile_drawer.dart';
import '../../../../../../shared/widgets/navigation/logefacile_bottom_navigation.dart';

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
      if (!mounted) return;
      final authProvider = context.read<AuthProvider>();
      unawaited(authProvider.refreshProfile());

      if (authProvider.isAuthenticated &&
          (authProvider.isOwner || authProvider.isTenant)) {
        context.read<ProfileSummaryProvider>().load(force: true);
      }
      final isTenant = authProvider.user?.isTenant == true;
      if (isTenant) {
        context.read<ListingFavoriteProvider>().loadFavorites();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    final notificationProvider = context.watch<NotificationProvider>();
    final listingFavoriteProvider = context.watch<ListingFavoriteProvider>();
    final profileSummaryProvider = context.watch<ProfileSummaryProvider>();

    final user = authProvider.user;
    final ownerMode = user?.roles.contains('owner') == true;
    final logeFacileMode = ownerMode || user?.isTenant == true;

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      drawer: logeFacileMode ? const LogeFacileDrawer() : null,
      bottomNavigationBar: logeFacileMode
          ? const LogeFacileBottomNavigation()
          : null,

      // ============================================
      // APP BAR
      // ============================================
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.surface,
        elevation: 0,

        leading: logeFacileMode
            ? Builder(
                builder: (context) => IconButton(
                  tooltip: 'Ouvrir le menu',
                  onPressed: () => Scaffold.of(context).openDrawer(),
                  icon: Icon(Icons.menu),
                ),
              )
            : IconButton(
                onPressed: () => Navigator.of(context).pop(),
                icon: Icon(
                  Icons.arrow_back_ios,
                  color: Theme.of(context).colorScheme.onSurface,
                  size: 20,
                ),
              ),

        title: Text(
          'Mon Profil',
          style: TextStyle(
            fontFamily: 'Poppins',
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Theme.of(context).colorScheme.onSurface,
          ),
        ),

        // ============================================
        // NOTIFICATIONS
        // ============================================
        actions: [
          IconButton(
            onPressed: () {
              Navigator.of(context).pushNamed(AppRoutes.notifications);
            },
            icon: Stack(
              clipBehavior: Clip.none,
              children: [
                Icon(
                  Icons.notifications_none,
                  color: Theme.of(context).colorScheme.onSurface,
                  size: 22,
                ),

                if (notificationProvider.unreadCount > 0)
                  Positioned(
                    right: -3,
                    top: -3,
                    child: Container(
                      padding: const EdgeInsets.all(2),
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.error,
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
                        style: TextStyle(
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
              email: user?.email.trim().isNotEmpty == true
                  ? user!.email
                  : 'Adresse e-mail non renseignée',
              avatarUrl: user?.avatar,
              role: user?.roleName ?? 'Invité',

              onEdit: () {
                Navigator.of(context).pushNamed(AppRoutes.editProfile);
              },

              onAvatarTap: () {
                _showAvatarDialog(context, user?.avatar, user?.fullName ?? '');
              },
            ),

            const SizedBox(height: 12),
            _buildActivitySummary(
              context,
              profileSummaryProvider,
              ownerMode: ownerMode,
              tenantMode: user?.isTenant == true,
            ),
            const SizedBox(height: 12),

            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: (user?.hasVerifiedEmail == true)
                    ? Theme.of(
                        context,
                      ).colorScheme.secondary.withValues(alpha: 0.08)
                    : Theme.of(
                        context,
                      ).colorScheme.primary.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Icon(
                    (user?.hasVerifiedEmail == true)
                        ? Icons.verified_outlined
                        : Icons.info_outline,
                    color: (user?.hasVerifiedEmail == true)
                        ? Theme.of(context).colorScheme.secondary
                        : Theme.of(context).colorScheme.primary,
                    size: 20,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      (user?.hasVerifiedEmail == true)
                          ? 'Adresse e-mail vérifiée'
                          : 'Adresse e-mail non vérifiée',
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                    ),
                  ),
                  if (user?.hasVerifiedEmail != true)
                    TextButton(
                      onPressed: authProvider.isLoading
                          ? null
                          : () async {
                              final sent = await authProvider
                                  .resendEmailVerification();
                              if (!mounted) return;
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    sent
                                        ? 'Lien de vérification envoyé.'
                                        : authProvider.errorMessage ??
                                              'Impossible d’envoyer le lien.',
                                  ),
                                  behavior: SnackBarBehavior.floating,
                                ),
                              );
                            },
                      child: Text('Renvoyer'),
                    ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Theme.of(
                  context,
                ).colorScheme.primary.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  Icon(
                    user?.isOwner == true
                        ? Icons.vpn_key_outlined
                        : Icons.house_outlined,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      user?.isOwner == true
                          ? 'Espace propriétaire'
                          : 'Espace locataire',
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        fontWeight: FontWeight.w600,
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 25),

            // ============================================
            // SECTION MES ACTIVITÉS
            // ============================================
            Text(
              'MES ACTIVITÉS',
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
                letterSpacing: 1.5,
              ),
            ),

            const SizedBox(height: 12),

            if (user?.isOwner == true)
              ProfileMenuItem(
                icon: Icons.home_work_outlined,
                title: 'Mes annonces',
                subtitle: 'Gérer vos logements',
                iconColor: Theme.of(context).colorScheme.primary,
                iconBackgroundColor: Theme.of(
                  context,
                ).colorScheme.primary.withValues(alpha: 0.1),
                onTap: () {
                  Navigator.of(context).pushNamed(AppRoutes.myListings);
                },
              )
            else
              ProfileMenuItem(
                icon: Icons.favorite_outline,
                title: 'Mes favoris',
                subtitle: 'Vos logements sauvegardés',
                iconColor: Theme.of(context).colorScheme.error,
                iconBackgroundColor: Theme.of(
                  context,
                ).colorScheme.error.withValues(alpha: 0.1),
                badge: '${listingFavoriteProvider.favorites.length}',
                onTap: () {
                  Navigator.of(context).pushNamed(AppRoutes.listingFavorites);
                },
              ),

            const SizedBox(height: 10),
            ProfileMenuItem(
              icon: Icons.event_note_outlined,
              title: user?.isOwner == true ? 'Visites reçues' : 'Mes visites',
              subtitle: user?.isOwner == true
                  ? 'Consulter les demandes de vos logements'
                  : 'Suivre vos demandes de visite',
              iconColor: Theme.of(context).colorScheme.primary,
              iconBackgroundColor: Theme.of(
                context,
              ).colorScheme.primary.withValues(alpha: 0.1),
              onTap: () {
                Navigator.of(context).pushNamed(
                  user?.isOwner == true
                      ? AppRoutes.ownerVisits
                      : AppRoutes.visits,
                );
              },
            ),

            const SizedBox(height: 10),

            if (user?.isOwner == true) ...[
              ProfileMenuItem(
                icon: Icons.star_outline,
                title: 'Mes avis et ma réputation',
                subtitle: 'Consulter les avis reçus par logement',
                iconColor: Theme.of(context).colorScheme.primary,
                iconBackgroundColor: Theme.of(
                  context,
                ).colorScheme.primary.withValues(alpha: 0.1),
                onTap: () {
                  Navigator.of(context).pushNamed(AppRoutes.ownerReviews);
                },
              ),
              const SizedBox(height: 10),
              const SizedBox(height: 15),
              Text(
                'IDENTITÉ PUBLIQUE',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                  letterSpacing: 1.5,
                ),
              ),
              const SizedBox(height: 12),
              ProfileMenuItem(
                icon: Icons.visibility_outlined,
                title: 'Aperçu de mon profil public',
                subtitle: 'Voir ce que les locataires peuvent consulter',
                iconColor: Theme.of(context).colorScheme.primary,
                iconBackgroundColor: Theme.of(
                  context,
                ).colorScheme.primary.withValues(alpha: 0.1),
                onTap: () {
                  Navigator.of(context).pushNamed(
                    AppRoutes.ownerDetail,
                    arguments: {'ownerId': user!.id, 'ownerPreview': true},
                  );
                },
              ),
              const SizedBox(height: 10),
            ],

            const SizedBox(height: 25),

            Text(
              'PRÉFÉRENCES',
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
                letterSpacing: 1.5,
              ),
            ),
            const SizedBox(height: 12),
            ProfileMenuItem(
              icon: Icons.tune,
              title: 'Préférences',
              subtitle: 'Thème et notifications',
              iconColor: Theme.of(context).colorScheme.primary,
              iconBackgroundColor: Theme.of(
                context,
              ).colorScheme.primary.withValues(alpha: 0.1),
              onTap: () {
                Navigator.of(context).pushNamed(AppRoutes.preferences);
              },
            ),

            const SizedBox(height: 25),

            // ============================================
            // SECTION SÉCURITÉ
            // ============================================
            Text(
              'SÉCURITÉ',
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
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
              iconColor: Theme.of(context).colorScheme.primary,
              iconBackgroundColor: Theme.of(
                context,
              ).colorScheme.primary.withValues(alpha: 0.1),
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
                Navigator.of(context).pushNamed(AppRoutes.notifications);
              },
            ),

            const SizedBox(height: 25),

            // ============================================
            // SECTION SUPPORT
            // ============================================
            Text(
              'SUPPORT',
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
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
              iconColor: Theme.of(context).colorScheme.onSurfaceVariant,
              iconBackgroundColor: Theme.of(
                context,
              ).colorScheme.surfaceContainerHigh,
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
              iconColor: Theme.of(context).colorScheme.onSurfaceVariant,
              iconBackgroundColor: Theme.of(
                context,
              ).colorScheme.surfaceContainerHigh,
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
              iconColor: Theme.of(context).colorScheme.onSurfaceVariant,
              iconBackgroundColor: Theme.of(
                context,
              ).colorScheme.surfaceContainerHigh,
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
              iconColor: Theme.of(context).colorScheme.error,
              iconBackgroundColor: Theme.of(
                context,
              ).colorScheme.error.withValues(alpha: 0.1),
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

  Widget _buildActivitySummary(
    BuildContext context,
    ProfileSummaryProvider provider, {
    required bool ownerMode,
    required bool tenantMode,
  }) {
    final theme = Theme.of(context);
    if (provider.isLoading && provider.summary == null) {
      return const LinearProgressIndicator(minHeight: 2);
    }
    if (provider.hasError && provider.summary == null) {
      return Align(
        alignment: Alignment.centerLeft,
        child: TextButton.icon(
          onPressed: () => provider.load(force: true),
          icon: Icon(Icons.refresh, size: 16),
          label: const Text('Actualiser mes statistiques'),
        ),
      );
    }
    final summary = provider.summary;
    if (summary == null || (!ownerMode && !tenantMode)) {
      return const SizedBox.shrink();
    }
    final metrics = ownerMode
        ? [
            ('Annonces', summary.listingsTotal),
            ('Visites reçues', summary.visitsReceived),
            ('Avis reçus', summary.reviewsReceived),
          ]
        : [
            ('Mes visites', summary.visitsTotal),
            ('En attente', summary.visitsPending),
            ('Favoris', summary.favoritesTotal),
          ];

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'MON ACTIVITÉ',
            style: theme.textTheme.labelMedium?.copyWith(
              fontWeight: FontWeight.w700,
              letterSpacing: 1.1,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: metrics.map((metric) {
              final index = metrics.indexOf(metric);
              return Expanded(
                child: Container(
                  margin: EdgeInsets.only(
                    right: index == metrics.length - 1 ? 0 : 8,
                  ),
                  padding: const EdgeInsets.symmetric(
                    vertical: 10,
                    horizontal: 6,
                  ),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surfaceContainerHigh,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    children: [
                      Text(
                        metric.$2.toString(),
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: theme.colorScheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        metric.$1,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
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
                    style: TextStyle(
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
                    child: Icon(Icons.close, size: 18, color: Colors.white),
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
          style: TextStyle(
            fontFamily: 'Poppins',
            fontSize: 60,
            fontWeight: FontWeight.bold,
            color: Theme.of(context).colorScheme.primary,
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
          backgroundColor: Theme.of(context).colorScheme.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),

          // ==========================================
          // TITRE
          // ==========================================
          title: Text(
            'Se déconnecter ?',
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),

          // ==========================================
          // MESSAGE
          // ==========================================
          content: Text(
            'Vous devrez vous reconnecter pour accéder à votre compte.',
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 14,
              fontWeight: FontWeight.w400,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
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
              child: Text(
                'Annuler',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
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
                  Navigator.of(
                    context,
                  ).pushNamedAndRemoveUntil(AppRoutes.login, (route) => false);
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Theme.of(context).colorScheme.error,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Text(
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
