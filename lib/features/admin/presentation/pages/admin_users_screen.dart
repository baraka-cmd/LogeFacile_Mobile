// ============================================
// PAGE : AdminUsersScreen (MOBILE SENIOR)
// ============================================
// Écran de gestion des utilisateurs.
// - Statistiques rapides
// - Filtres par rôle
// - Cartes utilisateurs verticales
// - FAB pour créer un utilisateur
// - Pull-to-refresh
// ============================================

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';

// Core
import '../../../../core/constants/app_colors.dart';
import '../../../../routes/app_routes.dart';
import '../../../auth/presentation/providers/auth_provider.dart';

// Entities
import '../../domain/entities/admin_user.dart';

// Providers
import '../providers/admin_user_provider.dart';

// Widgets
import '../widgets/admin_scaffold.dart';
import '../widgets/admin_loading_state.dart';
import '../widgets/admin_error_state.dart';
import '../widgets/admin_empty_state.dart';

class AdminUsersScreen extends StatefulWidget {
  const AdminUsersScreen({super.key});

  @override
  State<AdminUsersScreen> createState() => _AdminUsersScreenState();
}

class _AdminUsersScreenState extends State<AdminUsersScreen> {
  final _searchController = TextEditingController();
  Timer? _searchDebounce;

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadUsers();
    });
  }

  Future<void> _loadUsers() async {
    await context.read<AdminUserProvider>().loadUsers();
  }

  // ============================================
  // BUILD
  // ============================================

  @override
  Widget build(BuildContext context) {
    return AdminScaffold(
      title: 'Utilisateurs',
      subtitle: 'Gérez vos utilisateurs',
      currentRoute: AppRoutes.adminUsers,
      onNavigate: (route) {
        if (route.isNotEmpty) {
          Navigator.of(context).pushNamed(route);
        }
      },
      onNotificationsTap: () {
        Navigator.of(context).pushNamed(AppRoutes.adminNotifications);
      },
      onLogout: () {},
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: _buildContent(),
        floatingActionButton: _buildFAB(),
      ),
    );
  }

  // ============================================
  // FAB — AJOUTER UN UTILISATEUR
  // ============================================

  Widget _buildFAB() {
    final user = context.watch<AuthProvider>().user;
    if (user == null ||
        (!user.isAdmin && !user.permissions.contains('admin.users.create'))) {
      return const SizedBox.shrink();
    }
    return FloatingActionButton.extended(
      onPressed: _navigateToCreate,
      backgroundColor: AppColors.primary,
      foregroundColor: Colors.white,
      elevation: 4,
      icon: const Icon(Icons.person_add_alt_1, size: 20),
      label: const Text(
        'Ajouter',
        style: TextStyle(
          fontFamily: 'Poppins',
          fontSize: 13,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Future<void> _navigateToCreate() async {
    final result = await Navigator.of(
      context,
    ).pushNamed(AppRoutes.adminUserCreate);

    // Rafraîchir la liste si création réussie
    if (result == true && mounted) {
      await _loadUsers();
    }
  }

  // ============================================
  // CONTENU PRINCIPAL
  // ============================================

  Widget _buildContent() {
    return Consumer<AdminUserProvider>(
      builder: (context, provider, child) {
        if (provider.isLoading) {
          return const SingleChildScrollView(
            padding: EdgeInsets.all(20),
            child: AdminLoadingState(type: AdminLoadingType.list, itemCount: 6),
          );
        }

        if (provider.hasError) {
          return SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: AdminErrorState(
              message: provider.errorMessage ?? 'Erreur inconnue',
              onRetry: _loadUsers,
            ),
          );
        }

        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
              child: TextField(
                controller: _searchController,
                textInputAction: TextInputAction.search,
                onChanged: (value) {
                  _searchDebounce?.cancel();
                  _searchDebounce = Timer(const Duration(milliseconds: 350), () {
                    if (mounted) provider.search(value);
                  });
                },
                onSubmitted: (value) {
                  _searchDebounce?.cancel();
                  provider.search(value);
                },
                style: const TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 13,
                  color: AppColors.textPrimary,
                ),
                cursorColor: AppColors.primary,
                decoration: InputDecoration(
                  hintText: 'Nom, email, téléphone ou identifiant',
                  hintStyle: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 12,
                    color: AppColors.textTertiary,
                  ),
                  prefixIcon: const Icon(
                    Icons.search_rounded,
                    color: AppColors.primary,
                  ),
                  suffixIcon: IconButton(
                    onPressed: () {
                      _searchDebounce?.cancel();
                      provider.search(_searchController.text);
                    },
                    tooltip: 'Rechercher',
                    icon: const Icon(
                      Icons.arrow_forward_rounded,
                      color: AppColors.primary,
                    ),
                  ),
                  filled: true,
                  fillColor: Colors.white,
                  contentPadding: const EdgeInsets.symmetric(vertical: 16),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: const BorderSide(color: AppColors.borderColor),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: const BorderSide(color: AppColors.borderColor),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: const BorderSide(
                      color: AppColors.primary,
                      width: 1.4,
                    ),
                  ),
                ),
              ),
            ),

            // Vue d'ensemble et répartition des rôles.
            _buildCompactStats(provider),

            Padding(
              padding: const EdgeInsets.only(top: 2, bottom: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 20),
                    child: Text(
                      'Type de profil',
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  _buildRoleFilters(provider),
                  const SizedBox(height: 8),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 20),
                    child: Text(
                      'Statut du compte',
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  _buildStatusFilters(provider),
                  const SizedBox(height: 8),
                  _buildAttentionFilter(provider),
                ],
              ),
            ),

            // Liste des utilisateurs
            Expanded(
              child: provider.isEmpty
                  ? AdminEmptyState(
                      icon: Icons.people_outline,
                      title: 'Aucun utilisateur',
                      message: 'Cliquez sur "Ajouter" pour créer le premier.',
                    )
                  : RefreshIndicator(
                      onRefresh: _loadUsers,
                      color: AppColors.primary,
                      child: ListView.builder(
                        padding: const EdgeInsets.fromLTRB(20, 8, 20, 104),
                        physics: const AlwaysScrollableScrollPhysics(),
                        itemCount:
                            provider.users.length + (provider.hasMore ? 1 : 0),
                        itemBuilder: (context, index) {
                          // Loader en bas si hasMore
                          if (index == provider.users.length) {
                            return _buildLoadMoreIndicator(provider);
                          }
                          final user = provider.users[index];
                          return _buildUserCard(user, provider);
                        },
                      ),
                    ),
            ),
          ],
        );
      },
    );
  }

  // ============================================
  // STATS RAPIDES
  // ============================================

  Widget _buildCompactStats(AdminUserProvider provider) {
    final metrics = <({String label, int value, Color color})>[
      (
        label: 'Admins',
        value: provider.roleCounts['admin'] ?? 0,
        color: const Color(0xFF8B5CF6),
      ),
      (
        label: 'Personnel',
        value: provider.roleCounts['admin_staff'] ?? 0,
        color: AppColors.info,
      ),
      (
        label: 'Propriétaires',
        value: provider.roleCounts['owner'] ?? 0,
        color: AppColors.warning,
      ),
      (
        label: 'Locataires',
        value: provider.roleCounts['tenant'] ?? 0,
        color: AppColors.success,
      ),
    ];
    final roleTotal = metrics.fold<int>(
      0,
      (total, metric) => total + metric.value,
    );

    return Container(
      margin: const EdgeInsets.fromLTRB(20, 0, 20, 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.borderColor),
        boxShadow: AppColors.cardShadow,
      ),
      child: Column(
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Effectifs par rôle',
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: AppColors.primarySoft,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '${provider.totalUsers} utilisateurs',
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: metrics
                .map(
                  (metric) => _buildCompactStat(
                    label: metric.label,
                    value: metric.value,
                    color: metric.color,
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(5),
            child: SizedBox(
              height: 8,
              child: roleTotal == 0
                  ? const ColoredBox(color: AppColors.surfaceAlt)
                  : Row(
                      children: metrics
                          .where((metric) => metric.value > 0)
                          .map(
                            (metric) => Expanded(
                              flex: metric.value,
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 320),
                                color: metric.color,
                              ),
                            ),
                          )
                          .toList(),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCompactStat({
    required String label,
    required int value,
    required Color color,
  }) {
    return Expanded(
      child: Column(
        children: [
          Text(
            '$value',
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          const SizedBox(height: 3),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              ),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  label,
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 9,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textSecondary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ============================================
  // FILTRES PAR RÔLE
  // ============================================

  Widget _buildRoleFilters(AdminUserProvider provider) {
    const profiles = [
      ('Tous les profils', null),
      ('Locataires', 'tenant'),
      ('Propriétaires', 'owner'),
    ];

    return SizedBox(
      height: 40,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        itemCount: profiles.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final profileType = profiles[index].$2;
          final selected = provider.filterProfileType == profileType;
          return ChoiceChip(
            label: Text(profiles[index].$1),
            selected: selected,
            showCheckmark: false,
            onSelected: (_) => provider.filterByProfileType(profileType),
            selectedColor: AppColors.primary.withValues(alpha: 0.1),
            backgroundColor: AppColors.background,
            side: BorderSide(
              color: selected
                  ? AppColors.primary.withValues(alpha: 0.3)
                  : AppColors.borderColor,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(13),
            ),
            labelStyle: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: selected ? AppColors.primary : AppColors.textSecondary,
            ),
            visualDensity: VisualDensity.compact,
            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
          );
        },
      ),
    );
  }

  Widget _buildStatusFilters(AdminUserProvider provider) {
    const statuses = [
      ('Tous états', null),
      ('Actifs', AdminUserStatus.active),
      ('Désactivés', AdminUserStatus.inactive),
      ('Suspendus', AdminUserStatus.suspended),
      ('Bannis', AdminUserStatus.banned),
    ];
    return SizedBox(
      height: 36,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        itemCount: statuses.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final status = statuses[index].$2;
          final selected = provider.filterStatus == status;
          return ChoiceChip(
            label: Text(statuses[index].$1),
            selected: selected,
            showCheckmark: false,
            onSelected: (_) => provider.filterByStatus(status),
            selectedColor: AppColors.primary.withValues(alpha: 0.1),
            backgroundColor: AppColors.background,
            side: BorderSide(
              color: selected
                  ? AppColors.primary.withValues(alpha: 0.3)
                  : AppColors.borderColor,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(13),
            ),
            labelStyle: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: selected ? AppColors.primary : AppColors.textSecondary,
            ),
            visualDensity: VisualDensity.compact,
            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
          );
        },
      ),
    );
  }

  Widget _buildAttentionFilter(AdminUserProvider provider) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Align(
        alignment: Alignment.centerLeft,
        child: FilterChip(
          label: const Text('Nécessite une intervention'),
          selected: provider.needsAttentionOnly,
          onSelected: provider.filterNeedsAttention,
          showCheckmark: true,
          selectedColor: AppColors.warningLight,
          backgroundColor: AppColors.background,
          side: BorderSide(
            color: provider.needsAttentionOnly
                ? AppColors.warning
                : AppColors.borderColor,
          ),
          labelStyle: TextStyle(
            fontFamily: 'Poppins',
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: provider.needsAttentionOnly
                ? AppColors.warningDark
                : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }

  // ============================================
  // CARTE UTILISATEUR
  // ============================================

  Widget _buildUserCard(AdminUser user, AdminUserProvider provider) {
    final authUser = context.watch<AuthProvider>().user;
    final canBan =
        authUser != null &&
        (authUser.isAdmin || authUser.permissions.contains('admin.users.ban'));
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => _navigateToDetail(user),
        borderRadius: BorderRadius.circular(20),
        child: Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.background,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.borderColor),
            boxShadow: AppColors.cardShadow,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  _buildAvatar(user),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                user.fullName,
                                style: const TextStyle(
                                  fontFamily: 'Poppins',
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textPrimary,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            if (user.isVerified)
                              const Tooltip(
                                message: 'Adresse e-mail vérifiée',
                                child: Padding(
                                  padding: EdgeInsets.only(left: 5),
                                  child: Icon(
                                    Icons.verified_rounded,
                                    size: 16,
                                    color: AppColors.success,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        if (user.email.isNotEmpty)
                          Row(
                            children: [
                              const Icon(
                                Icons.mail_outline_rounded,
                                size: 13,
                                color: AppColors.textTertiary,
                              ),
                              const SizedBox(width: 5),
                              Expanded(
                                child: Text(
                                  user.email,
                                  style: const TextStyle(
                                    fontFamily: 'Poppins',
                                    fontSize: 11,
                                    color: AppColors.textSecondary,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        if (user.phone?.isNotEmpty == true) ...[
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              const Icon(
                                Icons.phone_outlined,
                                size: 13,
                                color: AppColors.textTertiary,
                              ),
                              const SizedBox(width: 5),
                              Expanded(
                                child: Text(
                                  user.phone!,
                                  style: const TextStyle(
                                    fontFamily: 'Poppins',
                                    fontSize: 11,
                                    color: AppColors.textSecondary,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 14),

              Wrap(
                spacing: 7,
                runSpacing: 7,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  _buildRoleBadge(user.roles),
                  _buildStatusBadge(user),
                  if (user.profileType == 'owner')
                    _buildUserMetricBadge(
                      icon: Icons.home_work_outlined,
                      label: '${user.listingsCount} annonces',
                      color: AppColors.warningDark,
                      backgroundColor: AppColors.warningLight,
                    ),
                  if (user.profileType == 'tenant')
                    _buildUserMetricBadge(
                      icon: Icons.favorite_outline,
                      label: '${user.listingFavoritesCount} favoris',
                      color: AppColors.successDark,
                      backgroundColor: AppColors.successLight,
                    ),
                ],
              ),

              const SizedBox(height: 14),
              Divider(
                height: 1,
                color: AppColors.borderColor.withValues(alpha: 0.8),
              ),
              const SizedBox(height: 12),

              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Inscrit le ${user.createdAtFormatted}',
                      style: const TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 10,
                        color: AppColors.textTertiary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  _buildActionButton(
                    label: 'Voir',
                    icon: Icons.arrow_forward_rounded,
                    color: AppColors.primary,
                    onTap: () => _navigateToDetail(user),
                  ),
                  if (canBan) ...[
                    const SizedBox(width: 8),
                    _buildActionButton(
                      label: user.isBanned ? 'Lever le ban' : 'Bannir',
                      icon: user.isBanned
                          ? Icons.lock_open_rounded
                          : Icons.block_rounded,
                      color: user.isBanned ? AppColors.info : AppColors.error,
                      onTap: user.isBanned
                          ? () => _confirmUnbanUser(provider, user)
                          : () => _confirmBanUser(provider, user),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ============================================
  // AVATAR (avec support URL)
  // ============================================

  Widget _buildAvatar(AdminUser user) {
    final hasAvatar = user.avatar != null && user.avatar!.isNotEmpty;

    return Container(
      width: 54,
      height: 54,
      decoration: BoxDecoration(
        gradient: AppColors.primaryGradient,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 2),
        boxShadow: AppColors.softShadow,
      ),
      clipBehavior: Clip.antiAlias,
      child: hasAvatar
          ? CachedNetworkImage(
              imageUrl: user.avatar!,
              fit: BoxFit.cover,
              placeholder: (_, _) => _buildInitials(user),
              errorWidget: (_, _, _) => _buildInitials(user),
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
          fontSize: 18,
          fontWeight: FontWeight.w600,
          color: Colors.white,
        ),
      ),
    );
  }

  // ============================================
  // BOUTON D'ACTION
  // ============================================

  Widget _buildActionButton({
    required String label,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withValues(alpha: 0.18)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: color),
            const SizedBox(width: 5),
            Text(
              label,
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ============================================
  // BADGES
  // ============================================

  Widget _buildRoleBadge(List<AdminUserRole> roles) {
    String label = 'Client';
    Color color = AppColors.successDark;
    Color bgColor = AppColors.successLight;

    if (roles.isNotEmpty) {
      final orderedRoles = [
        AdminUserRole.admin,
        AdminUserRole.adminStaff,
        AdminUserRole.owner,
        AdminUserRole.tenant,
        AdminUserRole.seller,
        AdminUserRole.deliveryDriver,
        AdminUserRole.client,
      ];
      final role = orderedRoles.firstWhere(
        roles.contains,
        orElse: () => roles.first,
      );
      label = roles.map((item) => item.displayName).join(' · ');
      if (role == AdminUserRole.admin || role == AdminUserRole.adminStaff) {
        color = const Color(0xFF6B21A8);
        bgColor = const Color(0xFFF3E8FF);
      } else if (role == AdminUserRole.owner) {
        color = AppColors.warningDark;
        bgColor = AppColors.warningLight;
      } else if (role == AdminUserRole.tenant) {
        color = AppColors.successDark;
        bgColor = AppColors.successLight;
      } else if (role == AdminUserRole.seller) {
        color = AppColors.warningDark;
        bgColor = AppColors.warningLight;
      } else if (role == AdminUserRole.deliveryDriver) {
        color = AppColors.infoDark;
        bgColor = AppColors.infoLight;
      }
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.12)),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontFamily: 'Poppins',
          fontSize: 10,
          fontWeight: FontWeight.w600,
          color: color,
        ),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }

  Widget _buildStatusBadge(AdminUser user) {
    Color bgColor;
    Color textColor;
    String label;

    if (user.isBanned) {
      bgColor = AppColors.errorLight;
      textColor = AppColors.errorDark;
      label = 'Banni';
    } else if (user.isSuspended) {
      bgColor = AppColors.warningLight;
      textColor = AppColors.warningDark;
      label = 'Suspendu';
    } else if (!user.isActive) {
      bgColor = AppColors.statusInactiveBg;
      textColor = AppColors.statusInactiveText;
      label = 'Inactif';
    } else {
      bgColor = AppColors.successLight;
      textColor = AppColors.successDark;
      label = 'Actif';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: textColor.withValues(alpha: 0.12)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: textColor, shape: BoxShape.circle),
          ),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: textColor,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _buildUserMetricBadge({
    required IconData icon,
    required String label,
    required Color color,
    required Color backgroundColor,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: color),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  // ============================================
  // LOAD MORE INDICATOR
  // ============================================

  Widget _buildLoadMoreIndicator(AdminUserProvider provider) {
    // Déclencher le chargement si pas déjà en cours
    if (!provider.isLoadingMore) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        provider.loadMoreUsers();
      });
    }

    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 20),
      child: Center(
        child: SizedBox(
          width: 24,
          height: 24,
          child: CircularProgressIndicator(
            strokeWidth: 2.5,
            color: AppColors.primary,
          ),
        ),
      ),
    );
  }

  // ============================================
  // NAVIGATION ET ACTIONS
  // ============================================

  void _navigateToDetail(AdminUser user) {
    Navigator.of(
      context,
    ).pushNamed(AppRoutes.adminUserDetail, arguments: {'user_id': user.id});
  }

  Future<void> _confirmBanUser(
    AdminUserProvider provider,
    AdminUser user,
  ) async {
    final userAuth = context.read<AuthProvider>().user;
    if (userAuth == null ||
        (!userAuth.isAdmin &&
            !userAuth.permissions.contains('admin.users.ban'))) {
      return;
    }
    if (user.isBanned) return;

    final reason = await _askBanReason(user.fullName);
    if (reason != null && mounted) {
      final success = await provider.banUser(user.id, reason: reason);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            success
                ? 'Utilisateur banni avec succès'
                : 'Impossible de bannir l\'utilisateur',
            style: const TextStyle(fontFamily: 'Poppins', fontSize: 13),
          ),
          backgroundColor: success ? AppColors.success : AppColors.error,
          behavior: SnackBarBehavior.floating,
          margin: const EdgeInsets.all(20),
          duration: const Duration(seconds: 2),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      );
    }
  }

  Future<void> _confirmUnbanUser(
    AdminUserProvider provider,
    AdminUser user,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Lever le bannissement ?'),
        content: Text(
          '${user.fullName} pourra accéder à nouveau à son compte.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Lever le ban'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final success = await provider.unbanUser(user.id);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          success
              ? 'Bannissement levé'
              : provider.errorMessage ?? 'Impossible de lever le bannissement',
        ),
        backgroundColor: success ? AppColors.success : AppColors.error,
      ),
    );
  }

  Future<String?> _askBanReason(String name) async {
    final controller = TextEditingController();
    final reason = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Bannir cet utilisateur ?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('$name ne pourra plus accéder à son compte.'),
            const SizedBox(height: 12),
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
              final value = controller.text.trim();
              if (value.length < 5) return;
              Navigator.pop(dialogContext, value);
            },
            style: FilledButton.styleFrom(backgroundColor: AppColors.error),
            child: const Text('Bannir'),
          ),
        ],
      ),
    );
    controller.dispose();
    return reason;
  }
}
