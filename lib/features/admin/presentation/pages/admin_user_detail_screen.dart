// ============================================
// PAGE : AdminUserDetailScreen (MOBILE SENIOR)
// ============================================
// Écran de détail d'un utilisateur - 100% dynamique.
// - Charge les données depuis l'API
// - Accordéons pour les sections
// - Actions fonctionnelles (activer, bannir, changer rôle)
// - Pull-to-refresh
// - Bottom sheet pour les actions secondaires
// ============================================

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';

// Core
import '../../../../core/constants/app_colors.dart';
import '../../../shared/auth/presentation/providers/auth_provider.dart';

// Providers
import '../providers/admin_user_provider.dart';

// Entities
import '../../domain/entities/admin_user.dart';

// Widgets
import '../widgets/admin_confirm_dialog.dart';

class AdminUserDetailScreen extends StatefulWidget {
  final int userId;

  const AdminUserDetailScreen({super.key, required this.userId});

  @override
  State<AdminUserDetailScreen> createState() => _AdminUserDetailScreenState();
}

class _AdminUserDetailScreenState extends State<AdminUserDetailScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _entryController;
  late final Animation<double> _fadeIn;

  @override
  void initState() {
    super.initState();

    _entryController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 350),
    );

    _fadeIn = CurvedAnimation(parent: _entryController, curve: Curves.easeOut);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadUserDetail();
    });
  }

  @override
  void dispose() {
    _entryController.dispose();
    super.dispose();
  }

  Future<void> _loadUserDetail() async {
    final provider = context.read<AdminUserProvider>();
    await provider.loadUserDetail(widget.userId);
    if (mounted) {
      _entryController.forward();
    }
  }

  Future<void> _reload() async {
    final provider = context.read<AdminUserProvider>();
    await provider.loadUserDetail(widget.userId);
  }

  // ============================================
  // BUILD
  // ============================================

  @override
  Widget build(BuildContext context) {
    return Consumer<AdminUserProvider>(
      builder: (context, provider, _) {
        final user = provider.currentUser;

        return Scaffold(
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,
          appBar: _buildAppBar(provider, user),
          body: _buildBody(provider, user),
        );
      },
    );
  }

  // ============================================
  // APPBAR
  // ============================================

  PreferredSizeWidget _buildAppBar(
    AdminUserProvider provider,
    AdminUser? user,
  ) {
    return AppBar(
      backgroundColor: Theme.of(context).colorScheme.surface,
      elevation: 0,
      scrolledUnderElevation: 1,
      leading: IconButton(
        icon: const Icon(
          Icons.arrow_back_ios_new_rounded,
          size: 20,
          color: AppColors.textPrimary,
        ),
        onPressed: () => Navigator.of(context).pop(),
      ),
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Détail utilisateur',
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
          if (user != null)
            Text(
              user.email,
              style: const TextStyle(
                fontFamily: 'Poppins',
                fontSize: 11,
                color: AppColors.textTertiary,
              ),
            ),
        ],
      ),
      actions: [
        IconButton(
          icon: provider.isUpdating
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppColors.primary,
                  ),
                )
              : const Icon(Icons.refresh, color: AppColors.textPrimary),
          onPressed: provider.isUpdating ? null : _reload,
        ),
        const SizedBox(width: 4),
      ],
    );
  }

  // ============================================
  // BODY
  // ============================================

  Widget _buildBody(AdminUserProvider provider, AdminUser? user) {
    if (provider.isLoadingDetail && user == null) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      );
    }

    if (provider.hasError && user == null) {
      return _buildErrorState(provider.errorMessage);
    }

    if (user == null) {
      return _buildEmptyState();
    }

    return RefreshIndicator(
      onRefresh: _reload,
      color: AppColors.primary,
      child: FadeTransition(
        opacity: _fadeIn,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            // 1. Carte profil
            _buildProfileCard(user),

            const SizedBox(height: 16),

            // 2. Statistiques
            _buildStatsSection(user),

            const SizedBox(height: 16),

            // 3. Informations détaillées
            _buildInfoAccordion(user),

            const SizedBox(height: 16),

            _buildHistorySection(user),

            const SizedBox(height: 16),

            _buildActivityLists(provider, user),

            const SizedBox(height: 16),

            // 4. Actions
            _buildActionsSection(provider, user),

            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  // ============================================
  // SECTION : PROFIL
  // ============================================

  Widget _buildProfileCard(AdminUser user) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          // Avatar
          _buildAvatar(user),

          const SizedBox(height: 14),

          // Nom complet
          Text(
            user.fullName,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: 'Poppins',
              fontSize: 19,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 4),

          // Email : affichée uniquement si l'API autorise l'accès aux coordonnées.
          if (user.email.isNotEmpty) ...[
            Text(
              user.email,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: 'Poppins',
                fontSize: 13,
                color: AppColors.textTertiary,
              ),
            ),
            const SizedBox(height: 12),
          ],

          // Badges (rôle + statut)
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: [_buildRoleBadge(user), _buildStatusBadge(user)],
          ),

          // Téléphone
          if (user.phone != null && user.phone!.isNotEmpty) ...[
            const SizedBox(height: 20),
            Container(height: 1, color: AppColors.borderColor),
            const SizedBox(height: 16),
            _buildProfileInfoRow(Icons.phone_outlined, user.phone!),
          ],

          // Localisation
          if ((user.city != null && user.city!.isNotEmpty) ||
              (user.country != null && user.country!.isNotEmpty)) ...[
            const SizedBox(height: 8),
            _buildProfileInfoRow(
              Icons.location_on_outlined,
              [
                user.city,
                user.country,
              ].where((e) => e != null && e.isNotEmpty).join(', '),
            ),
          ],

          // Adresse
          if (user.address != null && user.address!.isNotEmpty) ...[
            const SizedBox(height: 8),
            _buildProfileInfoRow(Icons.home_outlined, user.address!),
          ],

          // Date de création
          const SizedBox(height: 8),
          _buildProfileInfoRow(
            Icons.calendar_today_outlined,
            'Membre depuis ${user.createdAtFormatted}',
          ),
        ],
      ),
    );
  }

  // ============================================
  // AVATAR
  // ============================================

  Widget _buildAvatar(AdminUser user) {
    final hasAvatar = user.avatar != null && user.avatar!.isNotEmpty;

    return Container(
      width: 88,
      height: 88,
      decoration: BoxDecoration(
        color: AppColors.primary,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.2),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: hasAvatar
          ? CachedNetworkImage(
              imageUrl: user.avatar!,
              fit: BoxFit.cover,
              placeholder: (_, __) => _buildInitials(user),
              errorWidget: (_, __, ___) => _buildInitials(user),
            )
          : _buildInitials(user),
    );
  }

  Widget _buildInitials(AdminUser user) {
    return Center(
      child: Text(
        user.initials,
        style: const TextStyle(
          fontFamily: 'Poppins',
          fontSize: 30,
          fontWeight: FontWeight.bold,
          color: Colors.white,
        ),
      ),
    );
  }

  // ============================================
  // BADGES
  // ============================================

  Widget _buildRoleBadge(AdminUser user) {
    String label = 'Client';
    Color color = AppColors.successDark;
    Color bgColor = AppColors.successLight;
    IconData icon = Icons.person_outline;

    if (user.isAdmin) {
      label = 'Administrateur';
      color = const Color(0xFF6B21A8);
      bgColor = const Color(0xFFF3E8FF);
      icon = Icons.admin_panel_settings_outlined;
    } else if (user.isSeller) {
      label = 'Vendeur';
      color = AppColors.warningDark;
      bgColor = AppColors.warningLight;
      icon = Icons.storefront_outlined;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusBadge(AdminUser user) {
    Color bgColor;
    Color textColor;
    String label;
    IconData icon;

    if (user.isDeleted) {
      bgColor = AppColors.surfaceAlt;
      textColor = AppColors.textTertiary;
      label = 'Supprimé';
      icon = Icons.delete_outline;
    } else if (user.isBanned) {
      bgColor = AppColors.errorLight;
      textColor = AppColors.errorDark;
      label = 'Banni';
      icon = Icons.block;
    } else if (user.isSuspended) {
      bgColor = AppColors.warningLight;
      textColor = AppColors.warningDark;
      label = 'Suspendu';
      icon = Icons.pause_circle_outline;
    } else if (!user.isActive) {
      bgColor = AppColors.statusInactiveBg;
      textColor = AppColors.statusInactiveText;
      label = 'Inactif';
      icon = Icons.do_not_disturb_on_outlined;
    } else {
      bgColor = AppColors.successLight;
      textColor = AppColors.successDark;
      label = 'Actif';
      icon = Icons.check_circle_outline;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: textColor),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: textColor,
            ),
          ),
        ],
      ),
    );
  }

  // ============================================
  // LIGNE D'INFO
  // ============================================

  Widget _buildProfileInfoRow(IconData icon, String text) {
    return Row(
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: AppColors.surfaceAlt,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, size: 16, color: AppColors.textSecondary),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              fontFamily: 'Poppins',
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: AppColors.textSecondary,
            ),
          ),
        ),
      ],
    );
  }

  // ============================================
  // SECTION : STATISTIQUES
  // ============================================

  Widget _buildStatsSection(AdminUser user) {
    final owner = user.activity['owner'] is Map
        ? Map<String, dynamic>.from(user.activity['owner'] as Map)
        : <String, dynamic>{};
    final tenant = user.activity['tenant'] is Map
        ? Map<String, dynamic>.from(user.activity['tenant'] as Map)
        : <String, dynamic>{};

    final metrics =
        <
          ({IconData icon, String label, String value, Color color, Color bg})
        >[];

    if (user.isOwner) {
      metrics.addAll([
        (
          icon: Icons.home_work_outlined,
          label: 'Annonces',
          value: '${owner['listings_total'] ?? user.listingsCount}',
          color: AppColors.warningDark,
          bg: AppColors.warningLight,
        ),
        (
          icon: Icons.public_outlined,
          label: 'Publiées',
          value: '${owner['listings_published'] ?? 0}',
          color: AppColors.info,
          bg: AppColors.infoLight,
        ),
        (
          icon: Icons.check_circle_outline,
          label: 'Disponibles',
          value: '${owner['listings_available'] ?? 0}',
          color: AppColors.success,
          bg: AppColors.successLight,
        ),
        (
          icon: Icons.key_outlined,
          label: 'Louées',
          value: '${owner['listings_rented'] ?? 0}',
          color: AppColors.info,
          bg: AppColors.infoLight,
        ),
        (
          icon: Icons.archive_outlined,
          label: 'Retirées',
          value: '${owner['listings_removed'] ?? 0}',
          color: AppColors.textTertiary,
          bg: AppColors.surfaceAlt,
        ),
        (
          icon: Icons.event_available_outlined,
          label: 'Visites reçues',
          value: '${owner['visits_received'] ?? user.visitsReceivedCount}',
          color: AppColors.success,
          bg: AppColors.successLight,
        ),
        (
          icon: Icons.hourglass_empty,
          label: 'Visites en attente',
          value: '${owner['visits_pending'] ?? 0}',
          color: AppColors.warning,
          bg: AppColors.warningLight,
        ),
        (
          icon: Icons.event_outlined,
          label: 'Visites confirmées',
          value: '${owner['visits_confirmed'] ?? 0}',
          color: AppColors.info,
          bg: AppColors.infoLight,
        ),
        (
          icon: Icons.event_available,
          label: 'Visites terminées',
          value: '${owner['visits_completed'] ?? 0}',
          color: AppColors.success,
          bg: AppColors.successLight,
        ),
        (
          icon: Icons.star_outline,
          label: 'Avis publiés',
          value: '${owner['reviews_published'] ?? user.listingReviewsCount}',
          color: AppColors.warning,
          bg: AppColors.warningLight,
        ),
        (
          icon: Icons.flag_outlined,
          label: 'Avis signalés',
          value: '${owner['reviews_reported'] ?? 0}',
          color: AppColors.error,
          bg: AppColors.errorLight,
        ),
      ]);
    }
    if (user.isTenant) {
      metrics.addAll([
        (
          icon: Icons.favorite_outline,
          label: 'Favoris logements',
          value: '${tenant['favorites_total'] ?? user.listingFavoritesCount}',
          color: const Color(0xFFEC4899),
          bg: const Color(0xFFFCE7F3),
        ),
        (
          icon: Icons.event_outlined,
          label: 'Visites demandées',
          value: '${tenant['visits_requested'] ?? user.visitsRequestedCount}',
          color: AppColors.info,
          bg: AppColors.infoLight,
        ),
        (
          icon: Icons.hourglass_empty,
          label: 'Visites en attente',
          value: '${tenant['visits_pending'] ?? 0}',
          color: AppColors.warning,
          bg: AppColors.warningLight,
        ),
        (
          icon: Icons.event_available_outlined,
          label: 'Visites confirmées',
          value: '${tenant['visits_confirmed'] ?? 0}',
          color: AppColors.success,
          bg: AppColors.successLight,
        ),
        (
          icon: Icons.event_available,
          label: 'Visites terminées',
          value: '${tenant['visits_completed'] ?? 0}',
          color: AppColors.success,
          bg: AppColors.successLight,
        ),
        (
          icon: Icons.event_busy,
          label: 'Visites annulées / autres',
          value: '${tenant['visits_cancelled'] ?? 0}',
          color: AppColors.error,
          bg: AppColors.errorLight,
        ),
        (
          icon: Icons.star_outline,
          label: 'Avis publiés',
          value: '${tenant['reviews_published'] ?? user.listingReviewsCount}',
          color: AppColors.warning,
          bg: AppColors.warningLight,
        ),
        (
          icon: Icons.flag_outlined,
          label: 'Avis signalés',
          value: '${tenant['reviews_reported'] ?? 0}',
          color: AppColors.error,
          bg: AppColors.errorLight,
        ),
      ]);
    }
    if (!user.isOwner && !user.isTenant) {
      metrics.add((
        icon: Icons.support_agent_outlined,
        label: 'Tickets support',
        value:
            '${user.activity['support_tickets_count'] ?? user.supportTicketsCount}',
        color: AppColors.info,
        bg: AppColors.infoLight,
      ));
    }

    metrics.addAll([
      (
        icon: Icons.login,
        label: 'Dernière connexion',
        value: user.lastLoginFormatted,
        color: AppColors.textTertiary,
        bg: AppColors.surfaceAlt,
      ),
      (
        icon: Icons.access_time,
        label: 'Membre depuis',
        value: user.createdAtFormatted,
        color: const Color(0xFF8B5CF6),
        bg: const Color(0xFFF3E8FF),
      ),
    ]);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.only(left: 4, bottom: 10),
          child: Text(
            "Activité LogeFacile",
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
        ),
        GridView.count(
          crossAxisCount: 2,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: 2.1,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          children: metrics
              .map(
                (metric) => _buildStatItem(
                  icon: metric.icon,
                  label: metric.label,
                  value: metric.value,
                  color: metric.color,
                  bgColor: metric.bg,
                ),
              )
              .toList(),
        ),
      ],
    );
  }

  Widget _buildStatItem({
    required IconData icon,
    required String label,
    required String value,
    required Color color,
    required Color bgColor,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 18, color: color),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  value,
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  label,
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 10,
                    color: AppColors.textTertiary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ============================================
  // SECTION : INFORMATIONS DÉTAILLÉES
  // ============================================

  Widget _buildInfoAccordion(AdminUser user) {
    return _buildAccordion(
      title: 'Informations détaillées',
      icon: Icons.info_outline,
      color: AppColors.info,
      initiallyExpanded: true,
      child: Column(
        children: [
          _buildInfoRow('ID', '${user.id}'),
          _buildInfoRow('Nom complet', user.fullName),
          if (user.email.isNotEmpty) _buildInfoRow('Email', user.email),
          if (user.suspensionReason?.isNotEmpty == true)
            _buildInfoRow('Motif de suspension', user.suspensionReason!),
          if (user.suspensionEndsAt != null)
            _buildInfoRow(
              'Fin de suspension',
              user.suspensionEndsAt!.toLocal().toString(),
            ),
          if (user.banReason?.isNotEmpty == true)
            _buildInfoRow('Motif de bannissement', user.banReason!),
          if (user.firstName != null) _buildInfoRow('Prénom', user.firstName!),
          if (user.lastName != null) _buildInfoRow('Nom', user.lastName!),
          if (user.phone != null && user.phone!.isNotEmpty)
            _buildInfoRow('Téléphone', user.phone!),
          if (user.country != null && user.country!.isNotEmpty)
            _buildInfoRow('Pays', user.country!),
          if (user.city != null && user.city!.isNotEmpty)
            _buildInfoRow('Ville', user.city!),
          if (user.address != null && user.address!.isNotEmpty)
            _buildInfoRow('Adresse', user.address!),
          _buildInfoRow('Langue', user.language.toUpperCase()),
          _buildInfoRow('Devise', user.currency),
          _buildInfoRow(
            'Email vérifié',
            user.isVerified ? 'Oui' : 'Non',
            valueColor: user.isVerified ? AppColors.success : AppColors.warning,
          ),
          _buildInfoRow('Dernière activité', user.lastActivityFormatted),
        ],
      ),
    );
  }

  Widget _buildInfoRow(String label, String value, {Color? valueColor}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: const TextStyle(
                fontFamily: 'Poppins',
                fontSize: 12,
                color: AppColors.textTertiary,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: valueColor ?? AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHistorySection(AdminUser user) {
    final rawHistory = user.activity['admin_history'];
    if (rawHistory is! List || rawHistory.isEmpty) {
      return const SizedBox.shrink();
    }

    final history = rawHistory
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();

    if (history.isEmpty) return const SizedBox.shrink();

    return _buildAccordion(
      title: 'Historique administratif',
      icon: Icons.history,
      color: AppColors.info,
      child: Column(
        children: history.map((entry) {
          final successful = entry['is_successful'] == true;
          final action = (entry['action'] ?? 'Action').toString().replaceAll(
            '_',
            ' ',
          );
          final actor = (entry['actor_name'] ?? 'Personnel administratif')
              .toString();
          final date = (entry['created_at'] ?? '').toString();
          final description = (entry['description'] ?? '').toString();

          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  successful ? Icons.check_circle_outline : Icons.error_outline,
                  color: successful ? AppColors.success : AppColors.error,
                  size: 18,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        action,
                        style: const TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      if (description.isNotEmpty)
                        Text(
                          description,
                          style: const TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 10,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      Text(
                        '$actor · $date',
                        style: const TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 9,
                          color: AppColors.textTertiary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildActivityLists(AdminUserProvider provider, AdminUser user) {
    final actor = context.watch<AuthProvider>().user;
    final canViewActivity =
        actor != null &&
        (actor.isAdmin ||
            actor.permissions.contains('admin.users.view_activity'));
    if (!canViewActivity) return const SizedBox.shrink();

    final owner = user.activity['owner'] is Map
        ? Map<String, dynamic>.from(user.activity['owner'] as Map)
        : <String, dynamic>{};
    final tenant = user.activity['tenant'] is Map
        ? Map<String, dynamic>.from(user.activity['tenant'] as Map)
        : <String, dynamic>{};

    final sections = <({String key, String title, IconData icon, int count})>[];
    if (user.isOwner || user.isTenant) {
      sections.add((
        key: 'visits',
        title: 'Visites',
        icon: Icons.event_outlined,
        count:
            ((owner['visits_received'] as num?)?.toInt() ?? 0) +
            ((tenant['visits_requested'] as num?)?.toInt() ?? 0),
      ));
      sections.add((
        key: 'reviews',
        title: 'Avis',
        icon: Icons.star_outline,
        count:
            ((owner['reviews_published'] as num?)?.toInt() ?? 0) +
            ((tenant['reviews_published'] as num?)?.toInt() ?? 0),
      ));
    }
    if (user.isTenant) {
      sections.add((
        key: 'favorites',
        title: 'Logements favoris',
        icon: Icons.favorite_outline,
        count:
            (tenant['favorites_total'] as num?)?.toInt() ??
            user.listingFavoritesCount,
      ));
    }
    sections.add((
      key: 'support',
      title: 'Tickets de support',
      icon: Icons.support_agent_outlined,
      count:
          (user.activity['support_tickets_count'] as num?)?.toInt() ??
          user.supportTicketsCount,
    ));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.only(left: 4, bottom: 10),
          child: Text(
            'Données métier détaillées',
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
        ),
        ...sections.map(
          (section) => _buildActivitySection(
            provider,
            user,
            section.key,
            section.title,
            section.icon,
            section.count,
          ),
        ),
      ],
    );
  }

  Widget _buildActivitySection(
    AdminUserProvider provider,
    AdminUser user,
    String section,
    String title,
    IconData icon,
    int count,
  ) {
    final key = '${user.id}:$section';

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: AppColors.borderColor),
      ),
      child: ExpansionTile(
        leading: Icon(icon, color: AppColors.primary),
        title: Text(
          title,
          style: const TextStyle(
            fontFamily: 'Poppins',
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
        subtitle: Text(
          '$count élément${count > 1 ? 's' : ''}',
          style: const TextStyle(
            fontFamily: 'Poppins',
            fontSize: 10,
            color: AppColors.textTertiary,
          ),
        ),
        onExpansionChanged: (expanded) {
          if (expanded) provider.loadUserActivity(user.id, section);
        },
        children: [
          Consumer<AdminUserProvider>(
            builder: (context, state, _) {
              final page = state.userActivityPages[key];
              final items = page?['data'] is List
                  ? (page!['data'] as List)
                        .map((item) => Map<String, dynamic>.from(item as Map))
                        .toList()
                  : <Map<String, dynamic>>[];
              final pagination = page?['pagination'] is Map
                  ? Map<String, dynamic>.from(page!['pagination'] as Map)
                  : <String, dynamic>{};
              final isLoading = state.isLoadingUserActivity(user.id, section);
              final error = state.userActivityError(user.id, section);

              if (isLoading && items.isEmpty) {
                return const Padding(
                  padding: EdgeInsets.all(18),
                  child: Center(
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                );
              }
              if (error != null && items.isEmpty) {
                return Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      Text(
                        error,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 10,
                          color: AppColors.error,
                        ),
                      ),
                      TextButton(
                        onPressed: () =>
                            state.loadUserActivity(user.id, section),
                        child: const Text('Réessayer'),
                      ),
                    ],
                  ),
                );
              }
              if (items.isEmpty) {
                return const Padding(
                  padding: EdgeInsets.all(16),
                  child: Text(
                    'Aucun élément à afficher.',
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 10,
                      color: AppColors.textTertiary,
                    ),
                  ),
                );
              }

              return Column(
                children: [
                  ...items.map((item) => _buildActivityItem(section, item)),
                  if (pagination['has_more'] == true)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: TextButton.icon(
                        onPressed: isLoading
                            ? null
                            : () => state.loadUserActivity(
                                user.id,
                                section,
                                loadMore: true,
                              ),
                        icon: isLoading
                            ? const SizedBox(
                                width: 14,
                                height: 14,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.expand_more, size: 18),
                        label: const Text('Charger plus'),
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildActivityItem(String section, Map<String, dynamic> item) {
    final listing = item['listing'] is Map
        ? Map<String, dynamic>.from(item['listing'] as Map)
        : <String, dynamic>{};
    final listingTitle = (listing['title'] ?? 'Logement').toString();
    final status = (item['status'] ?? '').toString();
    final createdAt = (item['created_at'] ?? '').toString();

    String subtitle;
    IconData leading;
    switch (section) {
      case 'visits':
        leading = Icons.event_available_outlined;
        final date =
            (item['scheduled_at'] ?? item['requested_for'] ?? createdAt)
                .toString();
        subtitle =
            '${status.replaceAll('_', ' ')} · ${date.isNotEmpty ? date.substring(0, date.length > 10 ? 10 : date.length) : 'Date indisponible'}';
        break;
      case 'reviews':
        leading = Icons.star_outline;
        subtitle =
            '${item['rating'] ?? 0}/5 · ${status.isEmpty ? 'Statut inconnu' : status} · ${item['reports_count'] ?? 0} signalement(s)';
        break;
      case 'favorites':
        leading = Icons.favorite_outline;
        subtitle =
            [
                  listing['neighborhood'],
                  listing['monthly_rent'] != null
                      ? '${listing['monthly_rent']} ${listing['currency'] ?? ''}'
                      : null,
                  listing['availability_status'],
                ]
                .where((value) => value != null && value.toString().isNotEmpty)
                .join(' · ');
        break;
      default:
        leading = Icons.support_agent_outlined;
        subtitle =
            '${item['ticket_number'] ?? ''} · ${status.replaceAll('_', ' ')} · ${item['priority'] ?? ''}';
    }

    final title = section == 'support'
        ? (item['subject'] ?? 'Ticket de support').toString()
        : listingTitle;

    return ListTile(
      dense: true,
      leading: Icon(leading, size: 18, color: AppColors.textSecondary),
      title: Text(
        title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          fontFamily: 'Poppins',
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: AppColors.textPrimary,
        ),
      ),
      subtitle: Text(
        subtitle,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          fontFamily: 'Poppins',
          fontSize: 9,
          color: AppColors.textTertiary,
        ),
      ),
    );
  }

  // ============================================
  // SECTION : ACTIONS
  // ============================================

  Widget _buildActionsSection(AdminUserProvider provider, AdminUser user) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.only(left: 4, bottom: 10),
          child: Text(
            'Actions de gestion',
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
        ),
        GridView.count(
          crossAxisCount: 2,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: 3.0,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          children: _buildAvailableActions(provider, user),
        ),
      ],
    );
  }

  List<Widget> _buildAvailableActions(
    AdminUserProvider provider,
    AdminUser user,
  ) {
    final actions = <Widget>[];
    final actor = context.watch<AuthProvider>().user;
    final targetIsAdministrative = user.isAdmin || user.isAdminStaff;
    final canManageTarget =
        actor != null && (actor.isAdmin || !targetIsAdministrative);
    final canActivate =
        canManageTarget &&
        (actor.isAdmin || actor.permissions.contains('admin.users.activate'));
    final canDeactivate =
        canManageTarget &&
        (actor.isAdmin || actor.permissions.contains('admin.users.deactivate'));
    final canSuspend =
        canManageTarget &&
        (actor.isAdmin || actor.permissions.contains('admin.users.suspend'));
    final canBan =
        canManageTarget &&
        (actor.isAdmin || actor.permissions.contains('admin.users.ban'));
    final canRestore =
        canManageTarget &&
        (actor.isAdmin || actor.permissions.contains('admin.users.restore'));
    final canDelete =
        canManageTarget &&
        (actor.isAdmin || actor.permissions.contains('admin.users.delete'));

    if (user.isDeleted) {
      if (canRestore) {
        actions.add(
          _buildActionButton(
            label: 'Restaurer',
            icon: Icons.restore,
            color: AppColors.info,
            onTap: provider.isUpdating
                ? null
                : () => _executeAction(provider, 'restore', user),
          ),
        );
      }
      return actions;
    }

    // Activer uniquement un compte désactivé
    if (!user.isDeleted &&
        !user.isBanned &&
        !user.isSuspended &&
        !user.isActive &&
        canActivate) {
      actions.add(
        _buildActionButton(
          label: 'Activer',
          icon: Icons.check_circle_outline_rounded,
          color: AppColors.success,
          onTap: provider.isUpdating
              ? null
              : () => _executeAction(provider, 'activate', user),
        ),
      );
    }

    // Désactiver (si actif)
    if (user.isActive &&
        !user.isBanned &&
        canDeactivate &&
        user.id != actor.id) {
      actions.add(
        _buildActionButton(
          label: 'Désactiver',
          icon: Icons.do_not_disturb_on_outlined,
          color: AppColors.warning,
          onTap: provider.isUpdating
              ? null
              : () => _executeAction(provider, 'deactivate', user),
        ),
      );
    }

    // Suspendre (si actif et non suspendu)
    if (user.isActive &&
        !user.isSuspended &&
        !user.isBanned &&
        canSuspend &&
        user.id != actor.id) {
      actions.add(
        _buildActionButton(
          label: 'Suspendre',
          icon: Icons.pause_circle_outline_rounded,
          color: AppColors.warning,
          onTap: provider.isUpdating
              ? null
              : () => _executeAction(provider, 'suspend', user),
        ),
      );
    }

    // Lever la suspension
    if (user.isSuspended && canSuspend) {
      actions.add(
        _buildActionButton(
          label: 'Lever susp.',
          icon: Icons.play_circle_outline,
          color: AppColors.info,
          onTap: provider.isUpdating
              ? null
              : () => _executeAction(provider, 'unsuspend', user),
        ),
      );
    }

    if (user.isBanned && canBan) {
      actions.add(
        _buildActionButton(
          label: 'Lever le ban',
          icon: Icons.lock_open_outlined,
          color: AppColors.info,
          onTap: provider.isUpdating
              ? null
              : () => _executeAction(provider, 'unban', user),
        ),
      );
    }

    // Changer rôle
    final canManageProfiles =
        actor != null &&
        (actor.isAdmin ||
            actor.permissions.contains('admin.users.manage_roles'));
    if (canManageProfiles && !targetIsAdministrative) {
      actions.add(
        _buildActionButton(
          label: 'Changer rôle',
          icon: Icons.swap_horiz_rounded,
          color: AppColors.info,
          onTap: provider.isUpdating
              ? null
              : () => _showRoleDialog(provider, user),
        ),
      );
    }

    // Bannir (si pas déjà banni)
    if (!user.isBanned && canBan && user.id != actor.id) {
      actions.add(
        _buildActionButton(
          label: 'Bannir',
          icon: Icons.block_rounded,
          color: AppColors.error,
          onTap: provider.isUpdating
              ? null
              : () => _executeAction(provider, 'ban', user),
        ),
      );
    }

    if (canDelete && user.id != actor.id) {
      actions.add(
        _buildActionButton(
          label: 'Supprimer',
          icon: Icons.delete_outline,
          color: AppColors.error,
          onTap: provider.isUpdating
              ? null
              : () => _executeAction(provider, 'delete', user),
        ),
      );
    }

    return actions;
  }

  Widget _buildActionButton({
    required String label,
    required IconData icon,
    required Color color,
    required VoidCallback? onTap,
  }) {
    final enabled = onTap != null;

    return Material(
      color: enabled ? color : AppColors.surfaceAlt,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 17,
                color: enabled ? Colors.white : AppColors.textLight,
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: enabled ? Colors.white : AppColors.textLight,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ============================================
  // ACCORDÉON GÉNÉRIQUE
  // ============================================

  Widget _buildAccordion({
    required String title,
    required IconData icon,
    required Color color,
    required Widget child,
    bool initiallyExpanded = false,
  }) {
    return Theme(
      data: Theme.of(context).copyWith(
        dividerColor: Colors.transparent,
        splashColor: Colors.transparent,
      ),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: ExpansionTile(
            initiallyExpanded: initiallyExpanded,
            tilePadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 4,
            ),
            childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            leading: Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, size: 18, color: color),
            ),
            title: Text(
              title,
              style: const TextStyle(
                fontFamily: 'Poppins',
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
            iconColor: color,
            collapsedIconColor: AppColors.textTertiary,
            children: [child],
          ),
        ),
      ),
    );
  }

  // ============================================
  // EXÉCUTION DES ACTIONS
  // ============================================

  Future<void> _executeAction(
    AdminUserProvider provider,
    String type,
    AdminUser user,
  ) async {
    String? reason;
    int? suspendDays = 7;
    if (type == 'ban' || type == 'suspend') {
      final result = await _requestReasonAndDuration(type, user);
      if (result == null) return;
      reason = result['reason'] as String;
      suspendDays = result['duration_days'] as int?;
    } else {
      final confirmed = await _confirmAction(type, user);
      if (confirmed != true) return;
    }
    if (!mounted) return;

    bool success = false;
    String successMessage = '';
    String errorMessage = '';

    switch (type) {
      case 'activate':
        success = await provider.activateUser(user.id);
        successMessage = 'Utilisateur activé';
        errorMessage = 'Impossible d\'activer';
        break;
      case 'deactivate':
        success = await provider.deactivateUser(user.id);
        successMessage = 'Utilisateur désactivé';
        errorMessage = 'Impossible de désactiver';
        break;
      case 'suspend':
        success = await provider.suspendUser(
          user.id,
          duration: suspendDays == null ? null : Duration(days: suspendDays),
          reason: reason!,
        );
        successMessage = 'Utilisateur suspendu';
        errorMessage = 'Impossible de suspendre';
        break;
      case 'unsuspend':
        success = await provider.unsuspendUser(user.id);
        successMessage = 'Suspension levée';
        errorMessage = 'Impossible de lever la suspension';
        break;
      case 'unban':
        success = await provider.unbanUser(user.id);
        successMessage = 'Bannissement levé';
        errorMessage = 'Impossible de lever le bannissement';
        break;
      case 'ban':
        success = await provider.banUser(user.id, reason: reason!);
        successMessage = 'Utilisateur banni';
        errorMessage = 'Impossible de bannir';
        break;
      case 'delete':
        success = await provider.deleteUser(user.id);
        successMessage = 'Compte supprimé logiquement';
        errorMessage = 'Impossible de supprimer le compte';
        break;
      case 'restore':
        success = await provider.restoreUser(user.id);
        successMessage = 'Compte restauré en état désactivé';
        errorMessage = 'Impossible de restaurer le compte';
        break;
    }

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          success ? successMessage : errorMessage,
          style: const TextStyle(fontFamily: 'Poppins', fontSize: 13),
        ),
        backgroundColor: success ? AppColors.success : AppColors.error,
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.all(20),
        duration: const Duration(seconds: 2),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(12)),
        ),
      ),
    );
  }

  Future<Map<String, Object?>?> _requestReasonAndDuration(
    String type,
    AdminUser user,
  ) async {
    final controller = TextEditingController();
    int? days = 7;
    final result = await showDialog<Map<String, Object?>>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(
            type == 'ban'
                ? 'Bannir ${user.fullName}'
                : 'Suspendre ${user.fullName}',
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (type == 'suspend') ...[
                const Text('Durée de suspension'),
                const SizedBox(height: 6),
                DropdownButtonFormField<int?>(
                  initialValue: days,
                  items: const [1, 7, 30, 90, null]
                      .map(
                        (value) => DropdownMenuItem<int?>(
                          value: value,
                          child: Text(
                            value == null
                                ? 'Sans date de fin'
                                : '$value jour${value > 1 ? 's' : ''}',
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (value) => setDialogState(() => days = value),
                ),
                const SizedBox(height: 12),
              ],
              TextField(
                controller: controller,
                minLines: 2,
                maxLines: 4,
                decoration: const InputDecoration(
                  labelText: 'Motif obligatoire',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Annuler'),
            ),
            FilledButton(
              onPressed: () {
                final reason = controller.text.trim();
                if (reason.length < 5) return;
                Navigator.pop(dialogContext, {
                  'reason': reason,
                  'duration_days': days,
                });
              },
              style: type == 'ban'
                  ? FilledButton.styleFrom(backgroundColor: AppColors.error)
                  : null,
              child: Text(type == 'ban' ? 'Bannir' : 'Suspendre'),
            ),
          ],
        ),
      ),
    );
    controller.dispose();
    return result;
  }

  Future<bool?> _confirmAction(String type, AdminUser user) async {
    String title;
    String message;
    AdminDialogType dialogType;
    String confirmLabel;

    switch (type) {
      case 'activate':
        title = 'Activer cet utilisateur ?';
        message = '${user.fullName} pourra se connecter.';
        dialogType = AdminDialogType.confirm;
        confirmLabel = 'Activer';
        break;
      case 'deactivate':
        title = 'Désactiver cet utilisateur ?';
        message = '${user.fullName} ne pourra plus se connecter.';
        dialogType = AdminDialogType.danger;
        confirmLabel = 'Désactiver';
        break;
      case 'suspend':
        title = 'Suspendre cet utilisateur ?';
        message = '${user.fullName} sera suspendu pour 7 jours.';
        dialogType = AdminDialogType.danger;
        confirmLabel = 'Suspendre';
        break;
      case 'unsuspend':
        title = 'Lever la suspension ?';
        message = '${user.fullName} pourra se reconnecter.';
        dialogType = AdminDialogType.confirm;
        confirmLabel = 'Lever';
        break;
      case 'unban':
        title = 'Lever le bannissement ?';
        message = '${user.fullName} pourra accéder à nouveau à son compte.';
        dialogType = AdminDialogType.confirm;
        confirmLabel = 'Lever le ban';
        break;
      case 'ban':
        title = 'Bannir cet utilisateur ?';
        message =
            '${user.fullName} ne pourra plus accéder à son compte. Action irréversible.';
        dialogType = AdminDialogType.danger;
        confirmLabel = 'Bannir';
        break;
      case 'delete':
        title = 'Supprimer ce compte ?';
        message =
            'Le compte de ${user.fullName} sera supprimé logiquement. Il pourra être restauré par un administrateur autorisé ; ses annonces ne seront pas republiées automatiquement.';
        dialogType = AdminDialogType.danger;
        confirmLabel = 'Supprimer';
        break;
      case 'restore':
        title = 'Restaurer ce compte ?';
        message =
            'Le compte de ${user.fullName} sera restauré en état désactivé. Une activation distincte sera nécessaire pour autoriser sa connexion.';
        dialogType = AdminDialogType.confirm;
        confirmLabel = 'Restaurer';
        break;
      default:
        return false;
    }

    return await AdminConfirmDialog.show(
      context: context,
      title: title,
      message: message,
      type: dialogType,
      confirmLabel: confirmLabel,
    );
  }

  // ============================================
  // DIAlOG : CHANGER LE RÔLE
  // ============================================

  Future<void> _showRoleDialog(
    AdminUserProvider provider,
    AdminUser user,
  ) async {
    final role = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (dialogContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 16),
                    decoration: BoxDecoration(
                      color: AppColors.borderColor,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const Text(
                  'Changer le rôle',
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Profil actuel : ${user.isOwner && user.isTenant
                      ? 'Profil mixte'
                      : user.isOwner
                      ? 'Propriétaire'
                      : 'Locataire'}',
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 12,
                    color: AppColors.textTertiary,
                  ),
                ),
                const SizedBox(height: 16),
                _buildRoleOption(
                  dialogContext,
                  'Locataire',
                  Icons.person_search_outlined,
                  'tenant',
                  user.profileType == 'tenant',
                ),
                const SizedBox(height: 8),
                _buildRoleOption(
                  dialogContext,
                  'Propriétaire',
                  Icons.home_work_outlined,
                  'owner',
                  user.profileType == 'owner',
                ),
              ],
            ),
          ),
        );
      },
    );

    if (role == null || !mounted) return;

    // Convertir en AdminUserRole
    final newRole = AdminUserRole.fromCode(role);

    // Si c'est le même rôle → rien
    if (user.roles.contains(newRole)) return;

    // Exécuter le changement
    final success = await provider.changeUserRole(user.id, newRole);

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          success
              ? 'Rôle changé en ${newRole.displayName}'
              : 'Impossible de changer le rôle',
          style: const TextStyle(fontFamily: 'Poppins', fontSize: 13),
        ),
        backgroundColor: success ? AppColors.success : AppColors.error,
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.all(20),
        duration: const Duration(seconds: 2),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(12)),
        ),
      ),
    );
  }

  Widget _buildRoleOption(
    BuildContext dialogContext,
    String label,
    IconData icon,
    String role,
    bool isSelected,
  ) {
    return Material(
      color: isSelected
          ? AppColors.primary.withValues(alpha: 0.1)
          : AppColors.surfaceAlt,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: () => Navigator.of(dialogContext).pop(role),
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            border: Border.all(
              color: isSelected ? AppColors.primary : Colors.transparent,
              width: 1.5,
            ),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  icon,
                  size: 18,
                  color: isSelected
                      ? AppColors.primary
                      : AppColors.textSecondary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 14,
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                    color: isSelected
                        ? AppColors.primary
                        : AppColors.textPrimary,
                  ),
                ),
              ),
              if (isSelected)
                const Icon(
                  Icons.check_circle,
                  size: 20,
                  color: AppColors.primary,
                )
              else
                const Icon(
                  Icons.arrow_forward_ios_rounded,
                  size: 14,
                  color: AppColors.textTertiary,
                ),
            ],
          ),
        ),
      ),
    );
  }

  // ============================================
  // ÉTATS ALTERNATIFS
  // ============================================

  Widget _buildErrorState(String? message) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(30),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, size: 60, color: AppColors.error),
            const SizedBox(height: 16),
            const Text(
              'Erreur de chargement',
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              message ?? 'Impossible de charger l\'utilisateur.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: 'Poppins',
                fontSize: 13,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: _reload,
              icon: const Icon(Icons.refresh, size: 18),
              label: const Text(
                'RÉESSAYER',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 12,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(30),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.person_off_outlined,
              size: 60,
              color: AppColors.textLight,
            ),
            SizedBox(height: 16),
            Text(
              'Utilisateur introuvable',
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
