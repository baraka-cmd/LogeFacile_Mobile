import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../routes/app_routes.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../domain/entities/logefacile_admin.dart';
import '../providers/logefacile_admin_provider.dart';
import '../widgets/admin_scaffold.dart';

class LogeFacileAdminDashboardScreen extends StatefulWidget {
  const LogeFacileAdminDashboardScreen({super.key, this.initialTab = 0});

  final int initialTab;

  @override
  State<LogeFacileAdminDashboardScreen> createState() =>
      _LogeFacileAdminDashboardScreenState();
}

class _LogeFacileAdminDashboardScreenState
    extends State<LogeFacileAdminDashboardScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs;
  late final List<String> _tabKinds;
  late final bool _canViewDashboard;
  late final bool _canViewUsers;
  late final bool _canViewListings;

  @override
  void initState() {
    super.initState();
    final user = context.read<AuthProvider>().user;
    final isAdministrator = user?.isAdmin ?? false;
    final permissions = user?.permissions ?? const <String>[];
    _canViewDashboard = isAdministrator ||
        permissions.contains('admin.dashboard.view') ||
        permissions.contains('admin.reports.view');
    _canViewUsers = isAdministrator ||
        permissions.contains('admin.users.view') ||
        permissions.contains('admin.sellers.view') ||
        permissions.contains('admin.kyc.view');
    _canViewListings =
        isAdministrator || permissions.contains('admin.listings.view');

    _tabKinds = [
      if (_canViewDashboard) 'dashboard',
      if (_canViewUsers) 'users',
      if (_canViewListings) 'listings',
    ];
    if (_tabKinds.isEmpty) _tabKinds.add('denied');

    _tabs = TabController(
      length: _tabKinds.length,
      vsync: this,
      initialIndex: widget.initialTab.clamp(0, _tabKinds.length - 1).toInt(),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<LogeFacileAdminProvider>().loadAvailable(
            canViewDashboard: _canViewDashboard,
            canViewUsers: _canViewUsers,
            canViewListings: _canViewListings,
          );
    });
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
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
      child: Column(
        children: [
          Material(
            color: Theme.of(context).colorScheme.surface,
            child: TabBar(
              controller: _tabs,
              isScrollable: true,
              tabs: [
                for (final kind in _tabKinds)
                  Tab(text: switch (kind) {
                    'dashboard' => 'Vue globale',
                    'users' => 'Utilisateurs',
                    'listings' => 'Annonces',
                    _ => 'Accès',
                  }),
              ],
            ),
          ),
          Expanded(
            child: Consumer<LogeFacileAdminProvider>(
              builder: (context, provider, _) {
                final hasData = provider.dashboard != null ||
                    provider.users.isNotEmpty ||
                    provider.listings.isNotEmpty;
                if (provider.loading && !hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (_tabKinds.length == 1 && _tabKinds.single == 'denied') {
                  return const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Text(
                        'Votre compte ne possède aucune permission pour consulter le back-office.',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  );
                }
                if (provider.error != null && !hasData) {
                  return _ErrorState(
                    message: provider.error!,
                    onRetry: () => provider.loadAvailable(
                      canViewDashboard: _canViewDashboard,
                      canViewUsers: _canViewUsers,
                      canViewListings: _canViewListings,
                    ),
                  );
                }
                return TabBarView(
                  controller: _tabs,
                  children: [
                    for (final kind in _tabKinds)
                      switch (kind) {
                        'dashboard' => _OverviewTab(provider: provider),
                        'users' => _UsersTab(provider: provider),
                        'listings' => _ListingsTab(provider: provider),
                        _ => const Center(child: Text('Accès non autorisé.')),
                      },
                  ],
                );
              },
            ),
          ),
        ],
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
      return const Center(child: Text('Aucune donnée de supervision disponible.'));
    }

    final colorScheme = Theme.of(context).colorScheme;
    final registrationRows = dashboard.charts['inscriptions'] ?? const [];
    final publicationRows = dashboard.charts['publications_annonces'] ?? const [];
    final visitRows = dashboard.charts['visites_creees'] ?? const [];
    final reviewRows = dashboard.charts['avis_crees'] ?? const [];
    final reviewReportRows = dashboard.charts['signalements_avis'] ?? const [];
    final supportRows = dashboard.charts['tickets_support_crees'] ?? const [];

    return RefreshIndicator(
      onRefresh: () => provider.loadDashboard(),
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final periodSelector = DropdownButton<String>(
                        isExpanded: true,
                        padding: EdgeInsets.zero,
                        value: provider.selectedPeriod,
                        underline: const SizedBox.shrink(),
                        items: const [
                          DropdownMenuItem(value: '7d', child: Text('7 jours')),
                          DropdownMenuItem(value: '30d', child: Text('30 jours')),
                          DropdownMenuItem(value: '90d', child: Text('90 jours')),
                          DropdownMenuItem(value: '12m', child: Text('12 mois')),
                          DropdownMenuItem(value: 'custom', child: Text('Personnalisée')),
                        ],
                        onChanged: provider.loading
                            ? null
                            : (value) {
                                if (value == 'custom') {
                                  _chooseCustomPeriod(context);
                                } else if (value != null) {
                                  provider.loadDashboard(period: value);
                                }
                              },
                      );
                      const periodTitle = Text(
                        'Période d’analyse',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      );
                      if (constraints.maxWidth < 340) {
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            periodTitle,
                            Align(
                              alignment: Alignment.centerRight,
                              child: periodSelector,
                            ),
                          ],
                        );
                      }
                      return Row(
                        children: [
                          const Expanded(child: periodTitle),
                          periodSelector,
                        ],
                      );
                    },
                  ),
                  Text(
                    'Fuseau de la plateforme : ${dashboard.timezone}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ),

          if (provider.error != null) ...[
            const SizedBox(height: 8),
            Material(
              color: colorScheme.errorContainer,
              borderRadius: BorderRadius.circular(12),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Text(
                  provider.error!,
                  style: TextStyle(color: colorScheme.onErrorContainer),
                ),
              ),
            ),
          ],
          if (dashboard.canView('users')) ...[
            const _DashboardSectionTitle(title: 'Comptes et communauté'),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                _StatCard('Utilisateurs', dashboard.totalUsers),
                _StatCard('Propriétaires', dashboard.totalOwners),
                _StatCard('Locataires', dashboard.totalTenants),
              ],
            ),
          ],
          if (dashboard.canView('listings')) ...[
            const _DashboardSectionTitle(title: 'Parc immobilier'),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                _StatCard('Annonces', dashboard.totalListings),
                _StatCard('Publiées', dashboard.publishedListings),
                _StatCard('Disponibles', dashboard.availableListings),
                _StatCard('Loués', dashboard.rentedListings),
                _StatCard('Retirées', dashboard.removedListings),
                _StatCard('Brouillons', dashboard.draftListings),
                _StatCard('En attente de modération', _mapInt(dashboard.pendingModerationListings)),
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
            _DashboardDistributionCard(
              title: 'Répartition des visites par statut',
              rows: dashboard.distributions['visites_par_statut'] ?? const [],
            ),
          ],
          if (dashboard.canView('reviews') || dashboard.canView('support')) ...[
            const _DashboardSectionTitle(title: 'Qualité et assistance'),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                if (dashboard.canView('reviews')) ...[
                  _StatCard('Avis publiés', _mapInt(dashboard.reviews['publies'])),
                  _StatCard(
                    'Signalements ouverts',
                    _mapInt(dashboard.reviews['signalements_ouverts']),
                  ),
                ],
                if (dashboard.canView('support')) ...[
                  _StatCard('Tickets ouverts', _mapInt(dashboard.support['ouverts'])),
                  _StatCard('Tickets urgents', _mapInt(dashboard.support['urgents'])),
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
            const _DashboardSectionTitle(title: 'Répartition du parc immobilier'),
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
    final range = await showDateRangePicker(
      context: context,
      firstDate: today.subtract(const Duration(days: 365)),
      lastDate: today,
      initialDateRange: DateTimeRange(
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
    return year + '-' + month + '-' + day;
  }

  static int _mapInt(dynamic value) {
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }
}

class _UnavailableMetricsCard extends StatelessWidget {
  final Map<String, String> metrics;

  const _UnavailableMetricsCard({required this.metrics});

  static const _labels = <String, String>{
    'owners_pending_verification': 'Vérification des propriétaires',
    'visits_disputed': 'Visites contestées',
    'admin_notifications_pending': 'Notifications administratives à traiter',
    'available_homes_historical': 'Évolution historique des logements disponibles',
    'review_publication_history': 'Historique des publications d’avis',
  };

  static const _reasons = <String, String>{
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
  };

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Column(
        children: [
          for (final entry in metrics.entries)
            ListTile(
              dense: true,
              title: Text(_labels[entry.key] ?? entry.key),
              subtitle: Text(
                _reasons[entry.value] ?? 'Donnée indisponible.',
              ),
              leading: const Icon(Icons.info_outline),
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
      padding: const EdgeInsets.fromLTRB(2, 22, 2, 10),
      child: Text(
        title,
        style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
      ),
    );
  }
}

class _DashboardMetricCard extends StatelessWidget {
  final String title;
  final int value;

  const _DashboardMetricCard({required this.title, required this.value});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        title: Text(title),
        trailing: Text(
          value.toString(),
          style: Theme.of(context).textTheme.titleLarge,
        ),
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
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Text(title + ' : aucune donnée pour cette période.'),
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

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 12),
            SizedBox(
              height: 190,
              child: LineChart(
                LineChartData(
                  minY: 0,
                  maxY: maxValue == 0 ? 1 : maxValue * 1.2,
                  gridData: const FlGridData(show: true),
                  borderData: FlBorderData(show: false),
                  titlesData: const FlTitlesData(show: false),
                  lineTouchData: const LineTouchData(enabled: true),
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
                        color: item.color,
                        barWidth: 2.5,
                        dotData: const FlDotData(show: false),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 14,
              runSpacing: 8,
              children: [
                for (final item in series)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 9,
                        height: 9,
                        decoration: BoxDecoration(
                          color: item.color,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(item.label, style: Theme.of(context).textTheme.bodySmall),
                    ],
                  ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              (rows.first['date']?.toString() ?? '') +
                  ' — ' +
                  (rows.last['date']?.toString() ?? ''),
              style: Theme.of(context).textTheme.labelSmall,
            ),
          ],
        ),
      ),
    );
  }

  double _number(dynamic value) {
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '') ?? 0;
  }
}

class _DashboardDistributionCard extends StatelessWidget {
  final String title;
  final List<Map<String, dynamic>> rows;

  const _DashboardDistributionCard({
    required this.title,
    required this.rows,
  });

  @override
  Widget build(BuildContext context) {
    final maximum = rows.fold<int>(
      0,
      (current, row) {
        final count = (row['count'] as num? ?? 0).toInt();
        return count > current ? count : current;
      },
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 12),
            if (rows.isEmpty)
              const Text('Aucune donnée disponible.')
            else
              for (final row in rows) ...[
                Row(
                  children: [
                    Expanded(child: Text(row['label']?.toString() ?? 'Non défini')),
                    Text((row['count'] ?? 0).toString()),
                  ],
                ),
                const SizedBox(height: 5),
                LinearProgressIndicator(
                  value: maximum == 0
                      ? 0
                      : ((row['count'] as num? ?? 0).toDouble() / maximum)
                          .clamp(0.0, 1.0).toDouble(),
                ),
                const SizedBox(height: 12),
              ],
          ],
        ),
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
    final counts = visits['by_status'] is Map
        ? Map<String, dynamic>.from(visits['by_status'] as Map)
        : <String, dynamic>{};

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          children: [
            for (final entry in _labels.entries)
              ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: Text(entry.value),
                trailing: Text((counts[entry.key] ?? 0).toString()),
              ),
          ],
        ),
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
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Column(
          children: [
            if (items.isEmpty)
              const Padding(
                padding: EdgeInsets.all(18),
                child: Text('Aucun événement enregistré pour cette période.'),
              )
            else
              for (final item in items)
                ListTile(
                  leading: Icon(_iconFor(item.type)),
                  title: Text(item.label),
                  subtitle: Text(
                    item.occurredAt?.toLocal().toString().substring(0, 16) ??
                        'Date indisponible',
                  ),
                  trailing: _canOpen(item)
                      ? const Icon(Icons.chevron_right_rounded)
                      : null,
                  onTap: _canOpen(item)
                      ? () => _openTarget(context, item)
                      : null,
                ),
            if (hasMore)
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 4, 12, 10),
                child: OutlinedButton(
                  onPressed: loading ? null : onLoadMore,
                  child: Text(loading ? 'Chargement…' : 'Charger plus'),
                ),
              ),
          ],
        ),
      ),
    );
  }

  bool _canOpen(AdminDashboardActivity item) =>
      item.targetId != null &&
      (item.targetType == 'listing' || item.targetType == 'user');

  IconData _iconFor(String type) => switch (type) {
        'listing' || 'listing_published' => Icons.home_work_outlined,
        'visit' => Icons.calendar_month_outlined,
        'review_report' => Icons.rate_review_outlined,
        'support_ticket' => Icons.support_agent_outlined,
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
    }
  }
}

class _UsersTab extends StatefulWidget {
  final LogeFacileAdminProvider provider;

  const _UsersTab({required this.provider});

  @override
  State<_UsersTab> createState() => _UsersTabState();
}

class _UsersTabState extends State<_UsersTab> {
  String _search = '';
  String _status = '';

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: () => widget.provider.loadUsers(search: _search, status: _status),
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            decoration: const InputDecoration(
              labelText: 'Rechercher un compte',
              prefixIcon: Icon(Icons.search),
            ),
            onSubmitted: (value) {
              _search = value.trim();
              widget.provider.loadUsers(search: _search, status: _status);
            },
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: _status,
            decoration: const InputDecoration(labelText: 'Statut'),
            items: const [
              DropdownMenuItem(value: '', child: Text('Tous')),
              DropdownMenuItem(value: 'active', child: Text('Actifs')),
              DropdownMenuItem(value: 'deactivated', child: Text('Désactivés')),
            ],
            onChanged: (value) {
              _status = value ?? '';
              widget.provider.loadUsers(search: _search, status: _status);
            },
          ),
          const SizedBox(height: 12),
          ...widget.provider.users.map(
            (user) => Card(
              child: ListTile(
                title: Text(user.name),
                subtitle: Text(
                  '${user.email}\n${user.roles.join(", ")} • ${user.accountStatus}',
                ),
                isThreeLine: true,
                trailing: ElevatedButton(
                  onPressed: widget.provider.actionLoading
                      ? null
                      : () => widget.provider.toggleUser(user),
                  child: Text(user.isActive ? 'Désactiver' : 'Réactiver'),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ListingsTab extends StatefulWidget {
  final LogeFacileAdminProvider provider;

  const _ListingsTab({required this.provider});

  @override
  State<_ListingsTab> createState() => _ListingsTabState();
}

class _ListingsTabState extends State<_ListingsTab> {
  String _search = '';
  String _moderationStatus = '';

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: () => widget.provider.loadListings(search: _search, moderationStatus: _moderationStatus),
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            decoration: const InputDecoration(
              labelText: 'Rechercher une annonce',
              prefixIcon: Icon(Icons.search),
            ),
            onSubmitted: (value) {
              _search = value.trim();
              widget.provider.loadListings(
                search: _search,
                moderationStatus: _moderationStatus,
              );
            },
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: _moderationStatus,
            decoration: const InputDecoration(labelText: 'Modération'),
            items: const [
              DropdownMenuItem(value: '', child: Text('Tous')),
              DropdownMenuItem(value: 'normal', child: Text('Normal')),
              DropdownMenuItem(value: 'flagged', child: Text('Signalé')),
              DropdownMenuItem(value: 'removed', child: Text('Retiré')),
            ],
            onChanged: (value) {
              _moderationStatus = value ?? '';
              widget.provider.loadListings(
                search: _search,
                moderationStatus: _moderationStatus,
              );
            },
          ),
          const SizedBox(height: 12),
          ...widget.provider.listings.map(
            (listing) => Card(
              child: ListTile(
                title: Text(listing.title),
                subtitle: Text(
                  '${listing.neighborhood} • ${listing.monthlyRent > 0 ? '${listing.monthlyRent.toStringAsFixed(0)} ${listing.currency}' : 'Loyer à compléter'}\n'
                  '${listing.status} • modération: ${listing.moderationStatus}',
                ),
                isThreeLine: true,
                onTap: () => Navigator.pushNamed(
                  context,
                  AppRoutes.adminListingDetail,
                  arguments: {'listingId': listing.id},
                ),
                trailing: listing.moderationStatus == 'removed'
                    ? TextButton(
                        onPressed: widget.provider.actionLoading
                            ? null
                            : () => widget.provider.moderateListing(
                                listing,
                                'normal',
                                null,
                              ),
                        child: const Text('Restaurer'),
                      )
                    : TextButton(
                        onPressed: widget.provider.actionLoading
                            ? null
                            : () => _confirmRemoval(
                                context,
                                widget.provider,
                                listing,
                              ),
                        child: const Text('Retirer'),
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmRemoval(
    BuildContext context,
    LogeFacileAdminProvider provider,
    AdminListingSummary listing,
  ) async {
    final controller = TextEditingController();
    final reason = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Retirer cette annonce ?'),
        content: TextField(
          controller: controller,
          maxLines: 3,
          decoration: const InputDecoration(labelText: 'Motif obligatoire'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: const Text('Retirer'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (reason != null && reason.length >= 5) {
      await provider.moderateListing(listing, 'removed', reason);
    } else if (reason != null && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Le motif doit contenir au moins 5 caractères.'),
        ),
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
    return SizedBox(
      width: 150,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('$value', style: Theme.of(context).textTheme.headlineSmall),
              Text(label),
            ],
          ),
        ),
      ),
    );
  }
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
