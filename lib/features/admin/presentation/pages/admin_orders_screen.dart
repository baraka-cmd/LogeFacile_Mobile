// ============================================
// PAGE : AdminOrdersScreen
// ============================================
// Écran de gestion des commandes administrées.
// Design mobile avec cartes verticales et filtres scrollables.
//
// Structure :
// - AdminScaffold (AppBar + Drawer + BottomNavBar)
// - Filtres par statut (chips scrollables)
// - Liste de cartes commandes verticales
// - Pagination simple
// ============================================

// ============================================
// IMPORTS
// ============================================

// Flutter
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';

// Core
import '../../../../core/constants/app_colors.dart';
import '../../../../routes/app_routes.dart';
import '../../../orders/domain/entities/order.dart';

// Providers (même feature admin)
import '../providers/admin_order_provider.dart';

// Widgets (même feature admin)
import '../widgets/admin_scaffold.dart';
import '../widgets/admin_loading_state.dart';
import '../widgets/admin_error_state.dart';
import '../widgets/admin_empty_state.dart';
import '../widgets/admin_confirm_dialog.dart';

// ============================================
// PAGE PRINCIPALE
// ============================================

/// Écran de gestion des commandes mobile.
///
/// Affiche :
/// - Les commandes en cartes verticales
/// - Les filtres par statut en chips
/// - Les actions contextuelles
class AdminOrdersScreen extends StatefulWidget {
  const AdminOrdersScreen({super.key});

  @override
  State<AdminOrdersScreen> createState() => _AdminOrdersScreenState();
}

// ============================================
// STATE
// ============================================

class _AdminOrdersScreenState extends State<AdminOrdersScreen> {
  final TextEditingController _searchController = TextEditingController();

  // ============================================
  // INIT
  // ============================================

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final provider = context.read<AdminOrderProvider>();
      provider.loadOrders();
      provider.loadSellersWithOrders();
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
      title: 'Commandes',
      subtitle: 'Gérez vos commandes',
      currentRoute: AppRoutes.adminOrders,
      onNavigate: (route) {
        if (route.isNotEmpty) {
          Navigator.of(context).pushNamed(route);
        }
      },
      onNotificationsTap: () {
        Navigator.of(context).pushNamed(AppRoutes.adminNotifications);
      },
      onLogout: () {},
      child: _buildContent(),
    );
  }

  // ============================================
  // CONTENU PRINCIPAL
  // ============================================

  Widget _buildContent() {
    return Consumer<AdminOrderProvider>(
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
              onRetry: provider.loadOrders,
            ),
          );
        }

        return Column(
          children: [
            _buildOverview(provider),
            _buildSearchAndPaymentFilter(provider),
            _buildSellerFilter(provider),
            _buildStatusTabs(provider),
            _buildOrderListHeader(provider),
            Expanded(
              child: provider.isEmpty
                  ? AdminEmptyState(
                      icon: _hasOrderFilters(provider)
                          ? Icons.search_off_rounded
                          : Icons.receipt_long_outlined,
                      title: _hasOrderFilters(provider)
                          ? 'Aucun résultat'
                          : 'Aucune commande',
                      message: _hasOrderFilters(provider)
                          ? 'Modifiez vos filtres ou votre recherche.'
                          : 'Les nouvelles commandes apparaîtront ici.',
                      actionLabel: _hasOrderFilters(provider)
                          ? 'Effacer les filtres'
                          : null,
                      onAction: _hasOrderFilters(provider)
                          ? () {
                              _searchController.clear();
                              provider.clearFilters();
                              setState(() {});
                            }
                          : null,
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                      itemCount: provider.orders.length,
                      itemBuilder: (context, index) {
                        final order = provider.orders[index];
                        return _buildOrderCard(order, provider);
                      },
                    ),
            ),

            // ============================================
            // PAGINATION SIMPLE
            // ============================================
            if (provider.orders.isNotEmpty) _buildPagination(provider),
          ],
        );
      },
    );
  }

  Widget _buildOverview(AdminOrderProvider provider) {
    final totalOrders = provider.statusCounts.isEmpty
        ? null
        : provider.statusCounts.values.fold<int>(
            0,
            (sum, count) => sum + count,
          );
    final pendingOrders = provider.statusCounts['pending'];
    final revenue = NumberFormat.compact(
      locale: 'fr_FR',
    ).format(provider.totalRevenue);

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      color: AppColors.background,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Aperçu des commandes',
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _buildMetricCard(
                  label: 'Commandes',
                  value: totalOrders?.toString() ?? '—',
                  icon: Icons.receipt_long_outlined,
                  color: AppColors.primary,
                  tint: AppColors.primarySoft,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildMetricCard(
                  label: 'En attente',
                  value: pendingOrders?.toString() ?? '—',
                  icon: Icons.hourglass_bottom_rounded,
                  color: AppColors.warningDark,
                  tint: AppColors.warningLight,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildMetricCard(
                  label: 'Chiffre d’affaires',
                  value: '$revenue FCFA',
                  icon: Icons.payments_outlined,
                  color: AppColors.successDark,
                  tint: AppColors.successLight,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _buildStatusOverview(provider, totalOrders),
        ],
      ),
    );
  }

  Widget _buildMetricCard({
    required String label,
    required String value,
    required IconData icon,
    required Color color,
    required Color tint,
  }) {
    return Container(
      constraints: const BoxConstraints(minHeight: 92),
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: AppColors.borderColor),
        boxShadow: AppColors.softShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: tint,
              borderRadius: BorderRadius.circular(9),
            ),
            child: Icon(icon, size: 16, color: color),
          ),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: const TextStyle(
                fontFamily: 'Poppins',
                fontSize: 17,
                height: 1.1,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          const SizedBox(height: 3),
          Text(
            label,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontFamily: 'Poppins',
              fontSize: 9,
              height: 1.25,
              fontWeight: FontWeight.w500,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusOverview(AdminOrderProvider provider, int? totalOrders) {
    const activeStatuses = [
      'pending',
      'confirmed',
      'processing',
      'shipped',
      'partially_shipped',
      'partially_delivered',
    ];
    const closedStatuses = ['cancelled', 'returned', 'refunded'];
    final active = _sumStatuses(provider.statusCounts, activeStatuses);
    final delivered = provider.statusCounts['delivered'] ?? 0;
    final closed = _sumStatuses(provider.statusCounts, closedStatuses);
    final chartTotal = active + delivered + closed;
    final segments = [
      _OrderStatusSegment(
        label: 'En cours',
        value: active,
        color: AppColors.primary,
      ),
      _OrderStatusSegment(
        label: 'Livrées',
        value: delivered,
        color: AppColors.success,
      ),
      _OrderStatusSegment(
        label: 'Clôturées',
        value: closed,
        color: AppColors.textTertiary,
      ),
    ];

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surfaceAlt,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Répartition par état',
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              Text(
                totalOrders?.toString() ?? '—',
                style: const TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 9),
          if (chartTotal == 0)
            Container(
              height: 8,
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(99),
              ),
            )
          else
            ClipRRect(
              borderRadius: BorderRadius.circular(99),
              child: Row(
                children: segments
                    .where((segment) => segment.value > 0)
                    .map(
                      (segment) => Expanded(
                        flex: segment.value,
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 450),
                          curve: Curves.easeOutCubic,
                          height: 8,
                          color: segment.color,
                        ),
                      ),
                    )
                    .toList(),
              ),
            ),
          const SizedBox(height: 9),
          Wrap(
            spacing: 14,
            runSpacing: 6,
            children: segments
                .map(
                  (segment) => _buildChartLegend(
                    color: segment.color,
                    label: segment.label,
                    value: segment.value,
                  ),
                )
                .toList(),
          ),
        ],
      ),
    );
  }

  int _sumStatuses(Map<String, int> counts, List<String> statuses) {
    return statuses.fold(0, (sum, status) => sum + (counts[status] ?? 0));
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
        const SizedBox(width: 5),
        Text(
          '$label $value',
          style: const TextStyle(
            fontFamily: 'Poppins',
            fontSize: 10,
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }

  Widget _buildOrderListHeader(AdminOrderProvider provider) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
      child: Row(
        children: [
          const Expanded(
            child: Text(
              'Commandes récentes',
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          Text(
            '${provider.orders.length} affichées',
            style: const TextStyle(
              fontFamily: 'Poppins',
              fontSize: 11,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  bool _hasOrderFilters(AdminOrderProvider provider) {
    return _searchController.text.trim().isNotEmpty ||
        provider.filterStatus != null ||
        provider.filterPaymentStatus != null ||
        provider.filterSellerId != null;
  }

  // ============================================
  // FILTRES PAR STATUT
  // ============================================

  Widget _buildSellerFilter(AdminOrderProvider provider) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<int?>(
                  initialValue: provider.filterSellerId,
                  isExpanded: true,
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 11,
                    color: AppColors.textPrimary,
                  ),
                  decoration: _filterDecoration('Tous les vendeurs'),
                  items: [
                    const DropdownMenuItem<int?>(
                      value: null,
                      child: Text('Tous les vendeurs'),
                    ),
                    ...provider.sellersWithOrders.map(
                      (seller) => DropdownMenuItem<int?>(
                        value: seller.id,
                        child: Text(
                          seller.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  ],
                  onChanged: provider.isLoadingSellers
                      ? null
                      : provider.filterBySeller,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: DropdownButtonFormField<String?>(
                  initialValue: provider.filterPaymentStatus,
                  isExpanded: true,
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 11,
                    color: AppColors.textPrimary,
                  ),
                  decoration: _filterDecoration('Tous les paiements'),
                  items: const [
                    DropdownMenuItem<String?>(
                      value: null,
                      child: Text('Tous les paiements'),
                    ),
                    DropdownMenuItem<String?>(
                      value: 'pending',
                      child: Text('En attente'),
                    ),
                    DropdownMenuItem<String?>(
                      value: 'paid',
                      child: Text('Payés'),
                    ),
                    DropdownMenuItem<String?>(
                      value: 'failed',
                      child: Text('Échoués'),
                    ),
                    DropdownMenuItem<String?>(
                      value: 'refunded',
                      child: Text('Remboursés'),
                    ),
                    DropdownMenuItem<String?>(
                      value: 'partially_refunded',
                      child: Text('Partiellement remboursés'),
                    ),
                  ],
                  onChanged: provider.filterByPaymentStatus,
                ),
              ),
            ],
          ),
          if (provider.sellerLoadError != null)
            Padding(
              padding: const EdgeInsets.only(top: 4, left: 4),
              child: Text(
                'Les vendeurs n’ont pas pu être chargés : ${provider.sellerLoadError}',
                style: const TextStyle(fontSize: 11, color: AppColors.error),
              ),
            ),
        ],
      ),
    );
  }

  InputDecoration _filterDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(
        fontFamily: 'Poppins',
        fontSize: 10,
        color: AppColors.textTertiary,
      ),
      isDense: true,
      filled: true,
      fillColor: AppColors.surface,
      contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.borderColor),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.primary),
      ),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
    );
  }

  Widget _buildSearchAndPaymentFilter(AdminOrderProvider provider) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
      child: TextField(
        controller: _searchController,
        textInputAction: TextInputAction.search,
        onSubmitted: provider.search,
        onChanged: (_) => setState(() {}),
        style: const TextStyle(
          fontFamily: 'Poppins',
          fontSize: 12,
          color: AppColors.textPrimary,
        ),
        decoration: InputDecoration(
          hintText: 'Rechercher une commande ou un client',
          hintStyle: const TextStyle(
            fontFamily: 'Poppins',
            fontSize: 11,
            color: AppColors.textTertiary,
          ),
          prefixIcon: const Icon(Icons.search, color: AppColors.textSecondary),
          suffixIcon: _searchController.text.isEmpty
              ? null
              : IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () {
                    _searchController.clear();
                    provider.search('');
                    setState(() {});
                  },
                ),
          isDense: true,
          filled: true,
          fillColor: AppColors.surface,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 13,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: AppColors.borderColor),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: AppColors.primary),
          ),
        ),
      ),
    );
  }

  Widget _buildStatusTabs(AdminOrderProvider provider) {
    final tabs = [
      {'label': 'Toutes', 'status': null},
      {'label': 'En attente', 'status': 'pending'},
      {'label': 'Confirmées', 'status': 'confirmed'},
      {'label': 'En préparation', 'status': 'processing'},
      {'label': 'Expédiées', 'status': 'shipped'},
      {'label': 'Livrées', 'status': 'delivered'},
      {'label': 'Retournées', 'status': 'returned'},
      {'label': 'Remboursées', 'status': 'refunded'},
      {'label': 'Annulées', 'status': 'cancelled'},
    ];

    return Container(
      height: 42,
      padding: const EdgeInsets.symmetric(vertical: 4),
      color: AppColors.surface,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        itemCount: tabs.length,
        separatorBuilder: (context, index) => const SizedBox(width: 6),
        itemBuilder: (context, index) {
          final tab = tabs[index];
          final String? status = tab['status'];
          final isSelected = provider.filterStatus == status;
          final count = status == null
              ? (provider.statusCounts.isEmpty
                    ? null
                    : provider.statusCounts.values.fold<int>(
                        0,
                        (sum, value) => sum + value,
                      ))
              : provider.statusCounts[status];

          return Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () => provider.filterByStatus(status),
              borderRadius: BorderRadius.circular(999),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: isSelected ? AppColors.primary : AppColors.surface,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: isSelected
                        ? AppColors.primary
                        : AppColors.borderColor,
                  ),
                ),
                alignment: Alignment.center,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      tab['label'] as String,
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: isSelected
                            ? Colors.white
                            : AppColors.textSecondary,
                      ),
                    ),
                    if (count != null) ...[
                      const SizedBox(width: 6),
                      Text(
                        count.toString(),
                        style: TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: isSelected
                              ? Colors.white
                              : AppColors.textTertiary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  // ============================================
  // CARTE COMMANDE
  // ============================================

  Widget _buildOrderCard(Order order, AdminOrderProvider provider) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.borderColor),
        boxShadow: AppColors.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ============================================
          // LIGNE 1 : Numéro + Statut + Total
          // ============================================
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.infoLight,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.receipt_long_outlined,
                  size: 20,
                  color: AppColors.info,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      order.orderNumber,
                      style: const TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      order.formattedDate,
                      style: const TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 11,
                        fontWeight: FontWeight.w400,
                        color: AppColors.textTertiary,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                order.formattedTotal,
                style: const TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),

          const SizedBox(height: 14),

          Row(
            children: [
              CircleAvatar(
                radius: 16,
                backgroundColor: AppColors.primarySoft,
                child: const Icon(
                  Icons.person_outline_rounded,
                  size: 17,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      order.user?.fullName ??
                          order.shippingAddress?.fullName ??
                          'Client non renseigné',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      '${order.totalQuantity} article(s) · '
                      '${order.shippingAddress?.city ?? 'Lieu non précisé'}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 10,
                        color: AppColors.textTertiary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          // ============================================
          // LIGNE 2 : Badges
          // ============================================
          Row(
            children: [
              _buildPaymentBadge(order.paymentStatus),
              const SizedBox(width: 8),
              _buildStatusBadge(order),
            ],
          ),

          const SizedBox(height: 10),

          // Séparateur
          Container(height: 1, color: AppColors.borderColor),

          const SizedBox(height: 8),

          // ============================================
          // LIGNE 3 : Actions contextuelles
          // ============================================
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              _buildActionButton(
                label: 'Voir',
                icon: Icons.visibility_outlined,
                color: AppColors.info,
                onTap: () => _navigateToDetail(order),
              ),
              if (order.status == 'pending') ...[
                const SizedBox(width: 8),
                _buildActionButton(
                  label: 'Confirmer',
                  icon: Icons.check_circle_outline,
                  color: AppColors.success,
                  onTap: () => provider.confirmOrder(order.id),
                ),
                const SizedBox(width: 8),
                _buildActionButton(
                  label: 'Annuler',
                  icon: Icons.cancel_outlined,
                  color: AppColors.error,
                  onTap: () => _confirmCancelOrder(provider, order),
                ),
              ],
            ],
          ),
        ],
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
            Icon(icon, size: 13, color: color),
            const SizedBox(width: 4),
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

  /// Badge de paiement.
  Widget _buildPaymentBadge(String status) {
    Color bgColor;
    Color textColor;
    String label;

    switch (status) {
      case 'paid':
        bgColor = AppColors.successLight;
        textColor = AppColors.successDark;
        label = 'Payé';
        break;
      case 'failed':
        bgColor = AppColors.errorLight;
        textColor = AppColors.errorDark;
        label = 'Échoué';
        break;
      case 'refunded':
        bgColor = const Color(AppColors.surfaceMuted);
        textColor = const Color(AppColors.textSecondary);
        label = 'Remboursé';
        break;
      case 'partially_refunded':
        bgColor = const Color(AppColors.surfaceMuted);
        textColor = const Color(AppColors.textSecondary);
        label = 'Partiellement remboursé';
        break;
      default:
        bgColor = AppColors.warningLight;
        textColor = AppColors.warningDark;
        label = 'En attente';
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

  /// Badge de statut.
  Widget _buildStatusBadge(Order order) {
    final textColor = Color(order.statusColorHex);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: textColor.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        order.statusLabel,
        style: TextStyle(
          fontFamily: 'Poppins',
          fontSize: 10,
          fontWeight: FontWeight.w600,
          color: textColor,
        ),
      ),
    );
  }

  // ============================================
  // PAGINATION
  // ============================================

  Widget _buildPagination(AdminOrderProvider provider) {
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
            onPressed: provider.currentPage > 1 ? provider.loadOrders : null,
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
            onPressed: provider.hasMore ? provider.loadMoreOrders : null,
            icon: const Icon(Icons.chevron_right, size: 20),
          ),
        ],
      ),
    );
  }

  // ============================================
  // NAVIGATION ET ACTIONS
  // ============================================

  void _navigateToDetail(Order order) {
    Navigator.of(
      context,
    ).pushNamed(AppRoutes.adminOrderDetail, arguments: {'order_id': order.id});
  }

  Future<void> _confirmCancelOrder(
    AdminOrderProvider provider,
    Order order,
  ) async {
    final result = await AdminConfirmDialog.show(
      context: context,
      title: 'Annuler cette commande ?',
      message: 'Cette action est irréversible.',
      type: AdminDialogType.danger,
      confirmLabel: 'Annuler la commande',
    );

    if (result == true) {
      await provider.cancelOrder(order.id);
    }
  }
}

class _OrderStatusSegment {
  const _OrderStatusSegment({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final int value;
  final Color color;
}
