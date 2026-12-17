import 'package:flutter/material.dart';
import 'package:logefacile/core/constants/app_colors.dart';
import 'package:provider/provider.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../routes/app_routes.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../data/sources/admin_marketplace_report_api.dart';
import '../widgets/admin_error_state.dart';
import '../widgets/admin_loading_state.dart';
import '../widgets/admin_scaffold.dart';
import '../widgets/admin_stat_card.dart';

enum _MarketplaceReport {
  sellers('Vendeurs', 'sellers'),
  products('Produits', 'products'),
  customers('Clients', 'customers'),
  operations('Opérations', 'operations');

  const _MarketplaceReport(this.label, this.endpoint);

  final String label;
  final String endpoint;
}

class AdminMarketplaceReportsScreen extends StatefulWidget {
  const AdminMarketplaceReportsScreen({super.key, this.api});

  final AdminMarketplaceReportApi? api;

  @override
  State<AdminMarketplaceReportsScreen> createState() =>
      _AdminMarketplaceReportsScreenState();
}

class _AdminMarketplaceReportsScreenState
    extends State<AdminMarketplaceReportsScreen> {
  late final AdminMarketplaceReportApi _api =
      widget.api ?? AdminMarketplaceReportApi();
  _MarketplaceReport _selected = _MarketplaceReport.sellers;
  DateTimeRange _period = DateTimeRange(
    start: DateTime.now().subtract(const Duration(days: 29)),
    end: DateTime.now(),
  );
  Map<String, dynamic>? _data;
  Object? _error;
  bool _loading = true;
  int _requestId = 0;
  int _page = 1;
  int _lastPage = 1;
  int _totalRows = 0;
  List<_MarketplaceReport> _availableReports = _MarketplaceReport.values;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final user = context.read<AuthProvider>().user;
      final available = <_MarketplaceReport>[
        if (user?.isAdmin == true ||
            user?.permissions.contains('admin.reports.financial') == true) ...[
          _MarketplaceReport.sellers,
          _MarketplaceReport.products,
          _MarketplaceReport.customers,
        ],
        if (user?.isAdmin == true ||
            user?.permissions.contains('admin.reports.view') == true)
          _MarketplaceReport.operations,
      ];
      setState(() {
        _availableReports = available;
        if (!available.contains(_selected) && available.isNotEmpty) {
          _selected = available.first;
        }
      });
      _load();
    });
  }

  Future<void> _load() async {
    final requestId = ++_requestId;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await _api.getReport(
        report: _selected.endpoint,
        startDate: _period.start,
        endDate: _period.end,
        page: _page,
      );
      if (!mounted || requestId != _requestId) return;
      setState(() {
        _data = data;
        final paginator = data['rows'];
        if (paginator is Map) {
          _page = (paginator['current_page'] as num?)?.toInt() ?? _page;
          _lastPage = (paginator['last_page'] as num?)?.toInt() ?? 1;
          _totalRows = (paginator['total'] as num?)?.toInt() ?? 0;
        } else {
          _page = 1;
          _lastPage = 1;
          _totalRows = 0;
        }
        _loading = false;
      });
    } catch (error) {
      if (!mounted || requestId != _requestId) return;
      setState(() {
        _error = error;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AdminScaffold(
      title: 'Rapports marketplace',
      subtitle: 'Analyse par vendeur, produit, client et opérations',
      currentRoute: AppRoutes.adminMarketplaceReports,
      onNavigate: (route) {
        if (route.isNotEmpty) Navigator.of(context).pushNamed(route);
      },
      onNotificationsTap: () =>
          Navigator.of(context).pushNamed(AppRoutes.adminNotifications),
      onLogout: () {},
      child: _buildContent(),
    );
  }

  Widget _buildContent() {
    if (_loading && _data == null) {
      return const Center(
        child: AdminLoadingState(type: AdminLoadingType.list, itemCount: 4),
      );
    }
    if (_error != null && _data == null) {
      return AdminErrorState(message: '$_error', onRetry: _load);
    }

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _buildReportIntro(),
          const SizedBox(height: 16),
          _buildPeriodControl(),
          const SizedBox(height: 10),
          _buildQuickPeriods(),
          const SizedBox(height: 14),
          SizedBox(
            height: 44,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _availableReports.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final report = _availableReports[index];
                return ChoiceChip(
                  label: Text(report.label),
                  selected: _selected == report,
                  showCheckmark: false,
                  selectedColor: AppColors.infoLight,
                  labelStyle: TextStyle(
                    color: _selected == report
                        ? AppColors.primary
                        : AppColors.textSecondary,
                    fontWeight: _selected == report
                        ? FontWeight.w600
                        : FontWeight.w400,
                  ),
                  side: BorderSide(
                    color: _selected == report
                        ? AppColors.primary.withValues(alpha: 0.35)
                        : AppColors.borderColor,
                  ),
                  onSelected: (_) {
                    setState(() {
                      _selected = report;
                      _data = null;
                      _page = 1;
                    });
                    _load();
                  },
                );
              },
            ),
          ),
          const SizedBox(height: 16),
          if (_loading)
            const LinearProgressIndicator()
          else if (_error != null)
            AdminErrorState(message: '$_error', onRetry: _load)
          else if (_data != null)
            _buildReport(_selected, _data!),
        ],
      ),
    );
  }

  Widget _buildPeriodControl() {
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        onPressed: _choosePeriod,
        icon: const Icon(Icons.date_range_outlined),
        label: Text(
          '${_formatDate(_period.start)} – ${_formatDate(_period.end)}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.primary,
          side: const BorderSide(color: AppColors.primary),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
    );
  }

  Widget _buildReportIntro() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.primaryDark, Color(AppColors.accent)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: AppColors.elevatedShadow,
      ),
      child: Stack(
        children: [
          Positioned(
            right: -12,
            top: -18,
            child: Icon(
              Icons.insights_rounded,
              size: 108,
              color: Colors.white.withValues(alpha: 0.08),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: const Text(
                  'ANALYSE MARKETPLACE',
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 1,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Les chiffres clés de votre activité',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  color: Colors.white,
                  fontSize: 19,
                  fontWeight: FontWeight.w700,
                  height: 1.3,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                'Explorez les performances et les opérations sur la période choisie.',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  color: Colors.white.withValues(alpha: 0.84),
                  fontSize: 12,
                  height: 1.5,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildQuickPeriods() {
    final now = DateTime.now();
    final periods = [('7 jours', 7), ('30 jours', 30), ('90 jours', 90)];

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: periods.map((period) {
        final rangeStart = DateTime(
          now.year,
          now.month,
          now.day,
        ).subtract(Duration(days: period.$2 - 1));
        final isSelected =
            _period.start.year == rangeStart.year &&
            _period.start.month == rangeStart.month &&
            _period.start.day == rangeStart.day &&
            _period.end.year == now.year &&
            _period.end.month == now.month &&
            _period.end.day == now.day;

        return ChoiceChip(
          label: Text(period.$1),
          selected: isSelected,
          showCheckmark: false,
          onSelected: (_) => _setQuickPeriod(period.$2),
          labelStyle: TextStyle(
            fontFamily: 'Poppins',
            color: isSelected ? Colors.white : AppColors.textSecondary,
            fontSize: 11,
            fontWeight: FontWeight.w600,
          ),
          backgroundColor: AppColors.background,
          selectedColor: AppColors.primary,
          side: BorderSide(
            color: isSelected ? AppColors.primary : AppColors.borderColor,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(999),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        );
      }).toList(),
    );
  }

  void _setQuickPeriod(int days) {
    final now = DateTime.now();
    setState(() {
      _period = DateTimeRange(
        start: DateTime(
          now.year,
          now.month,
          now.day,
        ).subtract(Duration(days: days - 1)),
        end: now,
      );
      _page = 1;
      _data = null;
    });
    _load();
  }

  Future<void> _choosePeriod() async {
    final selected = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2018),
      lastDate: DateTime.now(),
      initialDateRange: _period,
      helpText: 'Période du rapport (366 jours maximum)',
    );
    if (selected == null || !mounted) return;
    if (selected.end.difference(selected.start).inDays > 366) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('La période ne peut pas dépasser 366 jours.'),
        ),
      );
      return;
    }
    setState(() {
      _period = selected;
      _page = 1;
      _data = null;
    });
    _load();
  }

  Widget _buildReport(_MarketplaceReport report, Map<String, dynamic> data) {
    switch (report) {
      case _MarketplaceReport.sellers:
      case _MarketplaceReport.products:
        final paginator = data['rows'];
        final rows = paginator is Map && paginator['data'] is List
            ? (paginator['data'] as List)
                  .whereType<Map>()
                  .map((row) => Map<String, dynamic>.from(row))
                  .toList()
            : <Map<String, dynamic>>[];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (rows.isEmpty)
              const _EmptyReport(
                message: 'Aucune vente payée sur cette période.',
              )
            else ...[
              _buildPerformanceOverview(report, rows),
              const SizedBox(height: 18),
              _buildRankingChart(report, rows),
              const SizedBox(height: 18),
              _buildSectionHeading(
                report == _MarketplaceReport.sellers
                    ? 'Détail des vendeurs'
                    : 'Détail des produits',
                'Résultats détaillés de la période',
              ),
              const SizedBox(height: 10),
              ...rows.map((row) => _buildRowCard(report, row)),
            ],
            if (rows.isNotEmpty) _buildPagination(),
            _metaNote(data),
          ],
        );
      case _MarketplaceReport.customers:
        return Column(
          children: [
            _metricGrid([
              ('Clients', _value(data['total_customers'])),
              ('Nouveaux', _value(data['new_customers'])),
              ('Actifs', _value(data['active_customers'])),
              ('Récurrents', _value(data['repeat_customers'])),
              (
                'Taux de clients récurrents',
                '${_value(data['repeat_customer_rate'])} %',
              ),
              (
                'Valeur brute des commandes payées',
                _money(data['paid_order_value'], data['currency']),
              ),
            ]),
            _metaNote(data),
          ],
        );
      case _MarketplaceReport.operations:
        return Column(
          children: [
            _metricGrid([
              ('Commandes à traiter', _value(data['pending_orders'])),
              ('Livraisons en retard', _value(data['overdue_deliveries'])),
              ('Tickets ouverts', _value(data['open_support_tickets'])),
              (
                'Dossiers KYC en attente',
                _value(data['pending_kyc_submissions']),
              ),
            ]),
            _metaNote(data),
            if (data['captured_at'] != null)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text(
                  'État capturé le ${data['captured_at']}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
          ],
        );
    }
  }

  Widget _buildPerformanceOverview(
    _MarketplaceReport report,
    List<Map<String, dynamic>> rows,
  ) {
    final sales = rows.fold<double>(
      0,
      (total, row) => total + _number(row['gross_sales']),
    );
    final units = rows.fold<int>(
      0,
      (total, row) => total + _number(row['items_sold']).round(),
    );
    final isSellerReport = report == _MarketplaceReport.sellers;
    final orders = rows.fold<int>(
      0,
      (total, row) => total + _number(row['paid_orders']).round(),
    );

    return _responsiveMetricGrid([
      AdminStatCard(
        label: 'Ventes brutes · page',
        value: _money(sales, dataCurrency),
        icon: Icons.payments_outlined,
        iconBackgroundColor: AppColors.successLight,
        iconColor: AppColors.successDark,
        variationLabel: 'sur les résultats affichés',
      ),
      AdminStatCard(
        label: isSellerReport ? 'Vendeurs affichés' : 'Produits affichés',
        value: '${rows.length}',
        icon: isSellerReport
            ? Icons.storefront_outlined
            : Icons.inventory_2_outlined,
        iconBackgroundColor: AppColors.primarySoft,
        iconColor: AppColors.primary,
        variationLabel: 'dans cette page',
      ),
      AdminStatCard(
        label: isSellerReport ? 'Commandes payées' : 'Articles vendus',
        value: '${isSellerReport ? orders : units}',
        icon: isSellerReport
            ? Icons.receipt_long_outlined
            : Icons.shopping_bag_outlined,
        iconBackgroundColor: AppColors.warningLight,
        iconColor: AppColors.warningDark,
        variationLabel: 'sur les résultats affichés',
      ),
    ]);
  }

  Widget _buildRankingChart(
    _MarketplaceReport report,
    List<Map<String, dynamic>> rows,
  ) {
    final rankedRows = [...rows]
      ..sort(
        (first, second) => _number(
          second['gross_sales'],
        ).compareTo(_number(first['gross_sales'])),
      );
    final topRows = rankedRows.take(5).toList();
    final maxSales = topRows.fold<double>(
      0,
      (maximum, row) => maximum > _number(row['gross_sales'])
          ? maximum
          : _number(row['gross_sales']),
    );
    final title = report == _MarketplaceReport.sellers
        ? 'Meilleurs vendeurs'
        : 'Meilleurs produits';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionHeading(
            title,
            'Ventes brutes · top ${topRows.length} de cette page',
            icon: Icons.bar_chart_rounded,
          ),
          const SizedBox(height: 18),
          ...topRows.asMap().entries.map((entry) {
            final index = entry.key;
            final row = entry.value;
            final name = report == _MarketplaceReport.sellers
                ? (row['shop_name'] ?? row['seller_name'] ?? 'Vendeur')
                      .toString()
                : (row['product_name'] ?? 'Produit').toString();
            final sales = _number(row['gross_sales']);
            final progress = maxSales > 0 ? sales / maxSales : 0.0;
            final colors = [
              AppColors.primary,
              const Color(0xFF14B8A6),
              AppColors.warning,
              const Color(AppColors.textSecondary),
              const Color(0xFFF97316),
            ];
            return Padding(
              padding: EdgeInsets.only(
                bottom: index == topRows.length - 1 ? 0 : 14,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${index + 1}. $name',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontFamily: 'Poppins',
                            color: AppColors.textSecondary,
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        _money(sales, dataCurrency),
                        style: const TextStyle(
                          fontFamily: 'Poppins',
                          color: AppColors.textPrimary,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: progress),
                    duration: const Duration(milliseconds: 550),
                    curve: Curves.easeOutCubic,
                    builder: (context, value, child) => ClipRRect(
                      borderRadius: BorderRadius.circular(20),
                      child: LinearProgressIndicator(
                        value: value,
                        minHeight: 8,
                        backgroundColor: AppColors.surface,
                        valueColor: AlwaysStoppedAnimation(
                          colors[index % colors.length],
                        ),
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

  Widget _buildSectionHeading(String title, String subtitle, {IconData? icon}) {
    return Row(
      children: [
        if (icon != null) ...[
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: AppColors.primarySoft,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: AppColors.primary, size: 21),
          ),
          const SizedBox(width: 10),
        ],
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppColors.textTertiary,
                  fontSize: 10,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildRowCard(_MarketplaceReport report, Map<String, dynamic> row) {
    final title = report == _MarketplaceReport.sellers
        ? (row['shop_name'] ?? row['seller_name'] ?? 'Vendeur').toString()
        : (row['product_name'] ?? 'Produit').toString();
    final subtitle = report == _MarketplaceReport.sellers
        ? '${_value(row['paid_orders'])} commandes · ${_value(row['items_sold'])} articles'
        : '${row['seller_name'] ?? 'ShopPro'} · ${_value(row['items_sold'])} vendus';
    return Card(
      color: AppColors.surface,
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: AppColors.borderColor.withValues(alpha: 0.65)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: AppColors.infoLight,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                report == _MarketplaceReport.sellers
                    ? Icons.storefront_outlined
                    : Icons.inventory_2_outlined,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 3),
                  Text(
                    'Retours : ${_value(row['returned_items'])}',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppColors.textTertiary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                _money(row['gross_sales'], dataCurrency),
                textAlign: TextAlign.end,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String get dataCurrency => (_data?['currency'] as String?) ?? 'FCFA';

  Widget _metricGrid(List<(String, String)> metrics) {
    const backgrounds = [
      AppColors.primarySoft,
      AppColors.successLight,
      AppColors.infoLight,
      AppColors.warningLight,
      Color(0xFFEDE9FE),
      Color(0xFFCCFBF1),
    ];

    return _responsiveMetricGrid([
      for (var index = 0; index < metrics.length; index++)
        AdminStatCard(
          label: metrics[index].$1,
          value: metrics[index].$2,
          icon: _metricIcon(metrics[index].$1),
          iconBackgroundColor: backgrounds[index % backgrounds.length],
          iconColor: index.isEven ? AppColors.primary : AppColors.infoDark,
        ),
    ]);
  }

  IconData _metricIcon(String label) {
    if (label.contains('Taux')) return Icons.favorite_border_rounded;
    if (label.contains('Client')) return Icons.people_outline;
    if (label.contains('Nouveaux')) return Icons.person_add_alt_1_outlined;
    if (label.contains('Actifs')) return Icons.person_search_outlined;
    if (label.contains('récurrents')) return Icons.repeat_rounded;
    if (label.contains('Valeur')) return Icons.payments_outlined;
    if (label.contains('Commandes')) return Icons.receipt_long_outlined;
    if (label.contains('Livraisons')) return Icons.local_shipping_outlined;
    if (label.contains('Tickets')) return Icons.support_agent_outlined;
    if (label.contains('KYC')) return Icons.verified_user_outlined;
    return Icons.insights_outlined;
  }

  Widget _responsiveMetricGrid(List<Widget> cards) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 1100
            ? 4
            : constraints.maxWidth >= 700
            ? 3
            : 2;
        final spacing = 12.0;
        final width =
            (constraints.maxWidth - spacing * (columns - 1)) / columns;
        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: [
            for (final card in cards) SizedBox(width: width, child: card),
          ],
        );
      },
    );
  }

  Widget _metaNote(Map<String, dynamic> data) {
    final meta = data['meta'];
    final note = meta is Map ? meta['amount_basis'] : data['basis'];
    if (note == null) return const SizedBox.shrink();
    final text = note.toString();
    final displayText =
        text.toLowerCase().contains(
          'paid and partially refunded order item totals',
        )
        ? 'Articles de commandes payées ou partiellement remboursées, '
              'classés par date de création. Montants bruts avant remboursements.'
        : text;
    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 8),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.surfaceAlt,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          displayText,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: AppColors.textSecondary,
            height: 1.4,
          ),
        ),
      ),
    );
  }

  BoxDecoration _cardDecoration() {
    return BoxDecoration(
      color: AppColors.background,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: AppColors.borderColor),
      boxShadow: AppColors.cardShadow,
    );
  }

  Widget _buildPagination() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              '$_totalRows résultats · page $_page / $_lastPage',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          Row(
            children: [
              IconButton(
                tooltip: 'Page précédente',
                onPressed: _page > 1 ? () => _changePage(_page - 1) : null,
                icon: const Icon(Icons.chevron_left),
              ),
              IconButton(
                tooltip: 'Page suivante',
                onPressed: _page < _lastPage
                    ? () => _changePage(_page + 1)
                    : null,
                icon: const Icon(Icons.chevron_right),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _changePage(int page) {
    setState(() {
      _page = page;
      _data = null;
    });
    _load();
  }

  String _value(Object? value) => value?.toString() ?? '0';

  double _number(Object? value) {
    if (value is num) return value.toDouble();
    if (value is String) return num.tryParse(value.trim())?.toDouble() ?? 0;
    return 0;
  }

  String _money(Object? value, Object? currency) {
    final parsed = value is num
        ? value
        : value is String
        ? num.tryParse(value.trim())
        : null;
    final amount = parsed == null
        ? '0'
        : parsed.toStringAsFixed(parsed % 1 == 0 ? 0 : 2);
    return '$amount ${currency ?? 'FCFA'}';
  }

  String _formatDate(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}/'
      '${date.month.toString().padLeft(2, '0')}/${date.year}';
}

class _EmptyReport extends StatelessWidget {
  const _EmptyReport({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) => Card(
    color: AppColors.surface,
    child: Padding(
      padding: const EdgeInsets.all(20),
      child: Center(child: Text(message)),
    ),
  );
}
