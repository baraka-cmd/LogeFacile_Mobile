// ============================================
// PAGE : AdminStatsScreen
// ============================================
// Écran des statistiques - Design mobile optimisé.
// Structure verticale empilée (pas de Row/Column web).
// ============================================

// ============================================
// IMPORTS
// ============================================

// Flutter
import 'package:flutter/material.dart';
import 'package:logefacile/core/constants/app_colors.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

// Core
import '../../../../core/constants/app_colors.dart';
import '../../../../routes/app_routes.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../domain/entities/sales_report.dart';

// Providers (même feature admin)
import '../providers/admin_stats_provider.dart';

// Widgets (même feature admin)
import '../widgets/admin_scaffold.dart';
import '../widgets/admin_loading_state.dart';
import '../widgets/admin_error_state.dart';
import '../widgets/admin_stat_card.dart';
import '../widgets/admin_revenue_chart.dart';

// ============================================
// PAGE PRINCIPALE
// ============================================

/// Écran des statistiques mobile.
///
/// Affiche :
/// - Sélecteur de période scrollable horizontal
/// - Cartes de résumé en grille 2x2
/// - Graphique pleine largeur
/// - Statuts empilés
/// - Top produits/catégories empilés
class AdminStatsScreen extends StatefulWidget {
  const AdminStatsScreen({super.key});

  @override
  State<AdminStatsScreen> createState() => _AdminStatsScreenState();
}

// ============================================
// STATE
// ============================================

class _AdminStatsScreenState extends State<AdminStatsScreen> {
  // ============================================
  // INIT
  // ============================================

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AdminStatsProvider>().loadReport();
    });
  }

  // ============================================
  // BUILD
  // ============================================

  @override
  Widget build(BuildContext context) {
    return AdminScaffold(
      title: 'Statistiques',
      subtitle: 'Analysez vos performances',
      currentRoute: AppRoutes.adminStats,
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
    return Consumer<AdminStatsProvider>(
      builder: (context, provider, child) {
        final user = context.watch<AuthProvider>().user;
        final canExport =
            user?.isAdmin == true ||
            user?.permissions.contains('admin.reports.export') == true;
        if (provider.isLoading || provider.isGenerating) {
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
              onRetry: provider.loadReport,
            ),
          );
        }

        if (provider.currentReport == null) {
          return const SizedBox.shrink();
        }

        return RefreshIndicator(
          onRefresh: provider.loadReport,
          color: AppColors.primary,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ============================================
                // SÉLECTEUR DE PÉRIODE (SCROLLABLE HORIZONTAL)
                // ============================================
                _buildPeriodSelector(provider, canExport),

                const SizedBox(height: 20),

                // ============================================
                // CARTES DE RÉSUMÉ (GRILLE 2x2 MOBILE)
                // ============================================
                _buildSummaryCards(provider),

                const SizedBox(height: 20),

                // ============================================
                // GRAPHIQUE DES REVENUS (PLEINE LARGEUR)
                // ============================================
                _buildRevenueChart(provider),

                const SizedBox(height: 20),

                // ============================================
                // COMMANDES PAR STATUT (PLEINE LARGEUR)
                // ============================================
                _buildOrdersByStatus(provider),

                const SizedBox(height: 20),

                // ============================================
                // TOP PRODUITS (PLEINE LARGEUR)
                // ============================================
                _buildTopProducts(provider),

                const SizedBox(height: 20),

                // ============================================
                // TOP CATÉGORIES (PLEINE LARGEUR)
                // ============================================
                _buildTopCategories(provider),

                const SizedBox(height: 20),

                // ============================================
                // PAIEMENTS (PLEINE LARGEUR)
                // ============================================
                _buildPaymentsSection(provider),
              ],
            ),
          ),
        );
      },
    );
  }

  // ============================================
  // SÉLECTEUR DE PÉRIODE (SCROLLABLE)
  // ============================================

  Widget _buildPeriodSelector(AdminStatsProvider provider, bool canExport) {
    final periods = [
      {'label': "Aujourd'hui", 'period': 'today'},
      {'label': '7 jours', 'period': 'last_7_days'},
      {'label': '30 jours', 'period': 'last_30_days'},
      {'label': 'Ce mois', 'period': 'this_month'},
      {'label': 'Cette année', 'period': 'this_year'},
    ];

    return SizedBox(
      height: 42,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: periods.length + (canExport ? 1 : 0),
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          if (canExport && index == periods.length) {
            // Bouton Export à la fin
            return _buildExportButton(provider);
          }

          final p = periods[index];
          final isSelected = provider.selectedPeriod.code == p['period'];

          return Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(14),
            child: InkWell(
              onTap: () {
                // Changer la période selon le chip cliqué
                final periodCode = p['period'] as String;
                switch (periodCode) {
                  case 'today':
                    provider.loadTodayReport();
                    break;
                  case 'last_7_days':
                    provider.loadLast7DaysReport();
                    break;
                  case 'last_30_days':
                    provider.loadLast30DaysReport();
                    break;
                  case 'this_month':
                    provider.loadThisMonthReport();
                    break;
                  case 'this_year':
                    provider.loadThisYearReport();
                    break;
                }
              },

              borderRadius: BorderRadius.circular(14),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: const EdgeInsets.symmetric(horizontal: 14),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: isSelected
                      ? AppColors.primary.withValues(alpha: 0.1)
                      : AppColors.background,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: isSelected
                        ? AppColors.primary.withValues(alpha: 0.28)
                        : AppColors.borderColor,
                  ),
                ),
                child: Text(
                  p['label'] as String,
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: isSelected
                        ? AppColors.primary
                        : AppColors.textSecondary,
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  /// Bouton d'export compact.
  Widget _buildExportButton(AdminStatsProvider provider) {
    return PopupMenuButton<String>(
      onSelected: (value) async {
        if (value == 'csv') {
          await provider.exportCurrentReportToCsv();
          _showSnackBar('Export CSV généré');
        } else if (value == 'json') {
          await provider.exportCurrentReportToJson();
          _showSnackBar('Export JSON généré');
        }
      },
      itemBuilder: (context) => [
        const PopupMenuItem(
          value: 'csv',
          child: Row(
            children: [
              Icon(
                Icons.table_chart_outlined,
                size: 16,
                color: AppColors.textTertiary,
              ),
              SizedBox(width: 6),
              Text(
                'CSV',
                style: TextStyle(fontFamily: 'Poppins', fontSize: 12),
              ),
            ],
          ),
        ),
        const PopupMenuItem(
          value: 'json',
          child: Row(
            children: [
              Icon(Icons.code, size: 16, color: AppColors.textTertiary),
              SizedBox(width: 6),
              Text(
                'JSON',
                style: TextStyle(fontFamily: 'Poppins', fontSize: 12),
              ),
            ],
          ),
        ),
      ],
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: AppColors.primary,
          borderRadius: BorderRadius.circular(20),
        ),
        child: const Row(
          children: [
            Icon(Icons.download, size: 14, color: Colors.white),
            SizedBox(width: 4),
            Text(
              'Export',
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ============================================
  // CARTES DE RÉSUMÉ (GRILLE 2x2)
  // ============================================

  Widget _buildSummaryCards(AdminStatsProvider provider) {
    final report = provider.currentReport!;

    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 2,
      mainAxisSpacing: 10,
      crossAxisSpacing: 10,
      childAspectRatio: 0.98,
      children: [
        AdminStatCard(
          label: 'Revenu Total',
          value: report.totalRevenueFormatted,
          icon: Icons.payments_outlined,
          iconBackgroundColor: AppColors.successLight,
          iconColor: AppColors.success,
          variation: report.revenueChange,
          isPositiveVariation: report.revenueChange >= 0,
          variationLabel: report.comparisonType.displayName,
        ),
        AdminStatCard(
          label: 'Commandes',
          value: '${report.totalOrders}',
          icon: Icons.receipt_long_outlined,
          iconBackgroundColor: AppColors.infoLight,
          iconColor: AppColors.info,
          variation: report.ordersChange,
          isPositiveVariation: report.ordersChange >= 0,
          variationLabel: report.comparisonType.displayName,
        ),
        AdminStatCard(
          label: 'Clients',
          value: '${report.totalCustomers}',
          icon: Icons.people_outline,
          iconBackgroundColor: AppColors.warningLight,
          iconColor: AppColors.warning,
          variation: report.customersChange,
          isPositiveVariation: report.customersChange >= 0,
          variationLabel: report.comparisonType.displayName,
        ),
        AdminStatCard(
          label: 'Panier Moyen',
          value: report.averageOrderValueFormatted,
          icon: Icons.shopping_cart_outlined,
          iconBackgroundColor: const Color(AppColors.surfaceMuted),
          iconColor: const Color(AppColors.textSecondary),
          variation: report.averageOrderChange,
          isPositiveVariation: report.averageOrderChange >= 0,
          variationLabel: report.comparisonType.displayName,
        ),
      ],
    );
  }

  // ============================================
  // GRAPHIQUE DES REVENUS (PLEINE LARGEUR)
  // ============================================

  Widget _buildRevenueChart(AdminStatsProvider provider) {
    final report = provider.currentReport!;
    final isYearly =
        provider.selectedPeriod == SalesReportPeriod.thisYear ||
        provider.selectedPeriod == SalesReportPeriod.lastYear;
    final revenueData = isYearly
        ? provider.revenueByMonth
        : provider.revenueByDay;

    return _buildSectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Revenus',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: AppColors.primarySoft,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  provider.currentReport?.periodName ?? '',
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            report.totalRevenueFormatted,
            style: const TextStyle(
              fontFamily: 'Poppins',
              fontSize: 22,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
              height: 1.2,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Chiffre d’affaires sur la période',
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 11,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 18),
          AdminRevenueChart(
            data: revenueData,
            labelKey: isYearly ? 'month' : 'date',
            currency: report.currency,
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: const BoxDecoration(
                  color: AppColors.primary,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 7),
              const Text(
                'Revenus',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 10,
                  color: AppColors.textSecondary,
                ),
              ),
              const Spacer(),
              Text(
                '${revenueData.length} ${isYearly ? 'mois' : 'jours'}',
                style: const TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 10,
                  color: AppColors.textTertiary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSectionCard({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.borderColor),
        boxShadow: AppColors.cardShadow,
      ),
      child: child,
    );
  }

  // ============================================
  // COMMANDES PAR STATUT (PLEINE LARGEUR)
  // ============================================

  Widget _buildOrdersByStatus(AdminStatsProvider provider) {
    return _buildSectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Commandes par statut',
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 12),
          if (provider.ordersByStatus.isEmpty)
            const Padding(
              padding: EdgeInsets.all(16),
              child: Center(
                child: Text(
                  'Aucune donnée',
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 12,
                    color: AppColors.textTertiary,
                  ),
                ),
              ),
            )
          else
            ...provider.ordersByStatus.entries.take(5).map((entry) {
              return _buildStatusRow(
                label: entry.key,
                count: entry.value,
                total: provider.currentReport?.totalOrders ?? 0,
              );
            }),
        ],
      ),
    );
  }

  /// Ligne de statut avec barre.
  Widget _buildStatusRow({
    required String label,
    required int count,
    required int total,
  }) {
    final percentage = total > 0 ? (count / total) * 100 : 0.0;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text(
                  label,
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '$count (${percentage.toStringAsFixed(1)}%)',
                style: const TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Container(
            height: 6,
            decoration: BoxDecoration(
              color: AppColors.surfaceAlt,
              borderRadius: BorderRadius.circular(3),
            ),
            child: FractionallySizedBox(
              alignment: Alignment.centerLeft,
              widthFactor: (percentage / 100).clamp(0, 1).toDouble(),
              child: Container(
                decoration: BoxDecoration(
                  gradient: AppColors.primaryGradient,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ============================================
  // TOP PRODUITS (PLEINE LARGEUR)
  // ============================================

  Widget _buildTopProducts(AdminStatsProvider provider) {
    return _buildSectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Top Produits',
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 10),
          if (provider.topProducts.isEmpty)
            const Padding(
              padding: EdgeInsets.all(16),
              child: Center(
                child: Text(
                  'Aucun produit',
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 12,
                    color: AppColors.textTertiary,
                  ),
                ),
              ),
            )
          else
            ...provider.topProducts.take(5).map((product) {
              final rawRevenue = product['revenue'];
              final currency = provider.currentReport?.currency ?? 'FCFA';
              final revenue = rawRevenue is num
                  ? '${NumberFormat.decimalPattern('fr_FR').format(rawRevenue)} $currency'
                  : '${rawRevenue ?? 0} $currency';
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 9),
                child: Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: AppColors.primarySoft,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.inventory_2_outlined,
                        size: 17,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        product['name'] ?? 'Produit',
                        style: const TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        revenue,
                        style: const TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }

  // ============================================
  // TOP CATÉGORIES (PLEINE LARGEUR)
  // ============================================

  Widget _buildTopCategories(AdminStatsProvider provider) {
    return _buildSectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Top Catégories',
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 10),
          if (provider.topCategories.isEmpty)
            const Padding(
              padding: EdgeInsets.all(16),
              child: Center(
                child: Text(
                  'Aucune catégorie',
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 12,
                    color: AppColors.textTertiary,
                  ),
                ),
              ),
            )
          else
            ...provider.topCategories.take(5).map((category) {
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 9),
                child: Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: AppColors.infoLight,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.category_outlined,
                        size: 17,
                        color: AppColors.info,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        category['name'] ?? 'Catégorie',
                        style: const TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '${category['orders'] ?? 0} cmd',
                      style: const TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: AppColors.info,
                      ),
                    ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }

  // ============================================
  // PAIEMENTS (PLEINE LARGEUR)
  // ============================================

  Widget _buildPaymentsSection(AdminStatsProvider provider) {
    return _buildSectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Méthodes de paiement',
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 10),
          if (provider.paymentsByMethod.isEmpty)
            const Padding(
              padding: EdgeInsets.all(16),
              child: Center(
                child: Text(
                  'Aucune donnée',
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 12,
                    color: AppColors.textTertiary,
                  ),
                ),
              ),
            )
          else
            ...provider.paymentsByMethod.entries.take(5).map((entry) {
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: AppColors.successLight,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.account_balance_wallet_outlined,
                        size: 17,
                        color: AppColors.success,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        entry.key,
                        style: const TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.successLight,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        '${entry.value}',
                        style: const TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppColors.successDark,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }

  // ============================================
  // HELPERS
  // ============================================

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: AppColors.success,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}
