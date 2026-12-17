// ============================================
// PAGE : AdminSalesReportScreen
// ============================================
// Écran de rapport de ventes - Design mobile optimisé.
// Structure verticale empilée (pas de Row web).
// ============================================

// ============================================
// IMPORTS
// ============================================

// Flutter
import 'dart:io';
import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:logefacile/core/constants/app_colors.dart';
import 'package:provider/provider.dart';
import 'package:path_provider/path_provider.dart';

// Core
import '../../../../core/constants/app_colors.dart';
import '../../../../core/services/file_download_service.dart';
import '../../../../routes/app_routes.dart';
import '../../domain/entities/sales_report.dart';
import '../../../auth/presentation/providers/auth_provider.dart';

// Providers (même feature admin)
import '../providers/admin_stats_provider.dart';

// Widgets (même feature admin)
import '../widgets/admin_scaffold.dart';
import '../widgets/admin_loading_state.dart';
import '../widgets/admin_error_state.dart';

// ============================================
// PAGE PRINCIPALE
// ============================================

/// Écran de rapport de ventes mobile.
///
/// Affiche :
/// - Résumé financier en grille 2x3
/// - Répartition des commandes en grille
/// - Analyse des clients en grille 2x2
/// - Analyse des produits en grille 2x2
class AdminSalesReportScreen extends StatefulWidget {
  const AdminSalesReportScreen({super.key});

  @override
  State<AdminSalesReportScreen> createState() => _AdminSalesReportScreenState();
}

// ============================================
// STATE
// ============================================

class _AdminSalesReportScreenState extends State<AdminSalesReportScreen> {
  bool _isExporting = false;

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
      title: 'Rapport de ventes',
      subtitle: 'Analyse détaillée',
      currentRoute: AppRoutes.adminSalesReport,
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

        final report = provider.currentReport;
        if (report == null) return const SizedBox.shrink();

        return SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ============================================
              // PÉRIODE + EXPORT
              // ============================================
              _buildPeriodHeader(provider, canExport),

              const SizedBox(height: 18),

              _buildRevenueOverview(report),

              const SizedBox(height: 18),

              _buildRevenueChart(report),

              const SizedBox(height: 18),

              // ============================================
              // DÉTAIL FINANCIER
              // ============================================
              _buildFinancialSummary(report),

              const SizedBox(height: 16),

              // ============================================
              // RÉPARTITION DES COMMANDES (GRILLE)
              // ============================================
              _buildOrdersBreakdown(report),

              const SizedBox(height: 16),

              // ============================================
              // ANALYSE DES CLIENTS (GRILLE 2x2)
              // ============================================
              _buildCustomerAnalysis(report),

              const SizedBox(height: 16),

              // ============================================
              // ANALYSE DES PRODUITS (GRILLE 2x2)
              // ============================================
              _buildProductAnalysis(report),
            ],
          ),
        );
      },
    );
  }

  // ============================================
  // EN-TÊTE : PÉRIODE + EXPORT
  // ============================================

  Widget _buildPeriodHeader(AdminStatsProvider provider, bool canExport) {
    final report = provider.currentReport!;
    return Column(
      children: [
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: () => _chooseReportPeriod(provider),
            icon: const Icon(Icons.calendar_month_outlined),
            label: Text(
              report.periodFormatted,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            style: OutlinedButton.styleFrom(
              alignment: Alignment.centerLeft,
              foregroundColor: AppColors.primary,
              side: const BorderSide(color: AppColors.primary),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ),
        if (canExport) ...[
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: _buildExportButton(
                  label: 'CSV',
                  icon: Icons.table_chart_outlined,
                  color: AppColors.success,
                  onTap: _isExporting
                      ? null
                      : () => _exportReport(provider, 'csv'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildExportButton(
                  label: 'JSON',
                  icon: Icons.code,
                  color: AppColors.primary,
                  onTap: _isExporting
                      ? null
                      : () => _exportReport(provider, 'json'),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }

  /// Bouton d'export.
  Widget _buildExportButton({
    required String label,
    required IconData icon,
    required Color color,
    required VoidCallback? onTap,
  }) {
    return Material(
      color: onTap == null ? AppColors.textLight : color,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (_isExporting)
                const SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              else
                Icon(icon, size: 14, color: Colors.white),
              const SizedBox(width: 4),
              Text(
                label,
                style: const TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _chooseReportPeriod(AdminStatsProvider provider) async {
    final report = provider.currentReport;
    if (report == null) return;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final start = DateTime(
      report.startDate.year,
      report.startDate.month,
      report.startDate.day,
    );
    final reportEnd = DateTime(
      report.endDate.year,
      report.endDate.month,
      report.endDate.day,
    );
    final initialStart = start.isAfter(today) ? today : start;
    final initialEnd = reportEnd.isAfter(today) ? today : reportEnd;
    final initialRange = DateTimeRange(
      start: initialStart.isAfter(initialEnd) ? initialEnd : initialStart,
      end: initialEnd.isBefore(initialStart) ? initialStart : initialEnd,
    );

    final selected = await showDateRangePicker(
      context: context,
      firstDate: start.isBefore(DateTime(2018)) ? start : DateTime(2018),
      lastDate: today,
      initialDateRange: initialRange,
      helpText: 'Choisir la période du rapport',
      saveText: 'Appliquer',
    );
    if (selected == null || !mounted) return;

    await provider.generateCustomReport(
      startDate: selected.start,
      endDate: DateTime(
        selected.end.year,
        selected.end.month,
        selected.end.day,
        23,
        59,
        59,
      ),
    );
  }

  Future<void> _exportReport(AdminStatsProvider provider, String format) async {
    if (_isExporting) return;
    setState(() => _isExporting = true);
    try {
      final contents = format == 'csv'
          ? await provider.exportCurrentReportToCsv()
          : await provider.exportCurrentReportToJson();
      if (contents == null || contents.isEmpty) {
        throw StateError('Aucun rapport disponible pour l’export.');
      }

      final directory = await getTemporaryDirectory();
      final file = File(
        '${directory.path}${Platform.pathSeparator}'
        'rapport-ventes-${DateTime.now().millisecondsSinceEpoch}.$format',
      );
      await file.writeAsString(contents, flush: true);

      final shared = await FileDownloadService().shareFile(
        file: file,
        subject: 'Rapport de ventes ShopPro ($format)',
      );
      if (!shared) _showMessage('Le partage du fichier a été annulé.');
    } catch (error) {
      _showMessage('Impossible de préparer le fichier : $error');
    } finally {
      if (mounted) setState(() => _isExporting = false);
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Widget _buildRevenueOverview(SalesReport report) {
    final isUp = report.revenueChange >= 0;

    return Column(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(AppColors.black), Color(AppColors.accent)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: AppColors.primary.withValues(alpha: 0.18),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Stack(
            children: [
              Positioned(
                right: -28,
                top: -38,
                child: Container(
                  width: 128,
                  height: 128,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withValues(alpha: 0.07),
                  ),
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Chiffre d’affaires',
                          style: TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: Color(0xFFDCE8FF),
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              isUp
                                  ? Icons.trending_up_rounded
                                  : Icons.trending_down_rounded,
                              size: 14,
                              color: isUp
                                  ? const Color(0xFFB7F7DA)
                                  : const Color(0xFFFFD1D1),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              report.revenueChangeFormatted,
                              style: TextStyle(
                                fontFamily: 'Poppins',
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: isUp
                                    ? const Color(0xFFB7F7DA)
                                    : const Color(0xFFFFD1D1),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      report.totalRevenueFormatted,
                      style: const TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 29,
                        height: 1.2,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'vs ${report.comparisonType.displayName.toLowerCase()}',
                    style: const TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 10,
                      color: Color(0xFFDCE8FF),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _buildOverviewMetric(
                label: 'Commandes',
                value: '${report.totalOrders}',
                icon: Icons.shopping_bag_outlined,
                color: AppColors.primary,
                change: report.ordersChange,
              ),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: _buildOverviewMetric(
                label: 'Clients actifs',
                value: '${report.activeCustomers}',
                icon: Icons.people_outline,
                color: const Color(AppColors.textSecondary),
                change: report.customersChange,
              ),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: _buildOverviewMetric(
                label: 'Panier moyen',
                value: report.averageOrderValueFormatted,
                icon: Icons.receipt_long_outlined,
                color: AppColors.warning,
                change: report.averageOrderChange,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildOverviewMetric({
    required String label,
    required String value,
    required IconData icon,
    required Color color,
    required double change,
  }) {
    final positive = change >= 0;
    return Container(
      height: 104,
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borderColor),
        boxShadow: AppColors.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: color),
              const Spacer(),
              Icon(
                positive
                    ? Icons.arrow_upward_rounded
                    : Icons.arrow_downward_rounded,
                size: 12,
                color: positive ? AppColors.success : AppColors.error,
              ),
            ],
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              maxLines: 1,
              style: const TextStyle(
                fontFamily: 'Poppins',
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontFamily: 'Poppins',
              fontSize: 9,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRevenueChart(SalesReport report) {
    final points = _getChartPoints(report);
    final maxValue = points.isEmpty
        ? 0.0
        : points.map((point) => point.value).reduce((a, b) => a > b ? a : b);
    final interval = maxValue <= 0 ? 1.0 : maxValue / 4;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.borderColor),
        boxShadow: AppColors.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Évolution des ventes',
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    SizedBox(height: 3),
                    Text(
                      'Revenus selon la période',
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 10,
                        color: AppColors.textTertiary,
                      ),
                    ),
                  ],
                ),
              ),
              const _RevenueChartLegend(),
            ],
          ),
          const SizedBox(height: 18),
          if (points.length < 2)
            const SizedBox(
              height: 175,
              child: Center(
                child: Text(
                  'Pas assez de données pour afficher la tendance',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 11,
                    color: AppColors.textTertiary,
                  ),
                ),
              ),
            )
          else
            SizedBox(
              height: 190,
              child: LineChart(
                LineChartData(
                  minX: 0,
                  maxX: (points.length - 1).toDouble(),
                  minY: 0,
                  maxY: maxValue <= 0 ? 1 : maxValue * 1.2,
                  gridData: FlGridData(
                    show: true,
                    drawVerticalLine: false,
                    horizontalInterval: interval,
                    getDrawingHorizontalLine: (_) => FlLine(
                      color: AppColors.borderColor.withValues(alpha: 0.75),
                      strokeWidth: 1,
                      dashArray: [4, 4],
                    ),
                  ),
                  borderData: FlBorderData(show: false),
                  titlesData: FlTitlesData(
                    topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 40,
                        interval: interval,
                        getTitlesWidget: (value, meta) => SideTitleWidget(
                          meta: meta,
                          space: 7,
                          child: Text(
                            _formatCompactAmount(value),
                            style: const TextStyle(
                              fontFamily: 'Poppins',
                              fontSize: 8,
                              color: AppColors.textTertiary,
                            ),
                          ),
                        ),
                      ),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 25,
                        interval: math
                            .max(1, (points.length / 4).ceil())
                            .toDouble(),
                        getTitlesWidget: (value, meta) {
                          final index = value.round();
                          final labelStep = math.max(
                            1,
                            (points.length / 4).ceil(),
                          );
                          if (index < 0 ||
                              index >= points.length ||
                              (index != points.length - 1 &&
                                  index % labelStep != 0)) {
                            return const SizedBox.shrink();
                          }
                          return SideTitleWidget(
                            meta: meta,
                            space: 7,
                            child: Text(
                              points[index].label,
                              style: const TextStyle(
                                fontFamily: 'Poppins',
                                fontSize: 8,
                                color: AppColors.textTertiary,
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                  lineTouchData: LineTouchData(
                    touchTooltipData: LineTouchTooltipData(
                      getTooltipItems: (spots) => spots
                          .map(
                            (spot) => LineTooltipItem(
                              '${_formatAmount(spot.y, report.currency)}\n'
                              '${points[spot.x.round()].label}',
                              const TextStyle(
                                fontFamily: 'Poppins',
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                                color: Colors.white,
                              ),
                            ),
                          )
                          .toList(),
                    ),
                  ),
                  lineBarsData: [
                    LineChartBarData(
                      spots: [
                        for (var index = 0; index < points.length; index++)
                          FlSpot(index.toDouble(), points[index].value),
                      ],
                      isCurved: true,
                      curveSmoothness: 0.25,
                      color: AppColors.primary,
                      barWidth: 3,
                      isStrokeCapRound: true,
                      dotData: const FlDotData(show: false),
                      belowBarData: BarAreaData(
                        show: true,
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            AppColors.primary.withValues(alpha: 0.2),
                            AppColors.primary.withValues(alpha: 0.01),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                duration: const Duration(milliseconds: 450),
                curve: Curves.easeOutCubic,
              ),
            ),
        ],
      ),
    );
  }

  List<_RevenuePoint> _getChartPoints(SalesReport report) {
    final data = report.revenueByDay.isNotEmpty
        ? report.revenueByDay
        : report.revenueByWeek.isNotEmpty
        ? report.revenueByWeek
        : report.revenueByMonth;
    return data.map((item) {
      final rawLabel =
          item['label'] ??
          item['date'] ??
          item['day'] ??
          item['week'] ??
          item['month'] ??
          '';
      final parsedDate = rawLabel is DateTime
          ? rawLabel
          : DateTime.tryParse(rawLabel.toString());
      final label = parsedDate == null
          ? rawLabel.toString()
          : '${parsedDate.day.toString().padLeft(2, '0')}/${parsedDate.month.toString().padLeft(2, '0')}';
      final rawValue = item['revenue'] ?? item['amount'] ?? item['value'] ?? 0;
      final value = rawValue is num
          ? rawValue.toDouble()
          : double.tryParse(rawValue.toString()) ?? 0;
      return _RevenuePoint(label: label, value: value);
    }).toList();
  }

  String _formatCompactAmount(double value) {
    if (value >= 1000000) return '${(value / 1000000).toStringAsFixed(1)}M';
    if (value >= 1000) return '${(value / 1000).toStringAsFixed(0)}k';
    return value.round().toString();
  }

  String _formatAmount(double value, String currency) {
    final formatted = value.round().toString().replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (_) => ' ',
    );
    return '$formatted $currency';
  }

  // ============================================
  // RÉSUMÉ FINANCIER
  // ============================================

  Widget _buildFinancialSummary(dynamic report) {
    final items = [
      {
        'label': 'Revenu Total',
        'value': report.totalRevenueFormatted,
        'icon': Icons.payments_outlined,
        'color': AppColors.success,
        'bgColor': AppColors.successLight,
      },
      {
        'label': 'Revenu Net',
        'value': report.netRevenueFormatted,
        'icon': Icons.account_balance_outlined,
        'color': AppColors.primary,
        'bgColor': AppColors.infoLight,
      },
      {
        'label': 'Taxes',
        'value': report.taxRevenueFormatted,
        'icon': Icons.percent,
        'color': AppColors.warning,
        'bgColor': AppColors.warningLight,
      },
      {
        'label': 'Livraison',
        'value': report.shippingRevenueFormatted,
        'icon': Icons.local_shipping_outlined,
        'color': AppColors.info,
        'bgColor': AppColors.infoLight,
      },
      {
        'label': 'Remises',
        'value': report.discountAmountFormatted,
        'icon': Icons.local_offer_outlined,
        'color': const Color(AppColors.textSecondary),
        'bgColor': const Color(AppColors.surfaceMuted),
      },
      {
        'label': 'Remboursements',
        'value': report.refundAmountFormatted,
        'icon': Icons.replay,
        'color': AppColors.error,
        'bgColor': AppColors.errorLight,
      },
    ];

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.borderColor),
        boxShadow: AppColors.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Résumé financier',
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 12),
          GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: 2,
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            childAspectRatio: 2.2,
            children: items.map((item) {
              return Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.surfaceAlt,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        color: item['bgColor'] as Color,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Icon(
                        item['icon'] as IconData,
                        size: 14,
                        color: item['color'] as Color,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            item['value'] as String,
                            style: const TextStyle(
                              fontFamily: 'Poppins',
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textPrimary,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            item['label'] as String,
                            style: const TextStyle(
                              fontFamily: 'Poppins',
                              fontSize: 9,
                              fontWeight: FontWeight.w400,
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
            }).toList(),
          ),
        ],
      ),
    );
  }

  // ============================================
  // RÉPARTITION DES COMMANDES
  // ============================================

  Widget _buildOrdersBreakdown(dynamic report) {
    final stats = [
      {'label': 'Total', 'value': report.totalOrders, 'color': AppColors.info},
      {
        'label': 'Payées',
        'value': report.paidOrders,
        'color': AppColors.success,
      },
      {
        'label': 'En attente',
        'value': report.pendingOrders,
        'color': AppColors.warning,
      },
      {
        'label': 'Annulées',
        'value': report.cancelledOrders,
        'color': AppColors.error,
      },
      {
        'label': 'Livrées',
        'value': report.deliveredOrders,
        'color': AppColors.primary,
      },
    ];

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.borderColor),
        boxShadow: AppColors.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Répartition des commandes',
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: stats.map((stat) {
              return Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: (stat['color'] as Color).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '${stat['value']}',
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: stat['color'] as Color,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      stat['label'] as String,
                      style: const TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 10,
                        fontWeight: FontWeight.w400,
                        color: AppColors.textTertiary,
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 10),
          // Taux en Wrap
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              _buildRatePill(
                label: 'Paiement',
                value: report.paidOrdersRateFormatted,
                color: AppColors.success,
              ),
              _buildRatePill(
                label: 'Annulation',
                value: report.cancelledOrdersRateFormatted,
                color: AppColors.error,
              ),
              _buildRatePill(
                label: 'Livraison',
                value: report.deliveredOrdersRateFormatted,
                color: AppColors.primary,
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Pilule de taux compacte.
  Widget _buildRatePill({
    required String label,
    required String value,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            value,
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          const SizedBox(width: 3),
          Text(
            label,
            style: const TextStyle(
              fontFamily: 'Poppins',
              fontSize: 9,
              fontWeight: FontWeight.w400,
              color: AppColors.textTertiary,
            ),
          ),
        ],
      ),
    );
  }

  // ============================================
  // ANALYSE DES CLIENTS (GRILLE 2x2)
  // ============================================

  Widget _buildCustomerAnalysis(dynamic report) {
    final customers = [
      {
        'label': 'Total',
        'value': report.totalCustomers,
        'icon': Icons.people_outline,
        'color': AppColors.info,
      },
      {
        'label': 'Nouveaux',
        'value': report.newCustomers,
        'icon': Icons.person_add_outlined,
        'color': AppColors.success,
      },
      {
        'label': 'Actifs',
        'value': report.activeCustomers,
        'icon': Icons.person_outline,
        'color': AppColors.primary,
      },
      {
        'label': 'Fidèles',
        'value': report.loyalCustomers,
        'icon': Icons.star_outline,
        'color': AppColors.warning,
      },
    ];

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.borderColor),
        boxShadow: AppColors.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Analyse des clients',
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 10),
          GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: 2,
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            childAspectRatio: 2.5,
            children: customers.map((c) {
              return Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.surfaceAlt,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    Icon(
                      c['icon'] as IconData,
                      size: 18,
                      color: c['color'] as Color,
                    ),
                    const SizedBox(width: 8),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          '${c['value']}',
                          style: const TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        Text(
                          c['label'] as String,
                          style: const TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 9,
                            fontWeight: FontWeight.w400,
                            color: AppColors.textTertiary,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 8),
          // Taux en Wrap
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              _buildRatePill(
                label: 'Rétention',
                value: report.retentionRateFormatted,
                color: AppColors.success,
              ),
              _buildRatePill(
                label: 'Commandes payées',
                value: '${report.paidOrdersRate.toStringAsFixed(1)}%',
                color: AppColors.info,
              ),
              _buildRatePill(
                label: 'Commandes annulées',
                value: '${report.cancelledOrdersRate.toStringAsFixed(1)}%',
                color: AppColors.error,
              ),
              _buildRatePill(
                label: 'Articles/cmd',
                value: report.averageItemsPerOrder.toStringAsFixed(1),
                color: AppColors.warning,
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ============================================
  // ANALYSE DES PRODUITS (GRILLE 2x2)
  // ============================================

  Widget _buildProductAnalysis(dynamic report) {
    final products = [
      {
        'label': 'Articles vendus',
        'value': report.totalItemsSold,
        'icon': Icons.inventory_2_outlined,
        'color': AppColors.info,
      },
      {
        'label': 'Produits actifs',
        'value': report.activeProducts,
        'icon': Icons.check_circle_outline,
        'color': AppColors.success,
      },
      {
        'label': 'Rupture',
        'value': report.outOfStockProducts,
        'icon': Icons.cancel_outlined,
        'color': AppColors.error,
      },
      {
        'label': 'Top produit',
        'value': report.topProductFormatted,
        'icon': Icons.emoji_events_outlined,
        'color': AppColors.warning,
      },
    ];

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.borderColor),
        boxShadow: AppColors.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Analyse des produits',
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 10),
          GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: 2,
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            childAspectRatio: 2.5,
            children: products.map((p) {
              return Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.surfaceAlt,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    Icon(
                      p['icon'] as IconData,
                      size: 18,
                      color: p['color'] as Color,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            '${p['value']}',
                            style: const TextStyle(
                              fontFamily: 'Poppins',
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textPrimary,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            p['label'] as String,
                            style: const TextStyle(
                              fontFamily: 'Poppins',
                              fontSize: 9,
                              fontWeight: FontWeight.w400,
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
            }).toList(),
          ),
          if (report.topProducts.isNotEmpty) ...[
            const SizedBox(height: 14),
            const Text(
              'Meilleures ventes',
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            ...report.topProducts.take(5).toList().asMap().entries.map((entry) {
              final item = entry.value;
              final name = _firstText(item, ['name', 'product_name', 'title']);
              final quantity = _firstNumber(item, [
                'quantity',
                'quantity_sold',
                'units_sold',
              ]);
              final revenue = _firstNumber(item, [
                'revenue',
                'total_revenue',
                'amount',
              ]);
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 7),
                child: Row(
                  children: [
                    Container(
                      width: 28,
                      height: 28,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: entry.key == 0
                            ? AppColors.warningLight
                            : AppColors.surfaceAlt,
                        borderRadius: BorderRadius.circular(9),
                      ),
                      child: Text(
                        '${entry.key + 1}',
                        style: TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: entry.key == 0
                              ? AppColors.warningDark
                              : AppColors.textSecondary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 9),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            name.isEmpty ? 'Produit sans nom' : name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontFamily: 'Poppins',
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          Text(
                            '${quantity.round()} vendus',
                            style: const TextStyle(
                              fontFamily: 'Poppins',
                              fontSize: 9,
                              color: AppColors.textTertiary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      _formatAmount(revenue, report.currency),
                      style: const TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 9,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
        ],
      ),
    );
  }

  String _firstText(Map<String, dynamic> item, List<String> keys) {
    for (final key in keys) {
      final value = item[key];
      if (value != null && value.toString().trim().isNotEmpty) {
        return value.toString().trim();
      }
    }
    return '';
  }

  double _firstNumber(Map<String, dynamic> item, List<String> keys) {
    for (final key in keys) {
      final value = item[key];
      if (value is num) return value.toDouble();
      if (value != null) {
        final parsed = double.tryParse(value.toString());
        if (parsed != null) return parsed;
      }
    }
    return 0;
  }
}

class _RevenuePoint {
  const _RevenuePoint({required this.label, required this.value});

  final String label;
  final double value;
}

class _RevenueChartLegend extends StatelessWidget {
  const _RevenueChartLegend();

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: const BoxDecoration(
            color: AppColors.primary,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 5),
        const Text(
          'Revenus',
          style: TextStyle(
            fontFamily: 'Poppins',
            fontSize: 10,
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }
}
