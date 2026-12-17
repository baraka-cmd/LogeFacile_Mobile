// ============================================
// PAGE : AdminProductsScreen
// ============================================
// Écran de gestion des produits administrés.
// Design mobile avec cartes verticales et filtres compacts.
//
// Structure :
// - AdminScaffold (AppBar + Drawer + BottomNavBar)
// - Barre d'actions compacte
// - Liste de cartes produits verticales
// - Pagination simple
// ============================================

// ============================================
// IMPORTS
// ============================================

// Flutter
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';

// Core
import '../../../../core/constants/app_colors.dart';
import '../../../../routes/app_routes.dart';
import '../../../products/domain/entities/product.dart';

// Providers (même feature admin)
import '../providers/admin_product_provider.dart';

// Widgets (même feature admin)
import '../widgets/admin_scaffold.dart';
import '../widgets/admin_loading_state.dart';
import '../widgets/admin_error_state.dart';
import '../widgets/admin_empty_state.dart';
import '../widgets/admin_confirm_dialog.dart';

// ============================================
// PAGE PRINCIPALE
// ============================================

/// Écran de gestion des produits mobile.
///
/// Affiche :
/// - Les produits en cartes verticales
/// - Les filtres compacts
/// - Les actions (créer, modifier, supprimer)
class AdminProductsScreen extends StatefulWidget {
  const AdminProductsScreen({super.key});

  @override
  State<AdminProductsScreen> createState() => _AdminProductsScreenState();
}

// ============================================
// STATE
// ============================================

class _AdminProductsScreenState extends State<AdminProductsScreen> {
  final TextEditingController _searchController = TextEditingController();

  // ============================================
  // INIT
  // ============================================

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AdminProductProvider>().loadProducts();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  // ============================================
  // BUILD
  // ============================================

  @override
  Widget build(BuildContext context) {
    return AdminScaffold(
      title: 'Produits',
      subtitle: 'Gérez votre catalogue',
      currentRoute: AppRoutes.adminProducts,
      onNavigate: (route) {
        if (route.isNotEmpty) {
          Navigator.of(context).pushNamed(route);
        }
      },
      onNotificationsTap: () {
        Navigator.of(context).pushNamed(AppRoutes.adminNotifications);
      },
      onLogout: () {},
      floatingActionButton: FloatingActionButton(
        onPressed: () => _navigateToCreate(),
        tooltip: 'Ajouter un produit',
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.black,
        child: const Icon(Icons.add, color: AppColors.black),
      ),
      child: _buildContent(),
    );
  }

  // ============================================
  // CONTENU PRINCIPAL
  // ============================================

  Widget _buildContent() {
    return Consumer<AdminProductProvider>(
      builder: (context, provider, child) {
        if (provider.isLoading) {
          return const SingleChildScrollView(
            padding: EdgeInsets.all(16),
            child: AdminLoadingState(type: AdminLoadingType.list, itemCount: 6),
          );
        }

        if (provider.hasError) {
          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: AdminErrorState(
              message: provider.errorMessage ?? 'Erreur inconnue',
              onRetry: provider.loadProducts,
            ),
          );
        }

        return Column(
          children: [
            _buildFilterBar(provider),
            Expanded(
              child: provider.isEmpty
                  ? _buildEmptyState(provider)
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
                      itemCount: provider.products.length + 3,
                      itemBuilder: (context, index) {
                        if (index == 0) return _buildSummaryCards(provider);
                        if (index == 1) return _buildCatalogOverview(provider);
                        if (index == 2) {
                          return _buildProductListHeading(provider);
                        }
                        final product = provider.products[index - 3];
                        return _buildProductCard(product, provider);
                      },
                    ),
            ),
            if (provider.products.isNotEmpty) _buildPagination(provider),
          ],
        );
      },
    );
  }

  Widget _buildEmptyState(AdminProductProvider provider) {
    final hasFilters = _hasActiveFilters(provider);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _buildSummaryCards(provider),
        _buildCatalogOverview(provider),
        AdminEmptyState(
          icon: hasFilters
              ? Icons.search_off_rounded
              : Icons.inventory_2_outlined,
          title: hasFilters ? 'Aucun résultat' : 'Votre catalogue est vide',
          message: hasFilters
              ? 'Modifiez votre recherche ou vos filtres pour afficher des produits.'
              : 'Ajoutez votre premier produit pour commencer.',
          actionLabel: hasFilters
              ? 'Effacer les filtres'
              : 'Ajouter un produit',
          onAction: hasFilters
              ? () {
                  _searchController.clear();
                  provider.clearFilters();
                  setState(() {});
                }
              : _navigateToCreate,
        ),
      ],
    );
  }

  bool _hasActiveFilters(AdminProductProvider provider) {
    return _searchController.text.trim().isNotEmpty ||
        provider.filterCategoryId != null ||
        provider.filterBrandId != null ||
        provider.filterSellerId != null ||
        provider.filterOwnerType != null ||
        provider.filterStatus != null ||
        provider.filterVisibility != null;
  }

  Widget _buildSummaryCards(AdminProductProvider provider) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: GridView.count(
        crossAxisCount: 2,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
        childAspectRatio: 2.05,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        children: [
          _buildMetricCard(
            label: 'Produits au catalogue',
            value: provider.productsCount,
            icon: Icons.inventory_2_outlined,
            color: AppColors.primary,
            tint: AppColors.primarySoft,
          ),
          _buildMetricCard(
            label: 'Produits actifs',
            value: provider.activeProducts,
            icon: Icons.check_circle_outline_rounded,
            color: AppColors.successDark,
            tint: AppColors.successLight,
          ),
          _buildMetricCard(
            label: 'En promotion',
            value: provider.onSaleProducts,
            icon: Icons.local_offer_outlined,
            color: AppColors.warningDark,
            tint: AppColors.warningLight,
          ),
          _buildMetricCard(
            label: 'En rupture',
            value: provider.outOfStockProducts,
            icon: Icons.inventory_2_outlined,
            color: AppColors.errorDark,
            tint: AppColors.errorLight,
          ),
        ],
      ),
    );
  }

  Widget _buildMetricCard({
    required String label,
    required int value,
    required IconData icon,
    required Color color,
    required Color tint,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borderColor),
        boxShadow: AppColors.softShadow,
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: tint,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, size: 19, color: color),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$value',
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 18,
                    height: 1.1,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 10,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCatalogOverview(AdminProductProvider provider) {
    final active = provider.activeProducts;
    final inactive = provider.inactiveProducts;
    final total = active + inactive;
    final activeRatio = total == 0 ? 0.0 : active / total;

    return Container(
      margin: const EdgeInsets.only(bottom: 18),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borderColor),
        boxShadow: AppColors.softShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Visibilité du catalogue',
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      total == 0
                          ? 'Aucune statistique de visibilité disponible'
                          : '$total fiches actives ou inactives',
                      style: const TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 11,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.donut_large_rounded,
                size: 20,
                color: AppColors.primary,
              ),
            ],
          ),
          const SizedBox(height: 14),
          Semantics(
            label: 'Part des produits actifs',
            value: total == 0
                ? 'Données indisponibles'
                : '${(activeRatio * 100).round()}%',
            child: LayoutBuilder(
              builder: (context, constraints) {
                return Container(
                  height: 9,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: total == 0
                        ? AppColors.surface
                        : AppColors.errorLight,
                    borderRadius: BorderRadius.circular(99),
                  ),
                  alignment: Alignment.centerLeft,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 450),
                    curve: Curves.easeOutCubic,
                    width: constraints.maxWidth * activeRatio,
                    height: 9,
                    decoration: BoxDecoration(
                      color: AppColors.success,
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _buildChartLegend(
                color: AppColors.success,
                label: 'Actifs',
                value: active,
              ),
              const SizedBox(width: 20),
              _buildChartLegend(
                color: AppColors.error,
                label: 'Inactifs',
                value: inactive,
              ),
              const Spacer(),
              if (total > 0)
                Text(
                  '${(activeRatio * 100).round()}%',
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildChartLegend({
    required Color color,
    required String label,
    required int value,
  }) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(
          '$label  $value',
          style: const TextStyle(
            fontFamily: 'Poppins',
            fontSize: 11,
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }

  Widget _buildProductListHeading(AdminProductProvider provider) {
    final countLabel = provider.productsCount == provider.products.length
        ? '${provider.products.length} produits'
        : '${provider.products.length} affichés sur ${provider.productsCount}';
    final hasFilters = _hasActiveFilters(provider);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Expanded(
            child: Text(
              hasFilters ? 'Résultats filtrés' : 'Tous les produits',
              style: const TextStyle(
                fontFamily: 'Poppins',
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          Text(
            countLabel,
            style: const TextStyle(
              fontFamily: 'Poppins',
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  // ============================================
  // BARRE DE FILTRES COMPACTE
  // ============================================

  Widget _buildFilterBar(AdminProductProvider provider) {
    final selectedStatus = provider.filterStatus;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
      decoration: BoxDecoration(
        color: AppColors.background,
        border: Border(bottom: BorderSide(color: AppColors.borderColor)),
      ),
      child: Column(
        children: [
          TextField(
            controller: _searchController,
            textInputAction: TextInputAction.search,
            style: const TextStyle(
              fontFamily: 'Poppins',
              fontSize: 13,
              color: AppColors.textPrimary,
            ),
            onChanged: (_) => setState(() {}),
            onSubmitted: provider.searchLocally,
            decoration: InputDecoration(
              hintText: 'Nom, SKU ou code-barres',
              hintStyle: const TextStyle(
                fontFamily: 'Poppins',
                fontSize: 12,
                color: AppColors.textSecondary,
              ),
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon: _searchController.text.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Effacer la recherche',
                      icon: const Icon(Icons.close_rounded),
                      onPressed: () {
                        _searchController.clear();
                        provider.searchLocally('');
                        setState(() {});
                      },
                    ),
              filled: true,
              fillColor: AppColors.surfaceAlt,
              isDense: true,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide.none,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: AppColors.borderColor),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(
                  color: AppColors.primary,
                  width: 1.4,
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _buildQuickFilter(
                        label: 'Tous',
                        selected: selectedStatus == null,
                        onTap: () => provider.filterByStatus(null),
                      ),
                      _buildQuickFilter(
                        label: 'Actifs',
                        selected: selectedStatus == 'active',
                        onTap: () => provider.filterByStatus('active'),
                      ),
                      _buildQuickFilter(
                        label: 'Promos',
                        selected: selectedStatus == 'on_sale',
                        onTap: () => provider.filterByStatus('on_sale'),
                      ),
                      _buildQuickFilter(
                        label: 'Rupture',
                        selected: selectedStatus == 'out_of_stock',
                        onTap: () => provider.filterByStatus('out_of_stock'),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              _buildCompactFilter(
                icon: Icons.tune_rounded,
                onTap: () => _showFilterSheet(provider),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildQuickFilter({
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) => onTap(),
        showCheckmark: false,
        labelStyle: TextStyle(
          fontFamily: 'Poppins',
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: selected ? Colors.white : AppColors.textSecondary,
        ),
        backgroundColor: AppColors.surfaceAlt,
        selectedColor: AppColors.primary,
        side: BorderSide(
          color: selected ? AppColors.primary : AppColors.borderColor,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        padding: const EdgeInsets.symmetric(horizontal: 6),
        visualDensity: VisualDensity.compact,
      ),
    );
  }

  /// Filtre compact (chip).
  Widget _buildCompactFilter({
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.all(9),
        decoration: BoxDecoration(
          color: AppColors.surfaceAlt,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.borderColor),
        ),
        child: Icon(icon, size: 18, color: AppColors.textSecondary),
      ),
    );
  }

  /// Affiche le bottom sheet de filtres.
  void _showFilterSheet(AdminProductProvider provider) {
    var categoryId = provider.filterCategoryId;
    var brandId = provider.filterBrandId;
    var sellerId = provider.filterSellerId;
    var ownerType = provider.filterOwnerType;
    var status = provider.filterStatus;
    var visibility = provider.filterVisibility;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return SafeArea(
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.of(context).size.height * 0.8,
                ),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Filtrer les produits',
                        style: TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 16),
                      DropdownButtonFormField<int?>(
                        initialValue: categoryId,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Catégorie',
                        ),
                        items: [
                          const DropdownMenuItem<int?>(
                            value: null,
                            child: Text('Toutes les catégories'),
                          ),
                          ...provider.categories.map(
                            (category) => DropdownMenuItem<int?>(
                              value: category.id,
                              child: Text(
                                category.name,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                        ],
                        onChanged: (value) =>
                            setSheetState(() => categoryId = value),
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<int?>(
                        initialValue: brandId,
                        isExpanded: true,
                        decoration: const InputDecoration(labelText: 'Marque'),
                        items: [
                          const DropdownMenuItem<int?>(
                            value: null,
                            child: Text('Toutes les marques'),
                          ),
                          ...provider.brands.map(
                            (brand) => DropdownMenuItem<int?>(
                              value: brand.id,
                              child: Text(
                                brand.name,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                        ],
                        onChanged: (value) =>
                            setSheetState(() => brandId = value),
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String?>(
                        initialValue: ownerType,
                        decoration: const InputDecoration(
                          labelText: 'Propriétaire',
                        ),
                        items: const [
                          DropdownMenuItem<String?>(
                            value: null,
                            child: Text('Tous'),
                          ),
                          DropdownMenuItem<String?>(
                            value: 'platform',
                            child: Text('Catalogue plateforme'),
                          ),
                          DropdownMenuItem<String?>(
                            value: 'seller',
                            child: Text('Produits vendeurs'),
                          ),
                        ],
                        onChanged: (value) => setSheetState(() {
                          ownerType = value;
                          if (value != 'seller') sellerId = null;
                        }),
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<int?>(
                        initialValue: sellerId,
                        isExpanded: true,
                        decoration: const InputDecoration(labelText: 'Vendeur'),
                        items: [
                          const DropdownMenuItem<int?>(
                            value: null,
                            child: Text('Tous les vendeurs'),
                          ),
                          ...provider.owners.map(
                            (owner) => DropdownMenuItem<int?>(
                              value: owner.id,
                              child: Text(
                                owner.label,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                        ],
                        onChanged: ownerType == 'platform'
                            ? null
                            : (value) => setSheetState(() {
                                sellerId = value;
                                if (value != null) ownerType = 'seller';
                              }),
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String?>(
                        initialValue: status,
                        decoration: const InputDecoration(
                          labelText: 'État du produit',
                        ),
                        items: const [
                          DropdownMenuItem<String?>(
                            value: null,
                            child: Text('Tous les états'),
                          ),
                          DropdownMenuItem<String?>(
                            value: 'active',
                            child: Text('Actifs'),
                          ),
                          DropdownMenuItem<String?>(
                            value: 'inactive',
                            child: Text('Inactifs'),
                          ),
                          DropdownMenuItem<String?>(
                            value: 'low_stock',
                            child: Text('Stock faible'),
                          ),
                          DropdownMenuItem<String?>(
                            value: 'out_of_stock',
                            child: Text('Rupture'),
                          ),
                          DropdownMenuItem<String?>(
                            value: 'on_sale',
                            child: Text('En promotion'),
                          ),
                          DropdownMenuItem<String?>(
                            value: 'featured',
                            child: Text('En vedette'),
                          ),
                          DropdownMenuItem<String?>(
                            value: 'deleted',
                            child: Text('Archivés'),
                          ),
                        ],
                        onChanged: (value) =>
                            setSheetState(() => status = value),
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String?>(
                        initialValue: visibility,
                        decoration: const InputDecoration(
                          labelText: 'Visibilité client',
                        ),
                        items: const [
                          DropdownMenuItem<String?>(
                            value: null,
                            child: Text('Toutes les visibilités'),
                          ),
                          DropdownMenuItem<String?>(
                            value: 'visible',
                            child: Text('Visible'),
                          ),
                          DropdownMenuItem<String?>(
                            value: 'hidden',
                            child: Text('Masqué'),
                          ),
                        ],
                        onChanged: (value) =>
                            setSheetState(() => visibility = value),
                      ),
                      const SizedBox(height: 20),
                      Row(
                        children: [
                          TextButton(
                            onPressed: () {
                              provider.clearFilters();
                              _searchController.clear();
                              Navigator.of(sheetContext).pop();
                            },
                            child: const Text('Effacer'),
                          ),
                          const Spacer(),
                          FilledButton(
                            onPressed: () {
                              provider.applyFilters(
                                categoryId: categoryId,
                                brandId: brandId,
                                sellerId: sellerId,
                                ownerType: ownerType,
                                status: status,
                                visibility: visibility,
                              );
                              Navigator.of(sheetContext).pop();
                            },
                            child: const Text('Appliquer'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  // ============================================
  // CARTE PRODUIT
  // ============================================

  Widget _buildProductCard(Product product, AdminProductProvider provider) {
    var ownerLabel = 'Vendeur #${product.sellerId ?? ''}';
    if (product.sellerId == null) {
      ownerLabel = 'Catalogue plateforme';
    } else {
      for (final owner in provider.owners) {
        if (owner.id == product.sellerId) {
          ownerLabel = owner.storeName?.trim().isNotEmpty == true
              ? owner.storeName!
              : owner.name;
          break;
        }
      }
    }
    final productLabels = [
      product.category?.name,
      product.brand?.name,
    ].whereType<String>().where((label) => label.isNotEmpty).toList();

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.borderColor),
        boxShadow: AppColors.softShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildProductImage(product),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      product.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 13,
                        height: 1.35,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      productLabels.isEmpty
                          ? 'Sans catégorie'
                          : productLabels.join(' · '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 10,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 7,
                      runSpacing: 4,
                      children: [
                        Text(
                          product.hasDiscount
                              ? product.formattedDiscountPrice!
                              : product.formattedCurrentPrice,
                          style: const TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary,
                          ),
                        ),
                        if (product.hasDiscount) ...[
                          Text(
                            product.formattedPrice,
                            style: const TextStyle(
                              fontFamily: 'Poppins',
                              fontSize: 10,
                              decoration: TextDecoration.lineThrough,
                              color: AppColors.textTertiary,
                            ),
                          ),
                          if (product.discountPercent > 0)
                            _buildProductTag(
                              '-${product.discountPercent}%',
                              color: AppColors.errorDark,
                              background: AppColors.errorLight,
                            ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'SKU ${product.sku.isEmpty ? '—' : product.sku}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 10,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 7,
            runSpacing: 7,
            children: [
              _buildStockBadge(product),
              _buildStatusBadge(product),
              if (product.isOnSale)
                _buildProductTag(
                  'Promotion',
                  color: AppColors.warningDark,
                  background: AppColors.warningLight,
                ),
              if (product.isFeatured)
                _buildProductTag(
                  'À la une',
                  color: AppColors.infoDark,
                  background: AppColors.infoLight,
                ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              const Icon(
                Icons.storefront_outlined,
                size: 14,
                color: AppColors.textTertiary,
              ),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  ownerLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 10,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
              if (product.reviewsCount > 0) ...[
                const Icon(
                  Icons.star_rounded,
                  size: 15,
                  color: AppColors.warning,
                ),
                const SizedBox(width: 2),
                Text(
                  '${product.formattedRating} (${product.formattedReviewsCount})',
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 10,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 10),
          Divider(height: 1, color: AppColors.borderColor),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              _buildActionButton(
                label: 'Modifier',
                icon: Icons.edit_outlined,
                color: AppColors.info,
                onTap: () => _navigateToEdit(product),
              ),
              const SizedBox(width: 4),
              IconButton(
                tooltip: 'Archiver le produit',
                onPressed: () => _confirmDelete(provider, product),
                icon: const Icon(Icons.archive_outlined),
                color: AppColors.error,
                visualDensity: VisualDensity.compact,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildProductImage(Product product) {
    final imageUrl = product.fullThumbnailUrl.isNotEmpty
        ? product.fullThumbnailUrl
        : product.fullImageUrl;
    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: Container(
        width: 72,
        height: 72,
        color: AppColors.surfaceAlt,
        alignment: Alignment.center,
        child: imageUrl.isEmpty
            ? const Icon(
                Icons.image_outlined,
                size: 27,
                color: AppColors.textLight,
              )
            : CachedNetworkImage(
                imageUrl: imageUrl,
                width: 72,
                height: 72,
                fit: BoxFit.cover,
                placeholder: (context, url) => const Center(
                  child: SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                ),
                errorWidget: (context, url, error) => const Icon(
                  Icons.image_not_supported_outlined,
                  size: 25,
                  color: AppColors.textLight,
                ),
              ),
      ),
    );
  }

  Widget _buildProductTag(
    String label, {
    required Color color,
    required Color background,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontFamily: 'Poppins',
          fontSize: 9,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }

  /// Badge de stock.
  Widget _buildStockBadge(Product product) {
    final stock = product.stock;
    final minStock = product.minStock;

    Color color;
    Color bgColor;
    String label;
    IconData icon;

    if (stock <= 0) {
      color = AppColors.errorDark;
      bgColor = AppColors.errorLight;
      label = 'Rupture';
      icon = Icons.cancel_outlined;
    } else if (stock <= minStock) {
      color = AppColors.warningDark;
      bgColor = AppColors.warningLight;
      label = 'Faible: $stock';
      icon = Icons.warning_amber_rounded;
    } else {
      color = AppColors.successDark;
      bgColor = AppColors.successLight;
      label = 'Stock: $stock';
      icon = Icons.check_circle_outline;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 11, color: color),
          const SizedBox(width: 3),
          Text(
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
        ],
      ),
    );
  }

  /// Badge de statut.
  Widget _buildStatusBadge(Product product) {
    final isActive = product.isActive;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: isActive ? AppColors.successLight : AppColors.statusInactiveBg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        isActive ? 'Actif' : 'Inactif',
        style: TextStyle(
          fontFamily: 'Poppins',
          fontSize: 10,
          fontWeight: FontWeight.w600,
          color: isActive
              ? AppColors.successDark
              : AppColors.statusInactiveText,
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
    return TextButton.icon(
      onPressed: onTap,
      icon: Icon(icon, size: 15),
      label: Text(label),
      style: TextButton.styleFrom(
        foregroundColor: color,
        backgroundColor: color.withValues(alpha: 0.08),
        minimumSize: const Size(0, 44),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        textStyle: const TextStyle(
          fontFamily: 'Poppins',
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  // ============================================
  // PAGINATION SIMPLE
  // ============================================

  Widget _buildPagination(AdminProductProvider provider) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.borderColor)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          IconButton(
            onPressed: provider.currentPage > 1 ? provider.loadProducts : null,
            icon: const Icon(Icons.chevron_left, size: 20),
          ),
          Text(
            'Page ${provider.currentPage}',
            style: const TextStyle(
              fontFamily: 'Poppins',
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: AppColors.textSecondary,
            ),
          ),
          IconButton(
            onPressed: provider.hasMore ? provider.loadMoreProducts : null,
            icon: const Icon(Icons.chevron_right, size: 20),
          ),
        ],
      ),
    );
  }

  // ============================================
  // NAVIGATION ET ACTIONS
  // ============================================

  void _navigateToCreate() {
    Navigator.of(context).pushNamed(AppRoutes.adminProductForm);
  }

  void _navigateToEdit(Product product) {
    Navigator.of(context).pushNamed(
      AppRoutes.adminProductForm,
      arguments: {'product_id': product.id},
    );
  }

  Future<void> _confirmDelete(
    AdminProductProvider provider,
    Product product,
  ) async {
    final result = await AdminConfirmDialog.show(
      context: context,
      title: 'Archiver ce produit ?',
      message:
          'Le produit sera retiré du catalogue sans supprimer son historique.',
      type: AdminDialogType.danger,
      confirmLabel: 'Archiver',
    );

    if (result == true) {
      await provider.deleteProduct(product.id);
    }
  }
}
