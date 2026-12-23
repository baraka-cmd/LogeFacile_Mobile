import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../../../routes/app_routes.dart';
import '../../../shared/auth/presentation/providers/auth_provider.dart';
import '../../domain/entities/logefacile_admin.dart';
import '../providers/logefacile_admin_provider.dart';
import '../widgets/admin_scaffold.dart';

class LogeFacileAdminDashboardScreen extends StatefulWidget {
  const LogeFacileAdminDashboardScreen({super.key});

  @override
  State<LogeFacileAdminDashboardScreen> createState() =>
      _LogeFacileAdminDashboardScreenState();
}

class _LogeFacileAdminDashboardScreenState
    extends State<LogeFacileAdminDashboardScreen> {
  late final bool _canViewDashboard;

  @override
  void initState() {
    super.initState();
    final user = context.read<AuthProvider>().user;
    final isAdministrator = user?.isAdmin ?? false;
    final permissions = user?.permissions ?? const <String>[];
    _canViewDashboard =
        isAdministrator ||
        permissions.contains('admin.dashboard.view') ||
        permissions.contains('admin.reports.view');
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<LogeFacileAdminProvider>().loadAvailable(
        canViewDashboard: _canViewDashboard,
        canViewUsers: false,
        canViewListings: false,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return AdminScaffold(
      title: 'Tableau de bord',
      subtitle: 'Pilotage de l’activité LogeFacile',
      currentRoute: AppRoutes.adminDashboard,
      onNavigate: (route) {
        if (route.isNotEmpty) Navigator.of(context).pushNamed(route);
      },
      onNotificationsTap: () =>
          Navigator.of(context).pushNamed(AppRoutes.adminNotifications),
      child: Consumer<LogeFacileAdminProvider>(
        builder: (context, provider, _) {
          if (!_canViewDashboard) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Votre compte ne possède pas la permission de consulter le tableau de bord.',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }
          if (provider.loading && provider.dashboard == null) {
            return const Center(child: CircularProgressIndicator());
          }
          if (provider.error != null && provider.dashboard == null) {
            return _ErrorState(
              message: provider.error!,
              onRetry: () => provider.loadDashboard(),
            );
          }
          if (provider.dashboard == null) {
            return const Center(
              child: Text('Aucune donnée de supervision disponible.'),
            );
          }
          return _OverviewTab(provider: provider);
        },
      ),
    );
  }
}

class _OverviewTab extends StatelessWidget {
  final LogeFacileAdminProvider provider;

  const _OverviewTab({required this.provider});

  @override
  Widget build(BuildContext context) {
    final dashboard = provider.dashboard;
    if (dashboard == null) {
      return const Center(
        child: Text('Aucune donnée de supervision disponible.'),
      );
    }

    final colorScheme = Theme.of(context).colorScheme;
    final registrationRows = dashboard.charts['inscriptions'] ?? const [];
    final publicationRows =
        dashboard.charts['publications_annonces'] ?? const [];
    final visitRows = dashboard.charts['visites_creees'] ?? const [];
    final reviewRows = dashboard.charts['avis_crees'] ?? const [];
    final reviewReportRows = dashboard.charts['signalements_avis'] ?? const [];
    final supportRows = dashboard.charts['tickets_support_crees'] ?? const [];

    return RefreshIndicator(
      onRefresh: () => provider.loadDashboard(),
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _PeriodFilterCard(
            period: provider.selectedPeriod,
            periodFrom: dashboard.periodFrom,
            periodTo: dashboard.periodTo,
            timezone: dashboard.timezone,
            loading: provider.loading,
            onSelect: (period) => provider.loadDashboard(period: period),
            onCustomSelect: () => _chooseCustomPeriod(context),
          ),

          if (provider.error != null) ...[
            const SizedBox(height: 8),
            _DashboardSurface(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  Icon(Icons.warning_amber_rounded, color: colorScheme.error),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      provider.error!,
                      style: Theme.of(
                        context,
                      ).textTheme.bodySmall?.copyWith(color: colorScheme.error),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Actualiser les indicateurs',
                    onPressed: provider.loading
                        ? null
                        : () => provider.loadDashboard(),
                    icon: const Icon(Icons.refresh_rounded),
                  ),
                ],
              ),
            ),
          ],
          if (dashboard.canView('users')) ...[
            const _DashboardSectionTitle(title: 'Comptes et communauté'),
            Wrap(
              spacing: 12,
              runSpacing: 0,
              children: [
                _StatCard('Utilisateurs', dashboard.totalUsers),
                _StatCard('Propriétaires', dashboard.totalOwners),
                _StatCard('Locataires', dashboard.totalTenants),
                if (dashboard.canView('owner_verifications'))
                  _StatCard(
                    'Propriétaires à vérifier',
                    _mapInt(dashboard.attention['owners_pending_verification']),
                  ),
                if (dashboard.canView('owner_verifications'))
                  _StatCard(
                    'Propriétaires vérifiés',
                    _mapInt(dashboard.attention['owners_verified']),
                  ),
              ],
            ),
          ],
          if (dashboard.canView('listings')) ...[
            const _DashboardSectionTitle(title: 'Parc immobilier'),
            Wrap(
              spacing: 12,
              runSpacing: 0,
              children: [
                _StatCard('Annonces', dashboard.totalListings),
                _StatCard('Publiées', dashboard.publishedListings),
                _StatCard('Disponibles', dashboard.availableListings),
                _StatCard('Loués', dashboard.rentedListings),
                _StatCard('Retirées', dashboard.removedListings),
                _StatCard('Brouillons', dashboard.draftListings),
                _StatCard(
                  'En attente de modération',
                  _mapInt(dashboard.pendingModerationListings),
                ),
                _StatCard('Signalées', dashboard.flaggedListings),
              ],
            ),
          ],
          if (dashboard.canView('users') && registrationRows.isNotEmpty) ...[
            const _DashboardSectionTitle(title: 'Évolution des inscriptions'),
            _DashboardChartCard(
              title: 'Nouveaux comptes',
              rows: registrationRows,
              series: [
                _DashboardChartSeries(
                  key: 'total',
                  label: 'Total',
                  color: colorScheme.primary,
                ),
                _DashboardChartSeries(
                  key: 'proprietaires',
                  label: 'Propriétaires',
                  color: colorScheme.tertiary,
                ),
                _DashboardChartSeries(
                  key: 'locataires',
                  label: 'Locataires',
                  color: colorScheme.secondary,
                ),
              ],
            ),
          ],
          if (dashboard.canView('listings') && publicationRows.isNotEmpty) ...[
            const _DashboardSectionTitle(title: 'Publications immobilières'),
            _DashboardChartCard(
              title: 'Annonces publiées',
              rows: publicationRows,
              series: [
                _DashboardChartSeries(
                  key: 'count',
                  label: 'Publications',
                  color: colorScheme.primary,
                ),
              ],
            ),
          ],
          if (dashboard.canView('visits')) ...[
            const _DashboardSectionTitle(title: 'Activité des visites'),
            _DashboardMetricCard(
              title: 'Demandes créées pendant la période',
              value: _mapInt(dashboard.visits['created']),
            ),
            if (visitRows.isNotEmpty)
              _DashboardChartCard(
                title: 'Demandes de visite',
                rows: visitRows,
                series: [
                  _DashboardChartSeries(
                    key: 'count',
                    label: 'Visites créées',
                    color: colorScheme.secondary,
                  ),
                ],
              ),
            _VisitStatusSummary(visits: dashboard.visits),
            _DashboardMetricCard(
              title: 'Visites contestées',
              value: _mapInt(dashboard.visits['disputed']),
              icon: Icons.report_problem_outlined,
            ),
            _DashboardDistributionCard(
              title: 'Répartition des visites par statut',
              rows: dashboard.distributions['visites_par_statut'] ?? const [],
            ),
          ],
          if (dashboard.canView('reviews') || dashboard.canView('support')) ...[
            const _DashboardSectionTitle(title: 'Qualité et assistance'),
            Wrap(
              spacing: 12,
              runSpacing: 0,
              children: [
                if (dashboard.canView('reviews')) ...[
                  _StatCard(
                    'Avis publiés',
                    _mapInt(dashboard.reviews['publies']),
                  ),
                  _StatCard(
                    'Signalements ouverts',
                    _mapInt(dashboard.reviews['signalements_ouverts']),
                  ),
                ],
                if (dashboard.canView('support')) ...[
                  _StatCard(
                    'Tickets ouverts',
                    _mapInt(dashboard.support['ouverts']),
                  ),
                  _StatCard(
                    'Tickets urgents',
                    _mapInt(dashboard.support['urgents']),
                  ),
                ],
              ],
            ),
            if (dashboard.canView('reviews') && reviewRows.isNotEmpty)
              _DashboardChartCard(
                title: 'Avis créés',
                rows: reviewRows,
                series: [
                  _DashboardChartSeries(
                    key: 'count',
                    label: 'Avis',
                    color: colorScheme.tertiary,
                  ),
                ],
              ),
            if (dashboard.canView('reviews') && reviewReportRows.isNotEmpty)
              _DashboardChartCard(
                title: 'Signalements d’avis créés',
                rows: reviewReportRows,
                series: [
                  _DashboardChartSeries(
                    key: 'count',
                    label: 'Signalements',
                    color: colorScheme.error,
                  ),
                ],
              ),
            if (dashboard.canView('support') && supportRows.isNotEmpty)
              _DashboardChartCard(
                title: 'Tickets de support créés',
                rows: supportRows,
                series: [
                  _DashboardChartSeries(
                    key: 'count',
                    label: 'Tickets',
                    color: colorScheme.secondary,
                  ),
                ],
              ),
          ],
          if (dashboard.canView('listings')) ...[
            const _DashboardSectionTitle(
              title: 'Répartition du parc immobilier',
            ),
            _DashboardDistributionCard(
              title: 'Annonces par quartier',
              rows: dashboard.distributions['quartiers'] ?? const [],
            ),
            _DashboardDistributionCard(
              title: 'Annonces par type de logement',
              rows: dashboard.distributions['types_logements'] ?? const [],
            ),
          ],
          if (dashboard.unavailableMetrics.isNotEmpty) ...[
            const _DashboardSectionTitle(title: 'Indicateurs non disponibles'),
            _UnavailableMetricsCard(metrics: dashboard.unavailableMetrics),
          ],
          const _DashboardSectionTitle(title: 'Activité récente'),
          _RecentActivityList(
            items: dashboard.recentActivity,
            hasMore: dashboard.hasMoreActivity,
            loading: provider.loading,
            onLoadMore: provider.loadMoreActivity,
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Future<void> _chooseCustomPeriod(BuildContext context) async {
    final today = _platformToday(provider.dashboard?.periodTo);
    final firstDate = today.subtract(const Duration(days: 365));
    DateTimeRange? initialDateRange;
    final currentFrom = DateTime.tryParse(
      provider.dashboard?.periodFrom?.split('T').first ?? '',
    );
    final currentTo = DateTime.tryParse(
      provider.dashboard?.periodTo?.split('T').first ?? '',
    );
    if (provider.selectedPeriod == 'custom' &&
        currentFrom != null &&
        currentTo != null) {
      final start = currentFrom.isBefore(firstDate) ? firstDate : currentFrom;
      final end = currentTo.isAfter(today) ? today : currentTo;
      if (!end.isBefore(start)) {
        initialDateRange = DateTimeRange(start: start, end: end);
      }
    }
    final range = await showDateRangePicker(
      context: context,
      firstDate: firstDate,
      lastDate: today,
      initialDateRange:
          initialDateRange ??
          DateTimeRange(
            start: today.subtract(const Duration(days: 29)),
            end: today,
          ),
    );
    if (range == null) return;
    await provider.loadDashboard(
      period: 'custom',
      from: _dateKey(range.start),
      to: _dateKey(range.end),
    );
  }

  DateTime _platformToday(String? periodTo) {
    final dateOnly = periodTo?.split('T').first;
    return DateTime.tryParse(dateOnly ?? '') ?? DateTime.now();
  }

  String _dateKey(DateTime value) {
    final year = value.year.toString().padLeft(4, '0');
    final month = value.month.toString().padLeft(2, '0');
    final day = value.day.toString().padLeft(2, '0');
    return '$year-$month-$day';
  }

  static int _mapInt(dynamic value) {
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }
}

class _PeriodFilterCard extends StatelessWidget {
  const _PeriodFilterCard({
    required this.period,
    required this.periodFrom,
    required this.periodTo,
    required this.timezone,
    required this.loading,
    required this.onSelect,
    required this.onCustomSelect,
  });

  final String period;
  final String? periodFrom;
  final String? periodTo;
  final String timezone;
  final bool loading;
  final ValueChanged<String> onSelect;
  final VoidCallback onCustomSelect;

  static const _periods = [
    ('7d', '7 jours'),
    ('30d', '30 jours'),
    ('90d', '90 jours'),
    ('12m', '12 mois'),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    var range = period == 'custom'
        ? _formatDate(periodFrom, periodTo)
        : '30 jours';
    for (final option in _periods) {
      if (option.$1 == period) range = option.$2;
    }

    return _DashboardSurface(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: colors.primaryContainer,
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Icon(
                  Icons.calendar_month_rounded,
                  color: colors.onPrimaryContainer,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Période d’analyse',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      range,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              if (loading)
                SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: colors.primary,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final option in _periods)
                _periodChip(
                  context,
                  label: option.$2,
                  selected: period == option.$1,
                  onSelected: () => onSelect(option.$1),
                ),
              _periodChip(
                context,
                label: 'Personnalisée',
                selected: period == 'custom',
                icon: Icons.tune_rounded,
                onSelected: onCustomSelect,
              ),
            ],
          ),
          const SizedBox(height: 14),
          Divider(
            height: 1,
            color: colors.outlineVariant.withValues(alpha: .7),
          ),
          const SizedBox(height: 11),
          Row(
            children: [
              Icon(
                Icons.public_rounded,
                size: 15,
                color: colors.onSurfaceVariant,
              ),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  'Fuseau de la plateforme : $timezone',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _periodChip(
    BuildContext context, {
    required String label,
    required bool selected,
    required VoidCallback onSelected,
    IconData? icon,
  }) {
    final colors = Theme.of(context).colorScheme;
    return ChoiceChip(
      label: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[Icon(icon, size: 15), const SizedBox(width: 5)],
          Text(label),
        ],
      ),
      selected: selected,
      showCheckmark: false,
      onSelected: loading ? null : (_) => onSelected(),
      labelStyle: Theme.of(context).textTheme.labelMedium?.copyWith(
        color: selected ? colors.onPrimaryContainer : colors.onSurfaceVariant,
        fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
      ),
      backgroundColor: colors.surfaceContainerLow,
      selectedColor: colors.primaryContainer,
      side: BorderSide(
        color: selected
            ? colors.primary.withValues(alpha: .22)
            : colors.outlineVariant,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
    );
  }

  String _formatDate(String? from, String? to) {
    final start = DateTime.tryParse(from?.split('T').first ?? '');
    final end = DateTime.tryParse(to?.split('T').first ?? '');
    if (start == null || end == null) return 'Choisir une plage de dates';
    final format = DateFormat('dd/MM/yyyy');
    return '${format.format(start)} – ${format.format(end)}';
  }
}

class _DashboardSurface extends StatelessWidget {
  const _DashboardSurface({required this.child, this.padding});

  final Widget child;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: padding,
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.outlineVariant.withValues(alpha: .7)),
        boxShadow: [
          BoxShadow(
            color: colors.shadow.withValues(alpha: .035),
            blurRadius: 18,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Material(
        color: colors.surface,
        borderRadius: BorderRadius.circular(20),
        clipBehavior: Clip.antiAlias,
        child: child,
      ),
    );
  }
}

class _UnavailableMetricsCard extends StatelessWidget {
  final Map<String, String> metrics;

  const _UnavailableMetricsCard({required this.metrics});

  static const _labels = <String, String>{
    'owners_pending_verification': 'Vérification des propriétaires',
    'visits_disputed': 'Visites contestées',
    'admin_notifications_pending': 'Notifications administratives à traiter',
    'available_homes_historical':
        'Évolution historique des logements disponibles',
    'review_publication_history': 'Historique des publications d’avis',
    'urgent_ticket_creation_history':
        'Historique de priorité des tickets urgents',
  };

  static const _reasons = <String, String>{
    'permission_denied':
        'Votre rôle ne permet pas de consulter cet indicateur.',
    'owner_verification_workflow_not_available':
        'Le workflow de vérification des propriétaires n’est pas encore disponible.',
    'visit_dispute_workflow_not_available':
        'Aucun mécanisme de contestation des visites n’est enregistré.',
    'admin_notification_inbox_not_available':
        'La boîte de réception administrative n’est pas implémentée.',
    'listing_availability_history_not_available':
        'Les transitions historiques de disponibilité ne sont pas conservées.',
    'review_published_at_not_available':
        'Le modèle ne conserve pas la date de publication des avis.',
    'support_priority_history_not_available':
        'Le système ne conserve pas l’historique des changements de priorité des tickets.',
  };

  @override
  Widget build(BuildContext context) {
    return _DashboardSurface(
      child: Column(
        children: [
          for (final entry in metrics.entries)
            ListTile(
              dense: true,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 4,
              ),
              title: Text(_labels[entry.key] ?? entry.key),
              subtitle: Text(_reasons[entry.value] ?? 'Donnée indisponible.'),
              leading: Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surfaceContainerHigh,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.info_outline_rounded,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                  size: 19,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _DashboardSectionTitle extends StatelessWidget {
  final String title;

  const _DashboardSectionTitle({required this.title});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(2, 26, 2, 12),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                letterSpacing: -.2,
              ),
            ),
          ),
          Container(
            width: 28,
            height: 3,
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.primary,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
        ],
      ),
    );
  }
}

class _DashboardMetricCard extends StatelessWidget {
  final String title;
  final int value;
  final IconData icon;

  const _DashboardMetricCard({
    required this.title,
    required this.value,
    this.icon = Icons.insights_rounded,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return _DashboardSurface(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: colors.primaryContainer,
              borderRadius: BorderRadius.circular(15),
            ),
            child: Icon(icon, color: colors.onPrimaryContainer),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              title,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colors.onSurfaceVariant,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Text(
            '$value',
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w700,
              letterSpacing: -.5,
            ),
          ),
        ],
      ),
    );
  }
}

class _DashboardChartSeries {
  final String key;
  final String label;
  final Color color;

  const _DashboardChartSeries({
    required this.key,
    required this.label,
    required this.color,
  });
}

class _DashboardChartCard extends StatelessWidget {
  final String title;
  final List<Map<String, dynamic>> rows;
  final List<_DashboardChartSeries> series;

  const _DashboardChartCard({
    required this.title,
    required this.rows,
    required this.series,
  });

  @override
  Widget build(BuildContext context) {
    if (rows.isEmpty || series.isEmpty) {
      return _DashboardSurface(
        padding: const EdgeInsets.all(20),
        child: Row(
          children: [
            Icon(
              Icons.show_chart_rounded,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
            const SizedBox(width: 10),
            Expanded(child: Text('$title : aucune donnée pour cette période.')),
          ],
        ),
      );
    }

    var maxValue = 0.0;
    for (final row in rows) {
      for (final item in series) {
        final raw = row[item.key];
        final value = raw is num
            ? raw.toDouble()
            : double.tryParse(raw?.toString() ?? '') ?? 0;
        if (value > maxValue) maxValue = value;
      }
    }

    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final chartMaxY = maxValue == 0 ? 1.0 : maxValue * 1.2;
    final labelInterval = math.max(1, (rows.length / 4).ceil()).toDouble();

    return _DashboardSurface(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Tendance sur la période sélectionnée',
            style: theme.textTheme.labelSmall?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 220,
            child: LineChart(
              LineChartData(
                minY: 0,
                maxY: chartMaxY,
                minX: 0,
                maxX: math.max(1, rows.length - 1).toDouble(),
                clipData: const FlClipData.all(),
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  horizontalInterval: chartMaxY / 4,
                  getDrawingHorizontalLine: (_) => FlLine(
                    color: colors.outlineVariant.withValues(alpha: .75),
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
                      reservedSize: 34,
                      interval: chartMaxY / 4,
                      getTitlesWidget: (value, meta) => SideTitleWidget(
                        meta: meta,
                        space: 7,
                        child: Text(
                          value.round().toString(),
                          style: theme.textTheme.labelSmall?.copyWith(
                            fontSize: 9,
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: rows.length > 1,
                      reservedSize: 26,
                      interval: labelInterval,
                      getTitlesWidget: (value, meta) {
                        final index = value.round();
                        if (index < 0 ||
                            index >= rows.length ||
                            (index != rows.length - 1 &&
                                index % labelInterval.toInt() != 0)) {
                          return const SizedBox.shrink();
                        }
                        return SideTitleWidget(
                          meta: meta,
                          space: 7,
                          child: Text(
                            _shortDate(rows[index]['date']),
                            style: theme.textTheme.labelSmall?.copyWith(
                              fontSize: 9,
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                lineTouchData: LineTouchData(
                  touchTooltipData: LineTouchTooltipData(
                    getTooltipColor: (_) => colors.inverseSurface,
                    getTooltipItems: (spots) => spots.map((spot) {
                      final index = spot.x.round();
                      if (index < 0 || index >= rows.length) return null;
                      final rowDate = rows[index]['date']?.toString() ?? '';
                      return LineTooltipItem(
                        '${spot.y.round()}  •  $rowDate',
                        TextStyle(
                          color: colors.onInverseSurface,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      );
                    }).toList(),
                  ),
                ),
                lineBarsData: [
                  for (final item in series)
                    LineChartBarData(
                      spots: [
                        for (var index = 0; index < rows.length; index++)
                          FlSpot(
                            index.toDouble(),
                            _number(rows[index][item.key]),
                          ),
                      ],
                      isCurved: true,
                      curveSmoothness: .2,
                      color: item.color,
                      barWidth: 3,
                      isStrokeCapRound: true,
                      dotData: FlDotData(show: rows.length == 1),
                      belowBarData: BarAreaData(
                        show: true,
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            item.color.withValues(alpha: .16),
                            item.color.withValues(alpha: .01),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
              duration: const Duration(milliseconds: 350),
              curve: Curves.easeOutCubic,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final item in series)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: item.color.withValues(alpha: .08),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: item.color,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        item.label,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: colors.onSurface,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Icon(
                Icons.date_range_rounded,
                size: 14,
                color: colors.onSurfaceVariant,
              ),
              const SizedBox(width: 6),
              Text(
                '${_shortDate(rows.first['date'])} – ${_shortDate(rows.last['date'])}',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _shortDate(Object? value) {
    final date = DateTime.tryParse(value?.toString() ?? '');
    if (date == null) return value?.toString() ?? '';
    return DateFormat('dd/MM').format(date);
  }

  double _number(dynamic value) {
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '') ?? 0;
  }
}

class _DashboardDistributionCard extends StatelessWidget {
  final String title;
  final List<Map<String, dynamic>> rows;

  const _DashboardDistributionCard({required this.title, required this.rows});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final maximum = rows.fold<int>(0, (current, row) {
      final count = (row['count'] as num? ?? 0).toInt();
      return count > current ? count : current;
    });

    return _DashboardSurface(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 16),
          if (rows.isEmpty)
            Row(
              children: [
                Icon(
                  Icons.pie_chart_outline_rounded,
                  color: colors.onSurfaceVariant,
                ),
                const SizedBox(width: 10),
                Text(
                  'Aucune donnée disponible.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
            )
          else
            for (final row in rows) ...[
              Row(
                children: [
                  Expanded(
                    child: Text(
                      row['label']?.toString() ?? 'Non défini',
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: colors.surfaceContainerHigh,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      (row['count'] ?? 0).toString(),
                      style: theme.textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              LinearProgressIndicator(
                value: maximum == 0
                    ? 0
                    : ((row['count'] as num? ?? 0).toDouble() / maximum)
                          .clamp(0.0, 1.0)
                          .toDouble(),
                minHeight: 7,
                borderRadius: BorderRadius.circular(8),
                backgroundColor: colors.surfaceContainerHigh,
                color: colors.primary,
              ),
              const SizedBox(height: 16),
            ],
        ],
      ),
    );
  }
}

class _VisitStatusSummary extends StatelessWidget {
  final Map<String, dynamic> visits;

  const _VisitStatusSummary({required this.visits});

  static const _labels = <String, String>{
    'pending': 'En attente',
    'awaiting_tenant_confirmation': 'Confirmation locataire',
    'reschedule_pending': 'Report en attente',
    'confirmed': 'Confirmées',
    'rejected': 'Refusées',
    'cancelled': 'Annulées',
    'completed': 'Terminées',
    'no_show': 'Absences signalées',
    'expired': 'Expirées',
  };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final populatedStatuses = _labels.entries.where((entry) {
      final value = visits[entry.key];
      return value is num ? value > 0 : (int.tryParse('$value') ?? 0) > 0;
    }).toList();

    return _DashboardSurface(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 12),
      child: Column(
        children: [
          if (populatedStatuses.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: Row(
                children: [
                  Icon(
                    Icons.event_busy_rounded,
                    color: colors.onSurfaceVariant,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Aucune visite enregistrée sur cette période.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
            )
          else
            for (var index = 0; index < populatedStatuses.length; index++) ...[
              if (index > 0)
                Divider(
                  height: 1,
                  color: colors.outlineVariant.withValues(alpha: .6),
                ),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 11),
                child: Row(
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: index == 0
                            ? colors.primary
                            : colors.onSurfaceVariant.withValues(alpha: .5),
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 11),
                    Expanded(
                      child: Text(
                        populatedStatuses[index].value,
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    Text(
                      '${visits[populatedStatuses[index].key]}',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ],
        ],
      ),
    );
  }
}

class _RecentActivityList extends StatelessWidget {
  final List<AdminDashboardActivity> items;
  final bool hasMore;
  final bool loading;
  final Future<void> Function() onLoadMore;

  const _RecentActivityList({
    required this.items,
    required this.hasMore,
    required this.loading,
    required this.onLoadMore,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return _DashboardSurface(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        children: [
          if (items.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 26),
              child: Column(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: colors.surfaceContainerHigh,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Icon(
                      Icons.inbox_outlined,
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Aucun événement enregistré',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Les nouvelles activités apparaîtront ici.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            )
          else
            for (var index = 0; index < items.length; index++) ...[
              if (index > 0)
                Divider(
                  height: 1,
                  indent: 18,
                  endIndent: 18,
                  color: colors.outlineVariant.withValues(alpha: .6),
                ),
              Builder(
                builder: (context) {
                  final item = items[index];
                  final canOpen = _canOpen(item);
                  return ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 5,
                    ),
                    leading: Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: colors.primaryContainer,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(
                        _iconFor(item.type),
                        color: colors.onPrimaryContainer,
                        size: 20,
                      ),
                    ),
                    title: Text(
                      item.label,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    subtitle: Padding(
                      padding: const EdgeInsets.only(top: 5),
                      child: Row(
                        children: [
                          Icon(
                            Icons.schedule_rounded,
                            size: 13,
                            color: colors.onSurfaceVariant,
                          ),
                          const SizedBox(width: 5),
                          Flexible(
                            child: Text(
                              _formatDate(item.occurredAt),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: colors.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    trailing: canOpen
                        ? Icon(
                            Icons.arrow_forward_ios_rounded,
                            size: 15,
                            color: colors.onSurfaceVariant,
                          )
                        : null,
                    onTap: canOpen ? () => _openTarget(context, item) : null,
                  );
                },
              ),
            ],
          if (hasMore)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: loading ? null : onLoadMore,
                  icon: loading
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.expand_more_rounded),
                  label: Text(loading ? 'Chargement…' : 'Charger plus'),
                ),
              ),
            ),
        ],
      ),
    );
  }

  String _formatDate(DateTime? date) {
    if (date == null) return 'Date indisponible';
    return DateFormat('dd/MM/yyyy • HH:mm').format(date.toLocal());
  }

  bool _canOpen(AdminDashboardActivity item) =>
      item.targetId != null &&
      const {
        'listing',
        'user',
        'visit',
        'review',
        'ticket',
        'owner_verification',
      }.contains(item.targetType);

  IconData _iconFor(String type) => switch (type) {
    'listing' ||
    'listing_published' ||
    'listing.published' ||
    'listing.reported' => Icons.home_work_outlined,
    'visit' || 'visit.disputed' => Icons.calendar_month_outlined,
    'review_report' || 'review.reported' => Icons.rate_review_outlined,
    'support_ticket' || 'support.urgent_ticket' => Icons.support_agent_outlined,
    'owner_verification.decided' => Icons.verified_user_outlined,
    _ => Icons.person_outline,
  };

  void _openTarget(BuildContext context, AdminDashboardActivity item) {
    if (item.targetId == null) return;
    if (item.targetType == 'listing') {
      Navigator.pushNamed(
        context,
        AppRoutes.adminListingDetail,
        arguments: {'listingId': item.targetId},
      );
    } else if (item.targetType == 'user') {
      Navigator.pushNamed(
        context,
        AppRoutes.adminUserDetail,
        arguments: {'user_id': item.targetId},
      );
    } else if (item.targetType == 'visit') {
      Navigator.pushNamed(
        context,
        AppRoutes.adminVisitDetail,
        arguments: {'visit_id': item.targetId},
      );
    } else if (item.targetType == 'review') {
      Navigator.pushNamed(
        context,
        AppRoutes.adminListingReviewDetail,
        arguments: {'review_id': item.targetId},
      );
    } else if (item.targetType == 'ticket') {
      Navigator.pushNamed(
        context,
        AppRoutes.adminSupportDetail,
        arguments: {'ticket_id': item.targetId},
      );
    } else if (item.targetType == 'owner_verification') {
      Navigator.pushNamed(
        context,
        AppRoutes.adminOwnerVerificationDetail,
        arguments: {'case_id': item.targetId},
      );
    }
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final int value;

  const _StatCard(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth < 600
            ? 2
            : constraints.maxWidth < 900
            ? 3
            : 4;
        final width = (constraints.maxWidth - (columns - 1) * 12) / columns;
        final accent = _accentForLabel(label, colors);
        return SizedBox(
          width: width,
          child: _DashboardSurface(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: .1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(_iconForLabel(label), color: accent, size: 19),
                ),
                const SizedBox(height: 14),
                Text(
                  '$value',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontSize: 26,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -.7,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: colors.onSurfaceVariant,
                    height: 1.3,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  IconData _iconForLabel(String label) => switch (label) {
    'Utilisateurs' => Icons.people_alt_outlined,
    'Propriétaires' ||
    'Propriétaires à vérifier' ||
    'Propriétaires vérifiés' => Icons.real_estate_agent_outlined,
    'Locataires' => Icons.key_outlined,
    'Annonces' => Icons.home_work_outlined,
    'Publiées' => Icons.publish_rounded,
    'Disponibles' => Icons.meeting_room_outlined,
    'Loués' => Icons.bed_outlined,
    'Retirées' => Icons.archive_outlined,
    'Brouillons' => Icons.edit_note_rounded,
    'En attente de modération' || 'Signalées' => Icons.flag_outlined,
    'Avis publiés' => Icons.star_outline_rounded,
    'Signalements ouverts' => Icons.report_gmailerrorred_outlined,
    'Tickets ouverts' => Icons.support_agent_outlined,
    'Tickets urgents' => Icons.priority_high_rounded,
    _ => Icons.insights_outlined,
  };

  Color _accentForLabel(String label, ColorScheme colors) => switch (label) {
    'En attente de modération' ||
    'Signalées' ||
    'Signalements ouverts' ||
    'Tickets urgents' => colors.error,
    'Publiées' ||
    'Disponibles' ||
    'Propriétaires vérifiés' => const Color(0xFF167D54),
    'Brouillons' || 'Propriétaires à vérifier' => const Color(0xFF946200),
    _ => colors.primary,
  };
}

class _ErrorState extends StatelessWidget {
  final String message;
  final Future<void> Function() onRetry;

  const _ErrorState({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            ElevatedButton(onPressed: onRetry, child: const Text('Réessayer')),
          ],
        ),
      ),
    );
  }
}
