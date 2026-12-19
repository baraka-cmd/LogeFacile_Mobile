// ============================================
// PAGE : AdminBannersScreen
// ============================================
// Écran de gestion des bannières - Design mobile.
// Cartes verticales pleine largeur avec image.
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

// Providers (autres features - bannière existante)
import '../../../home/presentation/providers/banner_provider.dart';

// Widgets (même feature admin)
import '../widgets/admin_scaffold.dart';
import '../widgets/admin_loading_state.dart';
import '../widgets/admin_error_state.dart';
import '../widgets/admin_empty_state.dart';
import '../widgets/admin_confirm_dialog.dart';

// ============================================
// PAGE PRINCIPALE
// ============================================

/// Écran de gestion des bannières mobile.
///
/// Affiche :
/// - Les bannières en cartes verticales pleine largeur
/// - Image + titre + badges + actions
class AdminBannersScreen extends StatefulWidget {
  const AdminBannersScreen({super.key});

  @override
  State<AdminBannersScreen> createState() => _AdminBannersScreenState();
}

// ============================================
// STATE
// ============================================

class _AdminBannersScreenState extends State<AdminBannersScreen> {
  String _positionFilter = 'any';
  String _audienceFilter = 'any';
  String _statusFilter = 'any';

  void _applyFilters(BannerProvider provider) {
    provider.loadAdminBanners(
      position: _positionFilter == 'any' ? null : _positionFilter,
      audience: _audienceFilter == 'any' ? null : _audienceFilter,
      status: _statusFilter == 'any' ? null : _statusFilter,
    );
  }

  // ============================================
  // INIT
  // ============================================

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _applyFilters(context.read<BannerProvider>());
    });
  }

  // ============================================
  // BUILD
  // ============================================

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    final canManage = user?.isAdmin == true ||
        user?.permissions.contains('admin.banners.manage') == true;
    return AdminScaffold(
      title: 'Bannières',
      subtitle: 'Gérez vos bannières',
      currentRoute: AppRoutes.adminBanners,
      onNavigate: (route) {
        if (route.isNotEmpty) {
          Navigator.of(context).pushNamed(route);
        }
      },
      onNotificationsTap: () {
        Navigator.of(context).pushNamed(AppRoutes.adminNotifications);
      },
      floatingActionButton: canManage
          ? FloatingActionButton(
              onPressed: () => _navigateToCreate(),
              backgroundColor: AppColors.warning,
              child: const Icon(Icons.add, color: Colors.white),
            )
          : null,
      child: _buildContent(canManage),
    );
  }

  // ============================================
  // CONTENU PRINCIPAL
  // ============================================

  Widget _buildContent(bool canManage) {
    return Consumer<BannerProvider>(
      builder: (context, provider, child) {
        if (provider.isLoading) {
          return const SingleChildScrollView(
            padding: EdgeInsets.all(16),
            child: AdminLoadingState(type: AdminLoadingType.list, itemCount: 5),
          );
        }

        if (provider.hasError) {
          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: AdminErrorState(
              message: provider.errorMessage ?? 'Erreur inconnue',
              onRetry: () => _applyFilters(provider),
            ),
          );
        }

        return Column(
          children: [
            // ============================================
            // COMPTEUR
            // ============================================
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              color: AppColors.surface,
              child: Row(
                children: [
                  const Icon(
                    Icons.image_outlined,
                    size: 16,
                    color: AppColors.textTertiary,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    '${provider.banners.length}/${provider.adminTotal} bannières',
                    style: const TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textTertiary,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 10),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  SizedBox(
                    width: 155,
                    child: DropdownButtonFormField<String>(
                      value: _positionFilter,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Emplacement',
                        isDense: true,
                        border: OutlineInputBorder(),
                      ),
                      items: const [
                        DropdownMenuItem(value: 'any', child: Text('Tous')),
                        DropdownMenuItem(value: 'home_top', child: Text('Accueil — haut')),
                        DropdownMenuItem(value: 'home_middle', child: Text('Accueil — milieu')),
                        DropdownMenuItem(value: 'home_bottom', child: Text('Accueil — bas')),
                      ],
                      onChanged: (value) {
                        if (value == null) return;
                        setState(() => _positionFilter = value);
                        _applyFilters(context.read<BannerProvider>());
                      },
                    ),
                  ),
                  SizedBox(
                    width: 155,
                    child: DropdownButtonFormField<String>(
                      value: _audienceFilter,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Audience',
                        isDense: true,
                        border: OutlineInputBorder(),
                      ),
                      items: const [
                        DropdownMenuItem(value: 'any', child: Text('Toutes')),
                        DropdownMenuItem(value: 'all', child: Text('Tous les comptes')),
                        DropdownMenuItem(value: 'tenant', child: Text('Locataires')),
                        DropdownMenuItem(value: 'owner', child: Text('Propriétaires')),
                      ],
                      onChanged: (value) {
                        if (value == null) return;
                        setState(() => _audienceFilter = value);
                        _applyFilters(context.read<BannerProvider>());
                      },
                    ),
                  ),
                  SizedBox(
                    width: 155,
                    child: DropdownButtonFormField<String>(
                      value: _statusFilter,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Statut',
                        isDense: true,
                        border: OutlineInputBorder(),
                      ),
                      items: const [
                        DropdownMenuItem(value: 'any', child: Text('Tous')),
                        DropdownMenuItem(value: 'active', child: Text('Publiées')),
                        DropdownMenuItem(value: 'scheduled', child: Text('Planifiées')),
                        DropdownMenuItem(value: 'expired', child: Text('Expirées')),
                        DropdownMenuItem(value: 'inactive', child: Text('Désactivées')),
                      ],
                      onChanged: (value) {
                        if (value == null) return;
                        setState(() => _statusFilter = value);
                        _applyFilters(context.read<BannerProvider>());
                      },
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),

            // ============================================
            // LISTE DES BANNIÈRES EN CARTES
            // ============================================
            Expanded(
              child: provider.banners.isEmpty
                  ? AdminEmptyState(
                      icon: Icons.image_outlined,
                      title: 'Aucune bannière',
                      message: 'Ajoutez votre première bannière.',
                      actionLabel: canManage ? 'Nouvelle bannière' : null,
                      onAction: canManage ? () => _navigateToCreate() : null,
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: provider.banners.length +
                          (provider.hasMoreAdminBanners ? 1 : 0),
                      itemBuilder: (context, index) {
                        if (index >= provider.banners.length) {
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 20),
                            child: OutlinedButton.icon(
                              onPressed: provider.isLoadingMoreAdminBanners
                                  ? null
                                  : provider.loadMoreAdminBanners,
                              icon: provider.isLoadingMoreAdminBanners
                                  ? const SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(strokeWidth: 2),
                                    )
                                  : const Icon(Icons.expand_more),
                              label: Text(
                                provider.isLoadingMoreAdminBanners
                                    ? 'Chargement...'
                                    : 'Charger plus',
                              ),
                            ),
                          );
                        }
                        final banner = provider.banners[index];
                        return _buildBannerCard(banner, canManage);
                      },
                    ),
            ),
          ],
        );
      },
    );
  }

  // ============================================
  // CARTE BANNIÈRE (PLEINE LARGEUR)
  // ============================================

  Widget _buildBannerCard(dynamic banner, bool canManage) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        boxShadow: AppColors.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ============================================
          // IMAGE DE LA BANNIÈRE (150px de hauteur)
          // ============================================
          Container(
            height: 150,
            width: double.infinity,
            decoration: BoxDecoration(color: AppColors.surfaceAlt),
            child: Semantics(
              image: true,
              label: (banner.altText?.trim().isNotEmpty ?? false)
                  ? banner.altText
                  : banner.title,
              child: banner.imageUrl != null
                  ? Image.network(
                      banner.imageUrl,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) {
                        return _buildImagePlaceholder();
                      },
                    )
                  : _buildImagePlaceholder(),
            ),
          ),

          // ============================================
          // CONTENU DE LA CARTE
          // ============================================
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ============================================
                // LIGNE 1 : Titre + Statut
                // ============================================
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        banner.title ?? 'Bannière',
                        style: const TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    _buildStatusBadge(banner),
                  ],
                ),

                const SizedBox(height: 8),

                // ============================================
                // LIGNE 2 : Position + Modifier
                // ============================================
                Row(
                  children: [
                    _buildPositionBadge(banner.position),
                    const Spacer(),
                    if (canManage)
                      IconButton(
                        onPressed: () => _navigateToEdit(banner),
                        icon: const Icon(
                          Icons.edit_outlined,
                          size: 16,
                          color: AppColors.info,
                        ),
                        tooltip: 'Modifier',
                        visualDensity: VisualDensity.compact,
                      ),
                  ],
                ),

                const SizedBox(height: 8),

                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    _buildAudienceBadge(banner.audience),
                    Text(
                      'Priorité ${banner.sortOrder}',
                      style: const TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 10,
                        color: AppColors.textTertiary,
                      ),
                    ),
                    Text(
                      _formatPeriod(banner.startDate, banner.endDate),
                      style: const TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 10,
                        color: AppColors.textTertiary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),

                // Séparateur
                Container(height: 1, color: AppColors.borderColor),

                const SizedBox(height: 8),

                // ============================================
                // LIGNE 3 : Actions
                // ============================================
                if (canManage)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      _buildActionButton(
                        label: 'Supprimer',
                        icon: Icons.delete_outline,
                        color: AppColors.error,
                        onTap: () => _confirmDelete(banner),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Placeholder d'image.
  Widget _buildImagePlaceholder() {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.image_outlined, size: 40, color: AppColors.textLight),
          SizedBox(height: 6),
          Text(
            'Aucune image',
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 11,
              fontWeight: FontWeight.w400,
              color: AppColors.textLight,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAudienceBadge(String audience) {
    final label = switch (audience) {
      'tenant' => 'Locataires',
      'owner' => 'Propriétaires',
      _ => 'Tous les comptes',
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: AppColors.infoLight,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: const TextStyle(
          fontFamily: 'Poppins',
          fontSize: 10,
          fontWeight: FontWeight.w600,
          color: AppColors.infoDark,
        ),
      ),
    );
  }

  String _formatPeriod(DateTime? start, DateTime? end) {
    String date(DateTime value) => value.toLocal().toIso8601String().split('T').first;
    if (start == null && end == null) return 'Sans période définie';
    if (start != null && end != null) return '${date(start)} → ${date(end)}';
    if (start != null) return 'Dès ${date(start)}';
    return 'Jusqu’au ${date(end!)}';
  }

  /// Badge de position.
  Widget _buildPositionBadge(String? position) {
    Color color;
    Color bgColor;
    String label;

    switch (position) {
      case 'home_top':
        color = AppColors.infoDark;
        bgColor = AppColors.infoLight;
        label = 'Haut';
        break;
      case 'home_middle':
        color = AppColors.warningDark;
        bgColor = AppColors.warningLight;
        label = 'Milieu';
        break;
      case 'home_bottom':
        color = AppColors.successDark;
        bgColor = AppColors.successLight;
        label = 'Bas';
        break;
      default:
        color = AppColors.textTertiary;
        bgColor = AppColors.surfaceAlt;
        label = position ?? 'Position';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(999),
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

  /// Badge de statut.
  Widget _buildStatusBadge(dynamic banner) {
    final today = DateTime.now();
    final todayDate = DateTime(today.year, today.month, today.day);
    final start = banner.startDate as DateTime?;
    final end = banner.endDate as DateTime?;
    final startDate = start == null
        ? null
        : DateTime(start.year, start.month, start.day);
    final endDate = end == null ? null : DateTime(end.year, end.month, end.day);

    final String label;
    final Color background;
    final Color foreground;
    if (banner.isActive != true) {
      label = 'Brouillon / désactivée';
      background = AppColors.statusInactiveBg;
      foreground = AppColors.statusInactiveText;
    } else if (startDate != null && todayDate.isBefore(startDate)) {
      label = 'Planifiée';
      background = AppColors.infoLight;
      foreground = AppColors.infoDark;
    } else if (endDate != null && todayDate.isAfter(endDate)) {
      label = 'Expirée';
      background = AppColors.warningLight;
      foreground = AppColors.warningDark;
    } else {
      label = 'Publiée';
      background = AppColors.successLight;
      foreground = AppColors.successDark;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontFamily: 'Poppins',
          fontSize: 10,
          fontWeight: FontWeight.w600,
          color: foreground,
        ),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }

  /// Petit bouton d'action.
  Widget _buildActionButton({
    required String label,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(6),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 12, color: color),
            const SizedBox(width: 4),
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
      ),
    );
  }

  // ============================================
  // NAVIGATION ET ACTIONS
  // ============================================

  void _navigateToCreate() {
    Navigator.of(context).pushNamed(AppRoutes.adminBannerForm);
  }

  void _navigateToEdit(dynamic banner) {
    Navigator.of(
      context,
    ).pushNamed(AppRoutes.adminBannerForm, arguments: {'banner_id': banner.id});
  }

  Future<void> _confirmDelete(dynamic banner) async {
    final bannerProvider = context.read<BannerProvider>();
    final result = await AdminConfirmDialog.show(
      context: context,
      title: 'Supprimer cette bannière ?',
      message: 'Cette bannière sera définitivement supprimée.',
      type: AdminDialogType.danger,
      confirmLabel: 'Supprimer',
    );

    if (result == true) {
      await bannerProvider.deleteBanner(banner.id);
    }
  }
}
