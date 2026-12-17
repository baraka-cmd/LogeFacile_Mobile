// ============================================
// PAGE : AdminStocksScreen
// ============================================
// Écran mobile de gestion des stocks avec indicateurs et répartition visuelle.
//
// Structure :
// - AdminScaffold (AppBar + Drawer + BottomNavBar)
// - Résumé des stocks et alertes
// - Recherche et filtres
// - Fiches produit avec quantités et actions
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
import '../../../stock/domain/entities/stock.dart';

// Providers (même feature admin)
import '../providers/admin_stock_provider.dart';

// Widgets (même feature admin)
import '../widgets/admin_scaffold.dart';
import '../widgets/admin_loading_state.dart';
import '../widgets/admin_error_state.dart';
import '../widgets/admin_empty_state.dart';

// ============================================
// PAGE PRINCIPALE
// ============================================

/// Écran de gestion des stocks mobile.
///
/// Affiche :
/// - Les alertes de stock
/// - Les stocks en cartes verticales
/// - Les actions d'ajustement
class AdminStocksScreen extends StatefulWidget {
  const AdminStocksScreen({super.key});

  @override
  State<AdminStocksScreen> createState() => _AdminStocksScreenState();
}

// ============================================
// STATE
// ============================================

class _AdminStocksScreenState extends State<AdminStocksScreen> {
  final TextEditingController _searchController = TextEditingController();

  // ============================================
  // INIT
  // ============================================

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final provider = context.read<AdminStockProvider>();
      provider.loadStocks();
      provider.loadSellers();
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
      title: 'Stocks',
      subtitle: 'Vue d’ensemble',
      currentRoute: AppRoutes.adminStocks,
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
        onPressed: _showCreateStockDialog,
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
    return Consumer<AdminStockProvider>(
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
              onRetry: provider.loadStocks,
            ),
          );
        }

        final stocks = provider.filteredStocks;

        return CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  _buildInventorySummary(provider),
                  if (provider.hasAlerts) ...[
                    const SizedBox(height: 16),
                    _buildAlertsBanner(provider),
                  ],
                  const SizedBox(height: 20),
                  _buildFilters(provider),
                  const SizedBox(height: 22),
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Produits en stock',
                          style: TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primarySoft,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          '${stocks.length} affiché${stocks.length > 1 ? 's' : ''}',
                          style: const TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (stocks.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 24),
                      child: AdminEmptyState(
                        icon: Icons.warehouse_outlined,
                        title: provider.isEmpty
                            ? 'Aucun stock'
                            : 'Aucun résultat',
                        message: provider.isEmpty
                            ? 'Les stocks apparaîtront ici.'
                            : 'Essayez de modifier vos filtres.',
                      ),
                    ),
                ]),
              ),
            ),
            if (stocks.isNotEmpty)
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) =>
                        _buildStockCard(stocks[index], provider),
                    childCount: stocks.length,
                  ),
                ),
              ),
            if (provider.hasMore)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                  child: OutlinedButton.icon(
                    onPressed: provider.loadMoreStocks,
                    icon: const Icon(Icons.expand_more_rounded),
                    label: const Text('Charger plus de produits'),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                      side: const BorderSide(color: AppColors.borderColor),
                      foregroundColor: AppColors.textSecondary,
                    ),
                  ),
                ),
              ),
            const SliverToBoxAdapter(child: SizedBox(height: 20)),
          ],
        );
      },
    );
  }

  Widget _buildInventorySummary(AdminStockProvider provider) {
    final inStock =
        (provider.totalStocks - provider.lowStocks - provider.outOfStocks)
            .clamp(0, provider.totalStocks)
            .toInt();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: _buildSummaryCard(
                label: 'Références',
                value: provider.totalStocks,
                icon: Icons.inventory_2_outlined,
                color: AppColors.primary,
                background: AppColors.primarySoft,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildSummaryCard(
                label: 'Unités totales',
                value: provider.totalQuantity,
                icon: Icons.all_inbox_outlined,
                color: AppColors.textSecondary,
                background: AppColors.surfaceMuted,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _buildSummaryCard(
                label: 'Disponibles',
                value: provider.totalAvailable,
                icon: Icons.check_circle_outline_rounded,
                color: AppColors.successDark,
                background: AppColors.successLight,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildSummaryCard(
                label: 'Réservées',
                value: provider.totalReserved,
                icon: Icons.lock_outline_rounded,
                color: AppColors.warningDark,
                background: AppColors.warningLight,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(16),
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
                children: [
                  const Expanded(
                    child: Text(
                      'État du stock',
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  Icon(
                    Icons.bar_chart_rounded,
                    size: 20,
                    color: AppColors.textTertiary,
                  ),
                ],
              ),
              const SizedBox(height: 4),
              const Text(
                'Répartition des références par disponibilité',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 11,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 16),
              _buildStockDistribution(
                inStock: inStock,
                lowStock: provider.lowStocks,
                outOfStock: provider.outOfStocks,
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: _buildDistributionLegend(
                      label: 'En stock',
                      count: inStock,
                      color: AppColors.success,
                    ),
                  ),
                  Expanded(
                    child: _buildDistributionLegend(
                      label: 'Faible',
                      count: provider.lowStocks,
                      color: AppColors.warning,
                    ),
                  ),
                  Expanded(
                    child: _buildDistributionLegend(
                      label: 'Rupture',
                      count: provider.outOfStocks,
                      color: AppColors.error,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSummaryCard({
    required String label,
    required int value,
    required IconData icon,
    required Color color,
    required Color background,
  }) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.96, end: 1),
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
      builder: (context, scale, child) =>
          Transform.scale(scale: scale, child: child),
      child: Container(
        constraints: const BoxConstraints(minHeight: 108),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.background,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.borderColor),
          boxShadow: AppColors.softShadow,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: background,
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Icon(icon, size: 18, color: color),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              '$value',
              style: const TextStyle(
                fontFamily: 'Poppins',
                fontSize: 21,
                height: 1.1,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              label,
              style: const TextStyle(
                fontFamily: 'Poppins',
                fontSize: 11,
                fontWeight: FontWeight.w500,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStockDistribution({
    required int inStock,
    required int lowStock,
    required int outOfStock,
  }) {
    final hasValues = inStock + lowStock + outOfStock > 0;
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: SizedBox(
        height: 10,
        child: Row(
          children: [
            if (inStock > 0)
              Expanded(
                flex: inStock,
                child: Container(color: AppColors.success),
              ),
            if (lowStock > 0)
              Expanded(
                flex: lowStock,
                child: Container(color: AppColors.warning),
              ),
            if (outOfStock > 0)
              Expanded(
                flex: outOfStock,
                child: Container(color: AppColors.error),
              ),
            if (!hasValues)
              Expanded(child: Container(color: AppColors.surface)),
          ],
        ),
      ),
    );
  }

  Widget _buildDistributionLegend({
    required String label,
    required int count,
    required Color color,
  }) {
    return Row(
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            '$label · $count',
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
      ],
    );
  }

  // ============================================
  // BANNIÈRE D'ALERTES
  // ============================================

  Widget _buildAlertsBanner(AdminStockProvider provider) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.accentSoft,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.warning.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.warningLight,
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(
              Icons.warning_amber_rounded,
              size: 23,
              color: AppColors.warningDark,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${provider.alertCount} référence${provider.alertCount > 1 ? 's' : ''} à surveiller',
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.warningDark,
                  ),
                ),
                Text(
                  '${provider.lowStocks} stock${provider.lowStocks > 1 ? 's faibles' : ' faible'} · ${provider.outOfStocks} rupture${provider.outOfStocks > 1 ? 's' : ''}',
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 11,
                    fontWeight: FontWeight.w400,
                    color: AppColors.warningDark,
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
  // FILTRES
  // ============================================

  Widget _buildFilters(AdminStockProvider provider) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.borderColor),
        boxShadow: AppColors.softShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: _searchController,
            textInputAction: TextInputAction.search,
            onSubmitted: provider.search,
            decoration: InputDecoration(
              hintText: 'Rechercher un produit ou un SKU',
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon: _searchController.text.isEmpty
                  ? null
                  : IconButton(
                      icon: const Icon(Icons.close_rounded),
                      onPressed: () {
                        _searchController.clear();
                        provider.search('');
                      },
                    ),
              isDense: true,
              filled: true,
              fillColor: AppColors.surfaceAlt,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(13),
                borderSide: BorderSide.none,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(13),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<String?>(
                  initialValue: provider.filterOwnerType,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: 'Propriétaire',
                    isDense: true,
                    filled: true,
                    fillColor: AppColors.surfaceAlt,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 13,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(13),
                      borderSide: BorderSide.none,
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(13),
                      borderSide: BorderSide.none,
                    ),
                  ),
                  items: const [
                    DropdownMenuItem<String?>(value: null, child: Text('Tous')),
                    DropdownMenuItem<String?>(
                      value: 'platform',
                      child: Text('Plateforme'),
                    ),
                    DropdownMenuItem<String?>(
                      value: 'seller',
                      child: Text('Vendeurs'),
                    ),
                  ],
                  onChanged: provider.filterByOwnerType,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: DropdownButtonFormField<int?>(
                  initialValue: provider.filterSellerId,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: provider.isLoadingSellers
                        ? 'Chargement…'
                        : 'Vendeur',
                    isDense: true,
                    filled: true,
                    fillColor: AppColors.surfaceAlt,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 13,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(13),
                      borderSide: BorderSide.none,
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(13),
                      borderSide: BorderSide.none,
                    ),
                  ),
                  items: [
                    const DropdownMenuItem<int?>(
                      value: null,
                      child: Text('Tous'),
                    ),
                    ...provider.sellers.map(
                      (seller) => DropdownMenuItem<int?>(
                        value: seller.id,
                        child: Text(
                          seller.label,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  ],
                  onChanged:
                      provider.isLoadingSellers ||
                          provider.filterOwnerType == 'platform'
                      ? null
                      : provider.filterBySeller,
                ),
              ),
            ],
          ),
          if (provider.sellersError != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                'Les vendeurs n’ont pas pu être chargés : ${provider.sellersError}',
                style: const TextStyle(fontSize: 11, color: AppColors.error),
              ),
            ),
          const SizedBox(height: 12),
          Row(
            children: [
              _buildFilterChip(
                label: 'Stock faible',
                icon: Icons.warning_amber_rounded,
                isActive: provider.showLowStockOnly,
                onTap: provider.toggleLowStockFilter,
              ),
              const SizedBox(width: 8),
              _buildFilterChip(
                label: 'Rupture',
                icon: Icons.remove_circle_outline_rounded,
                isActive: provider.showOutOfStockOnly,
                onTap: provider.toggleOutOfStockFilter,
              ),
              const Spacer(),
              Text(
                '${provider.stocksCount} stocks',
                style: const TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 10,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textTertiary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Chip de filtre compact.
  Widget _buildFilterChip({
    required String label,
    required IconData icon,
    required bool isActive,
    required VoidCallback onTap,
  }) {
    return Material(
      color: isActive ? AppColors.primary : AppColors.surfaceAlt,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 14,
                color: isActive ? Colors.white : AppColors.textSecondary,
              ),
              const SizedBox(width: 5),
              Text(
                label,
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: isActive ? Colors.white : AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ============================================
  // CARTE STOCK
  // ============================================

  Widget _buildStockCard(Stock stock, AdminStockProvider provider) {
    final ownerLabel = stock.sellerId == null
        ? 'Catalogue plateforme'
        : stock.ownerName ?? 'Vendeur #${stock.sellerId}';
    final maxQuantity = stock.maxQuantity ?? stock.quantity;
    final stockLevel = maxQuantity <= 0
        ? 0.0
        : (stock.availableQuantity / maxQuantity).clamp(0.0, 1.0).toDouble();

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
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
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: AppColors.surfaceAlt,
                  borderRadius: BorderRadius.circular(14),
                ),
                clipBehavior: Clip.antiAlias,
                child:
                    stock.productImage != null && stock.productImage!.isNotEmpty
                    ? Image.network(
                        stock.productImage!,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) =>
                            _buildProductPlaceholder(),
                      )
                    : _buildProductPlaceholder(),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      stock.productName.isEmpty ? 'Produit' : stock.productName,
                      style: const TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      stock.productSku.isEmpty
                          ? 'SKU non renseigné'
                          : 'SKU · ${stock.productSku}',
                      style: const TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 10,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textTertiary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              _buildStockStatusBadge(stock),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              const Icon(
                Icons.location_on_outlined,
                size: 14,
                color: AppColors.textTertiary,
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  '${stock.warehouseName} · $ownerLabel',
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 10,
                    color: AppColors.textSecondary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.surfaceAlt,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    _buildQuantityInfo(
                      label: 'Total',
                      value: stock.quantity,
                      color: AppColors.textPrimary,
                    ),
                    const SizedBox(width: 8),
                    _buildQuantityInfo(
                      label: 'Réservé',
                      value: stock.reservedQuantity,
                      color: AppColors.warningDark,
                    ),
                    const SizedBox(width: 8),
                    _buildQuantityInfo(
                      label: 'Disponible',
                      value: stock.availableQuantity,
                      color: AppColors.successDark,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Niveau disponible',
                        style: TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 10,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                    Text(
                      'Seuil · ${stock.minQuantity}',
                      style: const TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 10,
                        color: AppColors.textTertiary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: stockLevel),
                  duration: const Duration(milliseconds: 450),
                  curve: Curves.easeOutCubic,
                  builder: (context, value, child) => ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      value: value,
                      minHeight: 6,
                      backgroundColor: AppColors.borderColor,
                      color: stock.isOutOfStock
                          ? AppColors.error
                          : stock.isLowStock
                          ? AppColors.warning
                          : AppColors.success,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _buildActionButton(
                  label: 'Ajuster',
                  icon: Icons.tune_rounded,
                  color: AppColors.primary,
                  onTap: () => _showAdjustDialog(stock, provider),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildActionButton(
                  label: 'Historique',
                  icon: Icons.history_rounded,
                  color: AppColors.textSecondary,
                  onTap: () => _showHistory(stock, provider),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildProductPlaceholder() {
    return const Center(
      child: Icon(
        Icons.inventory_2_outlined,
        size: 22,
        color: AppColors.textTertiary,
      ),
    );
  }

  Widget _buildQuantityInfo({
    required String label,
    required int value,
    required Color color,
  }) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$value',
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(
              fontFamily: 'Poppins',
              fontSize: 9,
              fontWeight: FontWeight.w500,
              color: AppColors.textTertiary,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _buildActionButton({
    required String label,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Material(
      color: color.withValues(alpha: 0.08),
      borderRadius: BorderRadius.circular(11),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(11),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 15, color: color),
              const SizedBox(width: 6),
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
      ),
    );
  }

  // ============================================
  // BADGE DE STATUT
  // ============================================

  Widget _buildStockStatusBadge(Stock stock) {
    Color bgColor;
    Color textColor;
    String label;

    if (stock.isOutOfStock) {
      bgColor = AppColors.errorLight;
      textColor = AppColors.errorDark;
      label = 'Rupture';
    } else if (stock.isLowStock) {
      bgColor = AppColors.warningLight;
      textColor = AppColors.warningDark;
      label = 'Faible';
    } else {
      bgColor = AppColors.successLight;
      textColor = AppColors.successDark;
      label = 'En stock';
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
          color: textColor,
        ),
      ),
    );
  }

  Future<void> _showCreateStockDialog() async {
    final provider = context.read<AdminStockProvider>();
    try {
      await provider.loadCreateOptions();
    } catch (e) {
      if (mounted) {
        _showMessage('Impossible de charger produits et entrepôts : $e', false);
      }
      return;
    }

    if (!mounted) return;
    if (provider.products.isEmpty || provider.warehouses.isEmpty) {
      _showMessage('Un produit et un entrepôt actif sont nécessaires.', false);
      return;
    }

    final formKey = GlobalKey<FormState>();
    final quantityController = TextEditingController(text: '0');
    final minimumController = TextEditingController(text: '5');
    final noteController = TextEditingController();
    int? productId;
    int? warehouseId;

    try {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => StatefulBuilder(
          builder: (dialogContext, setDialogState) => AlertDialog(
            title: const Text('Initialiser un stock'),
            content: SingleChildScrollView(
              child: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    DropdownButtonFormField<int>(
                      initialValue: productId,
                      isExpanded: true,
                      decoration: const InputDecoration(labelText: 'Produit'),
                      items: provider.products
                          .map(
                            (product) => DropdownMenuItem<int>(
                              value: product.id,
                              child: Text(
                                '${product.name} · ${product.sku}',
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: (value) =>
                          setDialogState(() => productId = value),
                      validator: (value) =>
                          value == null ? 'Choisissez un produit' : null,
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<int>(
                      initialValue: warehouseId,
                      isExpanded: true,
                      decoration: const InputDecoration(labelText: 'Entrepôt'),
                      items: provider.warehouses.map((warehouse) {
                        final id = warehouse['id'] as int;
                        final name =
                            warehouse['name']?.toString() ?? 'Entrepôt';
                        return DropdownMenuItem<int>(
                          value: id,
                          child: Text(name, overflow: TextOverflow.ellipsis),
                        );
                      }).toList(),
                      onChanged: (value) =>
                          setDialogState(() => warehouseId = value),
                      validator: (value) =>
                          value == null ? 'Choisissez un entrepôt' : null,
                    ),
                    TextFormField(
                      controller: quantityController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Quantité initiale',
                      ),
                      validator: (value) {
                        final quantity = int.tryParse(value?.trim() ?? '');
                        return quantity == null || quantity < 0
                            ? 'Saisissez une quantité valide'
                            : null;
                      },
                    ),
                    TextFormField(
                      controller: minimumController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Seuil d’alerte',
                      ),
                      validator: (value) {
                        final minimum = int.tryParse(value?.trim() ?? '');
                        return minimum == null || minimum < 0
                            ? 'Saisissez un seuil valide'
                            : null;
                      },
                    ),
                    TextFormField(
                      controller: noteController,
                      maxLength: 500,
                      decoration: const InputDecoration(
                        labelText: 'Motif de l’entrée',
                      ),
                      validator: (value) =>
                          value == null || value.trim().isEmpty
                          ? 'Le motif est obligatoire'
                          : null,
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: const Text('Annuler'),
              ),
              FilledButton(
                onPressed: () {
                  if (formKey.currentState?.validate() ?? false) {
                    Navigator.pop(dialogContext, true);
                  }
                },
                child: const Text('Créer'),
              ),
            ],
          ),
        ),
      );

      if (confirmed != true || !mounted) return;
      final success = await provider.createStock({
        'product_id': productId,
        'warehouse_id': warehouseId,
        'quantity': int.parse(quantityController.text.trim()),
        'min_quantity': int.parse(minimumController.text.trim()),
        'note': noteController.text.trim(),
      });
      if (mounted) {
        _showMessage(
          success
              ? 'Stock initialisé et produit synchronisé.'
              : provider.errorMessage ?? 'Échec de l’initialisation.',
          success,
        );
      }
    } finally {
      quantityController.dispose();
      minimumController.dispose();
      noteController.dispose();
    }
  }

  Future<void> _showAdjustDialog(
    dynamic stock,
    AdminStockProvider provider,
  ) async {
    final formKey = GlobalKey<FormState>();
    final quantityController = TextEditingController(text: '${stock.quantity}');
    final noteController = TextEditingController();

    try {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text('Ajuster ${stock.productName}'),
          content: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: quantityController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Nouvelle quantité totale',
                  ),
                  validator: (value) {
                    final quantity = int.tryParse(value?.trim() ?? '');
                    if (quantity == null || quantity < stock.reservedQuantity) {
                      return 'Minimum : ${stock.reservedQuantity} (quantité réservée)';
                    }
                    return null;
                  },
                ),
                TextFormField(
                  controller: noteController,
                  maxLength: 500,
                  decoration: const InputDecoration(
                    labelText: 'Motif obligatoire',
                  ),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Indiquez le motif de l’ajustement'
                      : null,
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Annuler'),
            ),
            FilledButton(
              onPressed: () {
                if (formKey.currentState?.validate() ?? false) {
                  Navigator.pop(dialogContext, true);
                }
              },
              child: const Text('Enregistrer'),
            ),
          ],
        ),
      );

      if (confirmed != true || !mounted) return;
      final success = await provider.adjustStock(
        stock.id,
        int.parse(quantityController.text.trim()),
        note: noteController.text.trim(),
      );
      if (mounted) {
        _showMessage(
          success
              ? 'Stock ajusté et synchronisé.'
              : provider.errorMessage ?? 'Échec de l’ajustement.',
          success,
        );
      }
    } finally {
      quantityController.dispose();
      noteController.dispose();
    }
  }

  Future<void> _showHistory(dynamic stock, AdminStockProvider provider) async {
    await provider.loadMovements(productId: stock.productId);
    if (!mounted) return;

    final movements = provider.movements
        .where((movement) => movement['warehouse_id'] == stock.warehouseId)
        .toList();
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (context) => SafeArea(
        child: SizedBox(
          height: MediaQuery.sizeOf(context).height * 0.65,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  'Historique · ${stock.productName}',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Expanded(
                child: movements.isEmpty
                    ? const Center(child: Text('Aucun mouvement enregistré.'))
                    : ListView.separated(
                        itemCount: movements.length,
                        separatorBuilder: (context, index) =>
                            const Divider(height: 1),
                        itemBuilder: (context, index) {
                          final movement = movements[index];
                          return ListTile(
                            title: Text(
                              '${movement['type']} · ${movement['quantity']}',
                            ),
                            subtitle: Text(
                              '${movement['note'] ?? ''}\n${movement['created_at'] ?? ''}',
                            ),
                            isThreeLine: true,
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showMessage(String message, bool success) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: success ? AppColors.success : AppColors.error,
      ),
    );
  }
}
