// ============================================
// WIDGET : AdminDrawer
// ============================================
// Menu latéral (Drawer) du backoffice admin mobile.
// Design moderne avec en-tête profil et sections.
//
// Structure :
// - En-tête avec avatar et infos admin
// - Sections de navigation
// - Liens avec icônes
// - Déconnexion en bas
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
// MODÈLE D'ÉLÉMENT DE MENU
// ============================================

/// Élément du menu du drawer
class AdminDrawerItem {
  final String label;
  final IconData icon;
  final String route;
  final Color? color;

  const AdminDrawerItem({
    required this.label,
    required this.icon,
    required this.route,
    this.color,
  });
}

// ============================================
// WIDGET PRINCIPAL
// ============================================

/// Drawer de navigation de l'administration mobile.
///
/// Affiche :
/// - Le profil de l'administrateur
/// - Les sections de navigation
/// - Le bouton de déconnexion
class AdminDrawer extends StatefulWidget {
  // ============================================
  // PROPRIÉTÉS
  // ============================================

  /// Route actuellement active
  final String currentRoute;

  /// Nom de l'administrateur
  final String adminName;

  /// Email de l'administrateur
  final String adminEmail;

  /// Avatar de l'administrateur
  final String? adminAvatar;

  /// Callback quand un lien est sélectionné
  final ValueChanged<String>? onNavigate;

  /// Callback pour la déconnexion
  final VoidCallback? onLogout;

  // ============================================
  // CONSTRUCTEUR
  // ============================================

  const AdminDrawer({
    super.key,
    required this.currentRoute,
    this.adminName = 'Admin',
    this.adminEmail = 'admin@shoppro.com',
    this.adminAvatar,
    this.onNavigate,
    this.onLogout,
  });

  @override
  State<AdminDrawer> createState() => _AdminDrawerState();

  // ============================================
  // SECTIONS DU MENU
  // ============================================

  static final List<Map<String, dynamic>> _sections = [
    {
      'title': 'Navigation',
      'items': [
        AdminDrawerItem(
          label: 'Dashboard',
          icon: Icons.dashboard_outlined,
          route: AppRoutes.adminDashboard,
        ),
        AdminDrawerItem(
          label: 'Statistiques',
          icon: Icons.bar_chart_outlined,
          route: AppRoutes.adminStats,
        ),
      ],
    },
    {
      'title': 'Catalogue',
      'items': [
        AdminDrawerItem(
          label: 'Rapport des ventes',
          icon: Icons.analytics_outlined,
          route: AppRoutes.adminSalesReport,
        ),
        AdminDrawerItem(
          label: 'Rapports marketplace',
          icon: Icons.query_stats_outlined,
          route: AppRoutes.adminMarketplaceReports,
        ),
        AdminDrawerItem(
          label: 'Produits',
          icon: Icons.inventory_2_outlined,
          route: AppRoutes.adminProducts,
        ),
        AdminDrawerItem(
          label: 'Catégories',
          icon: Icons.category_outlined,
          route: AppRoutes.adminCategories,
        ),
        AdminDrawerItem(
          label: 'Marques',
          icon: Icons.storefront_outlined,
          route: AppRoutes.adminBrands,
        ),
        AdminDrawerItem(
          label: 'Stocks',
          icon: Icons.warehouse_outlined,
          route: AppRoutes.adminStocks,
        ),
      ],
    },
    {
      'title': 'Gestion',
      'items': [
        AdminDrawerItem(
          label: 'Vendeurs et boutiques',
          icon: Icons.store_mall_directory_outlined,
          route: AppRoutes.adminSellers,
        ),
        AdminDrawerItem(
          label: 'Vérifications KYC',
          icon: Icons.verified_user_outlined,
          route: AppRoutes.adminKyc,
        ),
        AdminDrawerItem(
          label: 'Commandes',
          icon: Icons.receipt_long_outlined,
          route: AppRoutes.adminOrders,
        ),
        AdminDrawerItem(
          label: 'Utilisateurs',
          icon: Icons.people_outline,
          route: AppRoutes.adminUsers,
        ),
        AdminDrawerItem(
          label: 'Promotions',
          icon: Icons.local_offer_outlined,
          route: AppRoutes.adminPromotions,
        ),
      ],
    },
    {
      'title': 'Gestion immobilière',
      'items': [
        AdminDrawerItem(
          label: 'Visites',
          icon: Icons.event_note_outlined,
          route: AppRoutes.adminVisits,
        ),
        AdminDrawerItem(
          label: 'Contestations de visites',
          icon: Icons.report_problem_outlined,
          route: AppRoutes.adminVisitDisputes,
        ),
        AdminDrawerItem(
          label: 'Avis des logements',
          icon: Icons.star_outline,
          route: AppRoutes.adminListingReviews,
        ),
        AdminDrawerItem(
          label: 'Signalements d’avis',
          icon: Icons.flag_outlined,
          route: AppRoutes.adminListingReviewReports,
        ),
      ],
    },
    {
      'title': 'Contenu',
      'items': [
        AdminDrawerItem(
          label: 'FAQ & assistance',
          icon: Icons.help_outline,
          route: AppRoutes.adminFaq,
        ),
        AdminDrawerItem(
          label: 'Bannières',
          icon: Icons.image_outlined,
          route: AppRoutes.adminBanners,
        ),
      ],
    },
    {
      'title': 'Système',
      'items': [
        AdminDrawerItem(
          label: 'Droits du personnel',
          icon: Icons.admin_panel_settings_outlined,
          route: AppRoutes.adminAccess,
        ),
        AdminDrawerItem(
          label: 'Paramètres',
          icon: Icons.settings_outlined,
          route: AppRoutes.adminSettings,
        ),
        AdminDrawerItem(
          label: 'Notifications',
          icon: Icons.notifications_outlined,
          route: AppRoutes.adminNotifications,
        ),
        AdminDrawerItem(
          label: 'Campagnes de notifications',
          icon: Icons.campaign_outlined,
          route: AppRoutes.adminNotificationCampaigns,
        ),
        AdminDrawerItem(
          label: 'Centre d’audit',
          icon: Icons.history,
          route: AppRoutes.adminAudit,
        ),
        AdminDrawerItem(
          label: 'Documents légaux',
          icon: Icons.gavel_outlined,
          route: AppRoutes.adminLegal,
        ),
      ],
    },
  ];
}

class _AdminDrawerState extends State<AdminDrawer> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  // ============================================
  // SECTIONS DU MENU
  // ============================================

  // ============================================
  // BUILD
  // ============================================

  @override
  Widget build(BuildContext context) {
    final sections = _filterSections(_visibleSections(context));
    final itemCount = sections.fold<int>(
      0,
      (total, section) => total + (section['items'] as List).length,
    );

    return Drawer(
      backgroundColor: Theme.of(context).colorScheme.surface,
      width: MediaQuery.sizeOf(context).width < 360
          ? MediaQuery.sizeOf(context).width * 0.88
          : 300,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.horizontal(right: Radius.circular(24)),
      ),
      child: Column(
        children: [
          // ============================================
          // EN-TÊTE PROFIL
          // ============================================
          _buildHeader(context),

          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
            child: Column(
              children: [
                _buildSearchField(context),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'VOTRE ESPACE',
                        style: TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 9,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.1,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                    Text(
                      _searchQuery.isEmpty
                          ? '$itemCount liens'
                          : '$itemCount résultat${itemCount == 1 ? '' : 's'}',
                      style: const TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // ============================================
          // SECTIONS DE NAVIGATION
          // ============================================
          Expanded(
            child: sections.isEmpty
                ? _buildNoResults(context)
                : ListView(
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    padding: const EdgeInsets.only(bottom: 12),
                    children: sections.map((section) => _buildSection(context, section)).toList(),
                  ),
          ),

          // ============================================
          // SÉPARATEUR
          // ============================================
          Container(height: 1, color: Theme.of(context).colorScheme.outlineVariant),

          // ============================================
          // DÉCONNEXION
          // ============================================
          _buildLogoutButton(context),
        ],
      ),
    );
  }

  List<Map<String, dynamic>> _visibleSections(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    if (user == null || user.isAdmin) return AdminDrawer._sections;

    final routePermissions = {
      AppRoutes.adminSellers: 'admin.sellers.view',
      AppRoutes.adminVisits: 'admin.visits.view',
      AppRoutes.adminVisitDisputes: 'admin.visit_disputes.view',
      AppRoutes.adminListingReviews: 'admin.listing_reviews.view',
      AppRoutes.adminListingReviewReports: 'admin.listing_reviews.view_reports',
      AppRoutes.adminKyc: 'admin.kyc.view',
      AppRoutes.adminUsers: 'admin.users.view',
      AppRoutes.adminStats: 'admin.reports.view',
      AppRoutes.adminSalesReport: 'admin.reports.financial',
      AppRoutes.adminMarketplaceReports: 'admin.reports.financial',
      AppRoutes.adminFaq: 'admin.faq.manage',
      AppRoutes.adminAudit: 'admin.audit.view',
      AppRoutes.adminLegal: 'admin.legal.manage',
      AppRoutes.adminSettings: 'admin.settings.view',
      AppRoutes.adminNotifications: 'admin.notifications.manage',
      AppRoutes.adminNotificationCampaigns: 'admin.notifications.manage',
    };
    return AdminDrawer._sections
        .map((section) {
          final items = (section['items'] as List<AdminDrawerItem>).where((
            item,
          ) {
            if (item.route == AppRoutes.adminMarketplaceReports) {
              return user.permissions.contains('admin.reports.financial') ||
                  user.permissions.contains('admin.reports.view');
            }
            if (item.route == AppRoutes.adminListingReviewReports) {
              return user.permissions.contains('admin.listing_reviews.view_reports') ||
                  user.permissions.contains('admin.listing_reviews.view') ||
                  user.permissions.contains('moderate-review');
            }
            if (item.route == AppRoutes.adminListingReviews) {
              return user.permissions.contains('admin.listing_reviews.view') ||
                  user.permissions.contains('moderate-review');
            }
            if (item.route == AppRoutes.adminLegal) {
              return user.permissions.contains('admin.legal.manage') ||
                  user.permissions.contains('admin.legal.approve') ||
                  user.permissions.contains('admin.legal.publish');
            }
            final permission = routePermissions[item.route];
            return permission != null && user.permissions.contains(permission);
          }).toList();
          return {'title': section['title'], 'items': items};
        })
        .where((section) => (section['items'] as List).isNotEmpty)
        .toList();
  }

  List<Map<String, dynamic>> _filterSections(
    List<Map<String, dynamic>> sections,
  ) {
    final query = _searchQuery.trim().toLowerCase();
    if (query.isEmpty) return sections;

    return sections
        .map((section) {
          final items = (section['items'] as List<AdminDrawerItem>)
              .where(
                (item) =>
                    item.label.toLowerCase().contains(query) ||
                    item.route.toLowerCase().contains(query),
              )
              .toList();
          return {'title': section['title'], 'items': items};
        })
        .where((section) => (section['items'] as List).isNotEmpty)
        .toList();
  }

  Widget _buildSearchField(BuildContext context) {
    return TextField(
      controller: _searchController,
      onChanged: (value) => setState(() => _searchQuery = value),
      style: TextStyle(
        fontFamily: 'Poppins',
        fontSize: 12,
        color: Theme.of(context).colorScheme.onSurface,
      ),
      decoration: InputDecoration(
        hintText: 'Rechercher une page',
        hintStyle: TextStyle(
          fontFamily: 'Poppins',
          fontSize: 11,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
        prefixIcon: const Icon(Icons.search_rounded, size: 19),
        suffixIcon: _searchQuery.isEmpty
            ? null
            : IconButton(
                tooltip: 'Effacer la recherche',
                onPressed: () {
                  _searchController.clear();
                  setState(() => _searchQuery = '');
                },
                icon: const Icon(Icons.close_rounded, size: 17),
              ),
        isDense: true,
        filled: true,
        fillColor: Theme.of(context).colorScheme.surfaceContainerHigh,
        contentPadding: const EdgeInsets.symmetric(vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(13),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(13),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(13),
          borderSide: BorderSide(color: AppColors.primaryDark, width: 1.2),
        ),
      ),
    );
  }

  Widget _buildNoResults(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 54,
              height: 54,
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surfaceContainerHigh,
                borderRadius: BorderRadius.circular(18),
              ),
              child: const Icon(
                Icons.search_off_rounded,
                color: AppColors.textTertiary,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              _searchQuery.isEmpty
                  ? 'Aucun lien disponible'
                  : 'Aucun résultat pour « $_searchQuery »',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ============================================
  // EN-TÊTE PROFIL
  // ============================================

  Widget _buildHeader(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(19, 20, 19, 18),
      decoration: const BoxDecoration(gradient: AppColors.sidebarGradient),
      child: Stack(
        children: [
          Positioned(
            top: -50,
            right: -24,
            child: Container(
              width: 140,
              height: 140,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.045),
              ),
            ),
          ),
          Positioned(
            bottom: -76,
            left: 80,
            child: Container(
              width: 140,
              height: 140,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.035),
              ),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: AppColors.adminAccent,
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: const Icon(
                      Icons.home_work_outlined,
                      color: Colors.white,
                      size: 19,
                    ),
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'LogeFacile',
                          style: TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                            height: 1.1,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'ADMINISTRATION',
                          style: TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 8,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 1.1,
                            color: Color(0xFFB8C6D9),
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Fermer le menu',
                    onPressed: () => Navigator.of(context).maybePop(),
                    style: IconButton.styleFrom(
                      foregroundColor: Colors.white.withValues(alpha: 0.85),
                      backgroundColor: Colors.white.withValues(alpha: 0.1),
                      fixedSize: const Size(36, 36),
                    ),
                    icon: const Icon(Icons.close_rounded, size: 19),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.13),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.45),
                        width: 1.5,
                      ),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child:
                        widget.adminAvatar != null &&
                            widget.adminAvatar!.isNotEmpty
                        ? Image.network(
                            widget.adminAvatar!,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) =>
                                _buildInitials(),
                          )
                        : _buildInitials(),
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.adminName,
                          style: const TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 3),
                        Text(
                          widget.adminEmail,
                          style: const TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 10,
                            color: Color(0xFFB8C6D9),
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: const Text(
                      'ADMIN',
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 8,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.5,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Construit les initiales pour l'avatar.
  Widget _buildInitials() {
    return Text(
      _getInitials(widget.adminName),
      style: const TextStyle(
        fontFamily: 'Poppins',
        fontSize: 18,
        fontWeight: FontWeight.bold,
        color: Colors.white,
      ),
    );
  }

  /// Extrait les initiales du nom.
  String _getInitials(String name) {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .toList();
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return parts.isNotEmpty ? parts.first[0].toUpperCase() : 'A';
  }

  // ============================================
  // SECTION DE MENU
  // ============================================

  Widget _buildSection(BuildContext context, Map<String, dynamic> section) {
    final title = section['title'] as String;
    final items = section['items'] as List<AdminDrawerItem>;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Titre de section
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 6),
          child: Row(
            children: [
              Icon(
                _sectionIcon(title),
                size: 14,
                color: AppColors.textTertiary,
              ),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  title.toUpperCase(),
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 9,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.9,
                    color: AppColors.textTertiary,
                  ),
                ),
              ),
              Text(
                '${items.length}',
                style: const TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 9,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textTertiary,
                ),
              ),
            ],
          ),
        ),
        // Items
        ...items.map((item) => _buildMenuItem(context, item)),
      ],
    );
  }

  IconData _sectionIcon(String title) {
    switch (title) {
      case 'Navigation':
        return Icons.space_dashboard_outlined;
      case 'Catalogue':
        return Icons.inventory_2_outlined;
      case 'Gestion':
        return Icons.tune_rounded;
      case 'Contenu':
        return Icons.article_outlined;
      case 'Système':
        return Icons.settings_outlined;
      default:
        return Icons.folder_open_outlined;
    }
  }

  // ============================================
  // ÉLÉMENT DE MENU
  // ============================================

  Widget _buildMenuItem(BuildContext context, AdminDrawerItem item) {
    final isActive =
        widget.currentRoute == item.route ||
        widget.currentRoute.startsWith('${item.route}/');
    final itemColor = item.color ?? AppColors.primary;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOut,
        decoration: BoxDecoration(
          color: isActive
              ? AppColors.primarySoft.withValues(alpha: 0.55)
              : null,
          borderRadius: BorderRadius.circular(13),
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(13),
          child: InkWell(
            onTap: () => widget.onNavigate?.call(item.route),
            borderRadius: BorderRadius.circular(13),
            child: Container(
              constraints: const BoxConstraints(minHeight: 48),
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
              child: Row(
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: isActive
                          ? itemColor.withValues(alpha: 0.12)
                          : Theme.of(context).colorScheme.surfaceContainerHigh,
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: Icon(
                      item.icon,
                      size: 18,
                      color: isActive ? itemColor : Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Text(
                      item.label,
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 12,
                        fontWeight: isActive
                            ? FontWeight.w600
                            : FontWeight.w500,
                        color: isActive
                            ? Theme.of(context).colorScheme.onPrimaryContainer
                            : Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 160),
                    child: isActive
                        ? Icon(
                            Icons.arrow_forward_ios_rounded,
                            key: const ValueKey('active'),
                            size: 13,
                            color: itemColor,
                          )
                        : const SizedBox(
                            key: ValueKey('inactive'),
                            width: 13,
                            height: 13,
                          ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ============================================
  // BOUTON DÉCONNEXION
  // ============================================

  Widget _buildLogoutButton(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 14),
      child: Material(
        color: Theme.of(context).colorScheme.errorContainer,
        borderRadius: BorderRadius.circular(13),
        child: InkWell(
          onTap: widget.onLogout,
          borderRadius: BorderRadius.circular(13),
          child: Container(
            constraints: const BoxConstraints(minHeight: 48),
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
            child: Row(
              children: [
                const Icon(
                  Icons.logout_rounded,
                  size: 18,
                  color: AppColors.error,
                ),
                const SizedBox(width: 10),
                const Text(
                  'Déconnexion',
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.error,
                  ),
                ),
                const Spacer(),
                const Icon(
                  Icons.chevron_right_rounded,
                  size: 18,
                  color: AppColors.error,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
