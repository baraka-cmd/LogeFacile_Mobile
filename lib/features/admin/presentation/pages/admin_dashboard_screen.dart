import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../routes/app_routes.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../data/sources/admin_marketplace_api.dart';
import '../../domain/entities/dashboard_stats.dart';
import '../providers/admin_dashboard_provider.dart';
import '../widgets/admin_error_state.dart';
import '../widgets/admin_loading_state.dart';
import '../widgets/admin_sales_chart.dart';
import '../widgets/admin_scaffold.dart';
import '../widgets/admin_stat_card.dart';
import '../utils/admin_dashboard_chart_data.dart';

enum _DashboardView {
  overview('Vue générale'),
  sales('Ventes & commandes'),
  sellers('Vendeurs & catalogue'),
  finance('Finances & clients');

  const _DashboardView(this.label);

  final String label;
}

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  final AdminMarketplaceApi _marketplaceApi = AdminMarketplaceApi();
  _DashboardView _view = _DashboardView.overview;
  Map<String, dynamic>? _sellerStats;
  String? _sellerStatsError;
  bool _isLoadingSellerStats = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<AdminDashboardProvider>().loadDashboard();
      _loadSellerStats();
    });
  }

  Future<void> _loadSellerStats() async {
    setState(() {
      _isLoadingSellerStats = true;
      _sellerStatsError = null;
    });

    try {
      final stats = await _marketplaceApi.getSellerStats();
      if (!mounted) return;
      setState(() {
        _sellerStats = stats;
        _isLoadingSellerStats = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _sellerStatsError = error.toString();
        _isLoadingSellerStats = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AdminScaffold(
      title: 'Tableau de bord',
      subtitle: 'Centre de pilotage ShopPro',
      currentRoute: AppRoutes.adminDashboard,
      onNavigate: (route) {
        if (route.isNotEmpty) Navigator.of(context).pushNamed(route);
      },
      onNotificationsTap: () =>
          Navigator.of(context).pushNamed(AppRoutes.adminNotifications),
      onLogout: () async {
        await context.read<AuthProvider>().logout();
        if (context.mounted) {
          Navigator.of(
            context,
          ).pushNamedAndRemoveUntil(AppRoutes.login, (route) => false);
        }
      },
      child: _buildContent(),
    );
  }

  Widget _buildContent() {
    return Consumer<AdminDashboardProvider>(
      builder: (context, provider, _) {
        if (provider.isLoading && !provider.hasStats) {
          return const SingleChildScrollView(
            padding: EdgeInsets.all(16),
            child: AdminLoadingState(
              type: AdminLoadingType.cards,
              itemCount: 6,
            ),
          );
        }

        if (provider.hasError && !provider.hasStats) {
          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: AdminErrorState(
              message: provider.errorMessage ?? 'Erreur inconnue',
              onRetry: provider.loadDashboard,
            ),
          );
        }

        if (!provider.hasStats) return const SizedBox.shrink();

        return RefreshIndicator(
          onRefresh: () async {
            await Future.wait([
              provider.refreshDashboard(),
              _loadSellerStats(),
            ]);
          },
          color: AppColors.primary,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 32),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1120),
                child: SizedBox(
                  width: double.infinity,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildHeading(provider),
                      const SizedBox(height: 22),
                      _buildPeriodSelector(provider),
                      const SizedBox(height: 18),
                      _buildViewSelector(),
                      const SizedBox(height: 20),
                      if (provider.hasError)
                        _InlineError(
                          message:
                              provider.errorMessage ??
                              'Actualisation impossible',
                        ),
                      if (provider.isRefreshing)
                        const LinearProgressIndicator(minHeight: 2),
                      const SizedBox(height: 12),
                      _buildSelectedView(provider),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildHeading(AdminDashboardProvider provider) {
    final lastUpdated = provider.lastUpdated;
    final updatedLabel = lastUpdated == null
        ? 'En attente de la première synchronisation'
        : 'Mis à jour à '
              '${lastUpdated.hour.toString().padLeft(2, '0')}:'
              '${lastUpdated.minute.toString().padLeft(2, '0')}';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Bonjour, Administrateur 👋',
          style: TextStyle(
            fontFamily: 'Poppins',
            fontSize: 22,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
            height: 1.2,
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          'Voici les indicateurs clés de votre marketplace.',
          style: TextStyle(
            fontFamily: 'Poppins',
            fontSize: 13,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: AppColors.background,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.borderColor),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                lastUpdated == null
                    ? Icons.sync_rounded
                    : Icons.check_circle_outline_rounded,
                size: 14,
                color: lastUpdated == null
                    ? AppColors.textTertiary
                    : AppColors.success,
              ),
              const SizedBox(width: 6),
              Text(
                updatedLabel,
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
    );
  }

  Widget _buildPeriodSelector(AdminDashboardProvider provider) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Période',
          style: TextStyle(
            fontFamily: 'Poppins',
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 8),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: AdminDashboardPeriod.values.map((period) {
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text(period.label),
                  selected: provider.selectedPeriod == period,
                  onSelected: (_) => provider.changePeriod(period),
                  selectedColor: AppColors.primary,
                  showCheckmark: false,
                  labelStyle: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 12,
                    color: provider.selectedPeriod == period
                        ? Colors.white
                        : AppColors.textSecondary,
                    fontWeight: provider.selectedPeriod == period
                        ? FontWeight.w600
                        : FontWeight.w500,
                  ),
                  side: BorderSide(
                    color: provider.selectedPeriod == period
                        ? AppColors.primary
                        : AppColors.borderColor,
                  ),
                  shape: const StadiumBorder(),
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }

  Widget _buildViewSelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Vue du tableau de bord',
          style: TextStyle(
            fontFamily: 'Poppins',
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 8),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: _DashboardView.values.map((view) {
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text(view.label),
                  selected: _view == view,
                  onSelected: (_) => setState(() => _view = view),
                  selectedColor: AppColors.primary.withValues(alpha: 0.1),
                  showCheckmark: false,
                  labelStyle: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 12,
                    color: _view == view
                        ? AppColors.primary
                        : AppColors.textSecondary,
                    fontWeight: FontWeight.w600,
                  ),
                  side: BorderSide(
                    color: _view == view
                        ? AppColors.primary.withValues(alpha: 0.35)
                        : AppColors.borderColor,
                  ),
                  shape: const StadiumBorder(),
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }

  Widget _buildSelectedView(AdminDashboardProvider provider) {
    final stats = provider.stats!;
    return switch (_view) {
      _DashboardView.overview => _buildOverview(provider, stats),
      _DashboardView.sales => _buildSales(provider, stats),
      _DashboardView.sellers => _buildSellers(stats),
      _DashboardView.finance => _buildFinance(provider, stats),
    };
  }

  Widget _buildOverview(AdminDashboardProvider provider, DashboardStats stats) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildKpiGrid([
          _KpiData(
            'Chiffre d’affaires',
            stats.totalRevenueFormatted,
            Icons.payments_outlined,
            AppColors.success,
            AppColors.successLight,
            AppRoutes.adminStats,
          ),
          _KpiData(
            'Commandes',
            '${stats.totalOrders}',
            Icons.receipt_long_outlined,
            AppColors.info,
            AppColors.infoLight,
            AppRoutes.adminOrders,
          ),
          _KpiData(
            'Utilisateurs',
            '${stats.totalUsers}',
            Icons.people_outline,
            AppColors.warning,
            AppColors.warningLight,
            AppRoutes.adminUsers,
          ),
          _KpiData(
            'Produits publiés',
            '${stats.totalProducts}',
            Icons.inventory_2_outlined,
            AppColors.primary,
            AppColors.infoLight,
            AppRoutes.adminProducts,
          ),
          _KpiData(
            'Catégories',
            '${stats.totalCategories}',
            Icons.category_outlined,
            AppColors.warningDark,
            AppColors.warningLight,
            AppRoutes.adminCategories,
          ),
          _KpiData(
            'Commandes à traiter',
            '${stats.pendingOrdersCount}',
            Icons.pending_actions_outlined,
            AppColors.error,
            AppColors.errorLight,
            AppRoutes.adminOrders,
          ),
        ]),
        const SizedBox(height: 16),
        _buildAlerts(stats),
        const SizedBox(height: 16),
        _buildSalesChart(provider),
        const SizedBox(height: 16),
        _buildOrdersByStatus(stats),
        const SizedBox(height: 16),
        _buildRecentOrders(stats),
        const SizedBox(height: 16),
        _buildRecentUsers(stats),
      ],
    );
  }

  Widget _buildSales(AdminDashboardProvider provider, DashboardStats stats) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildKpiGrid([
          _KpiData(
            'Commandes',
            '${stats.totalOrders}',
            Icons.receipt_long_outlined,
            AppColors.info,
            AppColors.infoLight,
            AppRoutes.adminOrders,
          ),
          _KpiData(
            'Revenu total',
            stats.totalRevenueFormatted,
            Icons.payments_outlined,
            AppColors.success,
            AppColors.successLight,
            AppRoutes.adminStats,
          ),
          _KpiData(
            'Panier moyen',
            stats.averageOrderValueFormatted,
            Icons.shopping_bag_outlined,
            AppColors.primary,
            AppColors.infoLight,
            AppRoutes.adminStats,
          ),
          _KpiData(
            'Commandes à traiter',
            '${stats.pendingOrdersCount}',
            Icons.pending_actions_outlined,
            AppColors.warningDark,
            AppColors.warningLight,
            AppRoutes.adminOrders,
          ),
        ]),
        const SizedBox(height: 16),
        _buildSalesChart(provider),
        const SizedBox(height: 16),
        _buildOrdersByStatus(stats),
        const SizedBox(height: 16),
        _buildTopProducts(stats),
        const SizedBox(height: 16),
        _buildRecentOrders(stats),
      ],
    );
  }

  Widget _buildSellers(DashboardStats stats) {
    final sellerStats = _sellerStats;
    if (_isLoadingSellerStats && sellerStats == null) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(32),
          child: CircularProgressIndicator(),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (_sellerStatsError != null)
          _InlineError(
            message: _sellerStatsError!,
            retryLabel: 'Réessayer',
            onRetry: _loadSellerStats,
          ),
        if (sellerStats != null)
          _buildKpiGrid([
            _KpiData(
              'Vendeurs inscrits',
              _countValue(sellerStats['total']),
              Icons.storefront_outlined,
              AppColors.primary,
              AppColors.infoLight,
              AppRoutes.adminSellers,
            ),
            _KpiData(
              'Boutiques actives',
              _countValue(sellerStats['active_stores']),
              Icons.store_mall_directory_outlined,
              AppColors.success,
              AppColors.successLight,
              AppRoutes.adminSellers,
            ),
            _KpiData(
              'KYC en attente',
              _countValue(sellerStats['kyc_pending']),
              Icons.verified_user_outlined,
              AppColors.warningDark,
              AppColors.warningLight,
              AppRoutes.adminKyc,
            ),
          ]),
        const SizedBox(height: 16),
        _buildKpiGrid([
          _KpiData(
            'Produits publiés',
            '${stats.totalProducts}',
            Icons.inventory_2_outlined,
            AppColors.info,
            AppColors.infoLight,
            AppRoutes.adminProducts,
          ),
          _KpiData(
            'Catégories actives',
            '${stats.totalCategories}',
            Icons.category_outlined,
            AppColors.warningDark,
            AppColors.warningLight,
            AppRoutes.adminCategories,
          ),
          _KpiData(
            'Stocks faibles',
            '${stats.lowStockCount}',
            Icons.warehouse_outlined,
            AppColors.error,
            AppColors.errorLight,
            AppRoutes.adminStocks,
          ),
        ]),
        const SizedBox(height: 16),
        _buildSectionCard(
          title: 'Actions prioritaires',
          children: [
            _ActionRow(
              icon: Icons.verified_user_outlined,
              title: 'Vérifications KYC',
              subtitle: 'Examiner les dossiers vendeurs',
              onTap: () => _navigate(AppRoutes.adminKyc),
            ),
            _ActionRow(
              icon: Icons.storefront_outlined,
              title: 'Gestion des vendeurs',
              subtitle: 'Consulter les boutiques et les comptes',
              onTap: () => _navigate(AppRoutes.adminSellers),
            ),
            _ActionRow(
              icon: Icons.inventory_2_outlined,
              title: 'Modération du catalogue',
              subtitle: 'Consulter les produits et les stocks',
              onTap: () => _navigate(AppRoutes.adminProducts),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildFinance(AdminDashboardProvider provider, DashboardStats stats) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildKpiGrid([
          _KpiData(
            'Revenu total*',
            stats.totalRevenueFormatted,
            Icons.account_balance_wallet_outlined,
            AppColors.success,
            AppColors.successLight,
            AppRoutes.adminStats,
          ),
          _KpiData(
            'Panier moyen',
            stats.averageOrderValueFormatted,
            Icons.shopping_bag_outlined,
            AppColors.info,
            AppColors.infoLight,
            AppRoutes.adminStats,
          ),
          _KpiData(
            'Paiements en attente',
            '${stats.pendingPaymentsCount}',
            Icons.hourglass_bottom_rounded,
            AppColors.warningDark,
            AppColors.warningLight,
            AppRoutes.adminOrders,
          ),
          _KpiData(
            'Retours en attente',
            '${stats.pendingReturnsCount}',
            Icons.assignment_return_outlined,
            AppColors.error,
            AppColors.errorLight,
            AppRoutes.adminOrders,
          ),
        ]),
        const SizedBox(height: 16),
        _buildSalesChart(provider),
        const SizedBox(height: 16),
        _buildSectionCard(
          title: 'Périmètre des données',
          children: const [
            Text(
              '* Le revenu affiché provient de la statistique « total_revenue » '
              'de l’API ShopPro. Les commissions, reversements et montants '
              'remboursés ne sont pas exposés par le contrat dashboard actuellement '
              'utilisé ; aucune estimation n’est affichée.',
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 12,
                height: 1.5,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        _buildRecentUsers(stats),
      ],
    );
  }

  Widget _buildKpiGrid(List<_KpiData> items) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 1000
            ? 4
            : constraints.maxWidth >= 620
            ? 3
            : 2;
        final cardAspectRatio = columns >= 4
            ? 1.5
            : columns == 3
            ? 1.2
            : constraints.maxWidth < 360
            ? 0.84
            : 0.94;
        return GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: columns,
          mainAxisSpacing: 14,
          crossAxisSpacing: 14,
          childAspectRatio: cardAspectRatio,
          children: items.map((item) {
            return AdminStatCard(
              label: item.label,
              value: item.value,
              icon: item.icon,
              iconColor: item.color,
              iconBackgroundColor: item.background,
              onTap: () => _navigate(item.route),
            );
          }).toList(),
        );
      },
    );
  }

  Widget _buildSalesChart(AdminDashboardProvider provider) {
    final data = createAdminDashboardChartData(
      sales: provider.salesByDay,
      revenueByMonth: provider.stats!.revenueByMonth,
      isYearly: provider.selectedPeriod == AdminDashboardPeriod.thisYear,
    );

    return AdminSalesChart(
      data: data,
      title: 'Évolution des ventes',
      periodLabel: provider.selectedPeriod.label,
      height: 180,
    );
  }

  Widget _buildAlerts(DashboardStats stats) {
    final actions = <_AlertData>[
      if (stats.pendingOrdersCount > 0)
        _AlertData(
          '${stats.pendingOrdersCount} commande${stats.pendingOrdersCount == 1 ? '' : 's'} à traiter',
          Icons.receipt_long_outlined,
          AppRoutes.adminOrders,
          color: AppColors.error,
        ),
      if (stats.pendingPaymentsCount > 0)
        _AlertData(
          '${stats.pendingPaymentsCount} paiement${stats.pendingPaymentsCount == 1 ? '' : 's'} en attente',
          Icons.payments_outlined,
          AppRoutes.adminOrders,
          color: AppColors.warningDark,
        ),
      if (stats.pendingReturnsCount > 0)
        _AlertData(
          '${stats.pendingReturnsCount} retour${stats.pendingReturnsCount == 1 ? '' : 's'} à examiner',
          Icons.assignment_return_outlined,
          AppRoutes.adminOrders,
          color: AppColors.warningDark,
        ),
      if (stats.pendingReviewsCount > 0)
        _AlertData(
          '${stats.pendingReviewsCount} avis à modérer',
          Icons.rate_review_outlined,
          AppRoutes.adminReviews,
          color: AppColors.primary,
        ),
      if (stats.lowStockCount > 0)
        _AlertData(
          '${stats.lowStockCount} produit${stats.lowStockCount == 1 ? '' : 's'} en stock faible',
          Icons.warehouse_outlined,
          AppRoutes.adminStocks,
          color: AppColors.error,
        ),
    ];

    if (actions.isEmpty) return const SizedBox.shrink();
    return _buildSectionCard(
      title: 'À traiter en priorité',
      children: actions
          .map(
            (item) => _ActionRow(
              icon: item.icon,
              title: item.label,
              iconColor: item.color,
              onTap: () => _navigate(item.route),
            ),
          )
          .toList(),
    );
  }

  Widget _buildOrdersByStatus(DashboardStats stats) {
    return _buildSectionCard(
      title: 'Commandes par statut',
      action: 'Voir les commandes',
      onAction: () => _navigate(AppRoutes.adminOrders),
      children: stats.ordersByStatus.isEmpty
          ? const [
              _EmptyMessage(
                'Aucune répartition disponible pour cette période.',
              ),
            ]
          : stats.ordersByStatus.entries.map((entry) {
              return _ActionRow(
                icon: Icons.circle,
                title: _humanize(entry.key),
                trailing: '${entry.value}',
                iconColor: _statusColor(entry.key),
                onTap: () => _navigate(AppRoutes.adminOrders),
              );
            }).toList(),
    );
  }

  Widget _buildTopProducts(DashboardStats stats) {
    return _buildSectionCard(
      title: 'Produits performants',
      action: 'Voir le catalogue',
      onAction: () => _navigate(AppRoutes.adminProducts),
      children: stats.topProducts.isEmpty
          ? const [_EmptyMessage('Aucun produit vendu sur la période.')]
          : stats.topProducts.take(5).map((product) {
              return _ActionRow(
                icon: Icons.inventory_2_outlined,
                title: product['name']?.toString() ?? 'Produit',
                trailing: '×${product['quantity'] ?? 0}',
                onTap: () => _navigate(AppRoutes.adminProducts),
              );
            }).toList(),
    );
  }

  Widget _buildRecentOrders(DashboardStats stats) {
    return _buildSectionCard(
      title: 'Commandes récentes',
      action: 'Voir tout',
      onAction: () => _navigate(AppRoutes.adminOrders),
      children: stats.recentOrders.isEmpty
          ? const [_EmptyMessage('Aucune commande récente.')]
          : stats.recentOrders.take(5).map((order) {
              final number = order['order_number']?.toString() ?? 'Commande';
              final customer = order['customer']?.toString() ?? 'Client';
              final total = order['total']?.toString() ?? '—';
              return _ActionRow(
                icon: Icons.receipt_long_outlined,
                title: number,
                subtitle: customer,
                trailing: '$total FCFA',
                onTap: () {
                  final id = order['id'];
                  if (id is num) {
                    Navigator.of(context).pushNamed(
                      AppRoutes.adminOrderDetail,
                      arguments: {'order_id': id.toInt()},
                    );
                  } else {
                    _navigate(AppRoutes.adminOrders);
                  }
                },
              );
            }).toList(),
    );
  }

  Widget _buildRecentUsers(DashboardStats stats) {
    return _buildSectionCard(
      title: 'Inscriptions récentes',
      action: 'Voir les utilisateurs',
      onAction: () => _navigate(AppRoutes.adminUsers),
      children: stats.recentUsers.isEmpty
          ? const [_EmptyMessage('Aucune inscription récente.')]
          : stats.recentUsers.take(5).map((user) {
              return _ActionRow(
                icon: Icons.person_outline,
                title: user['name']?.toString() ?? 'Utilisateur',
                subtitle: user['created_at']?.toString(),
                onTap: () => _navigate(AppRoutes.adminUsers),
              );
            }).toList(),
    );
  }

  Widget _buildSectionCard({
    required String title,
    required List<Widget> children,
    String? action,
    VoidCallback? onAction,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.borderColor),
        boxShadow: AppColors.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              if (action != null)
                TextButton(
                  onPressed: onAction,
                  child: Text(
                    action,
                    style: const TextStyle(fontFamily: 'Poppins', fontSize: 12),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Container(height: 1, color: AppColors.borderColor),
          const SizedBox(height: 4),
          ...children,
        ],
      ),
    );
  }

  String _countValue(dynamic value) {
    if (value is num) return value.toInt().toString();
    return value?.toString() ?? '—';
  }

  Color _statusColor(String status) {
    final normalized = status.toLowerCase();
    if (normalized.contains('deliver') || normalized.contains('complete')) {
      return AppColors.success;
    }
    if (normalized.contains('cancel') || normalized.contains('reject')) {
      return AppColors.error;
    }
    if (normalized.contains('pending') || normalized.contains('wait')) {
      return AppColors.warningDark;
    }
    return AppColors.primary;
  }

  String _humanize(String value) {
    final words = value.replaceAll('_', ' ').split(' ');
    return words
        .where((word) => word.isNotEmpty)
        .map((word) => '${word[0].toUpperCase()}${word.substring(1)}')
        .join(' ');
  }

  void _navigate(String route) => Navigator.of(context).pushNamed(route);
}

class _KpiData {
  const _KpiData(
    this.label,
    this.value,
    this.icon,
    this.color,
    this.background,
    this.route,
  );

  final String label;
  final String value;
  final IconData icon;
  final Color color;
  final Color background;
  final String route;
}

class _AlertData {
  const _AlertData(
    this.label,
    this.icon,
    this.route, {
    this.color = AppColors.warning,
  });

  final String label;
  final IconData icon;
  final String route;
  final Color color;
}

class _ActionRow extends StatelessWidget {
  const _ActionRow({
    required this.icon,
    required this.title,
    this.iconColor = AppColors.primary,
    this.subtitle,
    this.trailing,
    this.onTap,
  });

  final IconData icon;
  final String title;
  final Color iconColor;
  final String? subtitle;
  final String? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      dense: true,
      minVerticalPadding: 6,
      visualDensity: const VisualDensity(vertical: -1),
      leading: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: iconColor.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(11),
        ),
        child: Icon(icon, size: 18, color: iconColor),
      ),
      title: Text(
        title,
        style: const TextStyle(
          fontFamily: 'Poppins',
          fontSize: 13,
          fontWeight: FontWeight.w500,
          color: AppColors.textPrimary,
        ),
      ),
      subtitle: subtitle == null
          ? null
          : Text(
              subtitle!,
              style: const TextStyle(
                fontFamily: 'Poppins',
                fontSize: 11,
                color: AppColors.textTertiary,
              ),
            ),
      trailing: trailing == null
          ? const Icon(
              Icons.chevron_right,
              size: 18,
              color: AppColors.textTertiary,
            )
          : Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                trailing!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textSecondary,
                ),
              ),
            ),
      onTap: onTap,
    );
  }
}

class _EmptyMessage extends StatelessWidget {
  const _EmptyMessage(this.message);

  final String message;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Text(
        message,
        style: const TextStyle(
          fontFamily: 'Poppins',
          fontSize: 12,
          color: AppColors.textTertiary,
        ),
      ),
    );
  }
}

class _InlineError extends StatelessWidget {
  const _InlineError({required this.message, this.retryLabel, this.onRetry});

  final String message;
  final String? retryLabel;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.errorLight,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline, color: AppColors.error, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                fontFamily: 'Poppins',
                fontSize: 11,
                color: AppColors.errorDark,
              ),
            ),
          ),
          if (onRetry != null)
            TextButton(
              onPressed: onRetry,
              child: Text(retryLabel ?? 'Réessayer'),
            ),
        ],
      ),
    );
  }
}
