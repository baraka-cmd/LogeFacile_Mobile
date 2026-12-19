import 'dart:io';

import 'package:fl_chart/fl_chart.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../routes/app_routes.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../data/sources/admin_real_estate_report_api.dart';
import '../widgets/admin_error_state.dart';
import '../widgets/admin_loading_state.dart';
import '../widgets/admin_scaffold.dart';

enum _ReportTab {
  overview('Vue générale', 'overview', 'admin.dashboard.view'),
  users('Utilisateurs', 'users', 'admin.users.view'),
  listings('Annonces', 'listings', 'admin.listings.view'),
  visits('Visites', 'visits', 'admin.visits.view'),
  reviews('Avis', 'reviews', 'admin.listing_reviews.view'),
  support('Assistance', 'support', 'admin.support.view');

  const _ReportTab(this.label, this.endpoint, this.permission);
  final String label;
  final String endpoint;
  final String permission;
}

class AdminRealEstateReportsScreen extends StatefulWidget {
  const AdminRealEstateReportsScreen({super.key, this.api});

  final AdminRealEstateReportApi? api;

  @override
  State<AdminRealEstateReportsScreen> createState() =>
      _AdminRealEstateReportsScreenState();
}

class _AdminRealEstateReportsScreenState extends State<AdminRealEstateReportsScreen> {
  late final AdminRealEstateReportApi _api =
      widget.api ?? AdminRealEstateReportApi();
  _ReportTab _selected = _ReportTab.overview;
  String _period = '30d';
  String _groupBy = 'day';
  DateTimeRange? _customRange;
  final Map<String, String> _filters = {};
  Map<String, dynamic>? _data;
  Object? _error;
  bool _loading = true;
  int _requestId = 0;
  int _page = 1;
  int _lastPage = 1;
  int _totalRows = 0;
  late List<_ReportTab> _available;

  @override
  void initState() {
    super.initState();
    final user = context.read<AuthProvider>().user;
    _available = _ReportTab.values.where((tab) =>
      user?.isAdmin == true || user?.permissions.contains(tab.permission) == true
    ).toList();
    if (_available.isEmpty) _available = [];
    if (_available.isNotEmpty) _selected = _available.first;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _available.isNotEmpty) _load();
    });
  }

  Future<void> _load() async {
    if (_available.isEmpty) return;
    final requestId = ++_requestId;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await _api.getReport(
        report: _selected.endpoint,
        period: _period,
        from: _period == 'custom' ? _formatDate(_customRange!.start) : null,
        to: _period == 'custom' ? _formatDate(_customRange!.end) : null,
        timezone: 'Africa/Kinshasa',
        groupBy: _groupBy,
        filters: Map.unmodifiable(_filters),
        page: _page,
        perPage: 25,
      );
      if (!mounted || requestId != _requestId) return;
      final rows = data['rows'] is Map ? Map<String, dynamic>.from(data['rows'] as Map) : <String, dynamic>{};
      setState(() {
        _data = data;
        _page = (rows['current_page'] as num?)?.toInt() ?? _page;
        _lastPage = (rows['last_page'] as num?)?.toInt() ?? 1;
        _totalRows = (rows['total'] as num?)?.toInt() ?? 0;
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
      title: 'Analyses immobilières',
      subtitle: 'Observation et pilotage de l’activité LogeFacile',
      currentRoute: AppRoutes.adminMarketplaceReports,
      onNavigate: (route) {
        if (route.isNotEmpty) Navigator.of(context).pushNamed(route);
      },
      onNotificationsTap: () =>
          Navigator.of(context).pushNamed(AppRoutes.adminNotifications),
      onLogout: () {},
      child: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_available.isEmpty) {
      return const Center(child: Text('Aucune permission de consultation des rapports.'));
    }
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _buildFilters(),
          const SizedBox(height: 12),
          _buildDomainFilters(),
          const SizedBox(height: 14),
          SizedBox(
            height: 44,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _available.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final tab = _available[index];
                return ChoiceChip(
                  label: Text(tab.label),
                  selected: tab == _selected,
                  onSelected: (_) {
                    setState(() {
                      _selected = tab;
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
          if (_loading && _data == null)
            const AdminLoadingState(type: AdminLoadingType.list, itemCount: 4)
          else if (_error != null && _data == null)
            AdminErrorState(message: '$_error', onRetry: _load)
          else if (_loading)
            const LinearProgressIndicator()
          else if (_error != null)
            AdminErrorState(message: '$_error', onRetry: _load)
          else if (_data != null)
            _selected == _ReportTab.overview
                ? _buildOverview(_data!)
                : _buildReport(_data!),
        ],
      ),
    );
  }

  Widget _buildFilters() {
    const periods = {
      '7d': '7 jours',
      '30d': '30 jours',
      '90d': '90 jours',
      '12m': '12 mois',
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(children: [
          const Expanded(child: Text('Période analysée', style: TextStyle(fontWeight: FontWeight.w600))),
          TextButton.icon(
            onPressed: _chooseCustomPeriod,
            icon: const Icon(Icons.date_range_outlined, size: 17),
            label: const Text('Personnaliser'),
          ),
        ]),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          children: periods.entries.map((entry) => ChoiceChip(
            label: Text(entry.value),
            selected: _period == entry.key,
            onSelected: (_) {
              setState(() {
                _period = entry.key;
                _data = null;
                _page = 1;
              });
              _load();
            },
          )).toList(),
        ),
        const SizedBox(height: 10),
        LayoutBuilder(
          builder: (context, constraints) {
            final granularity = DropdownButton<String>(
              value: _groupBy,
              items: const [
                DropdownMenuItem(value: 'day', child: Text('Jour')),
                DropdownMenuItem(value: 'week', child: Text('Semaine')),
                DropdownMenuItem(value: 'month', child: Text('Mois')),
              ],
              onChanged: (value) {
                if (value == null) return;
                setState(() {
                  _groupBy = value;
                  _data = null;
                });
                _load();
              },
            );
            final exportAction = _selected != _ReportTab.overview
                ? PopupMenuButton<String>(
                    tooltip: 'Exporter le rapport',
                    icon: const Icon(Icons.download_outlined),
                    onSelected: _export,
                    itemBuilder: (_) => const [
                      PopupMenuItem(value: 'csv', child: Text('Exporter en CSV')),
                      PopupMenuItem(value: 'xlsx', child: Text('Exporter en Excel')),
                      PopupMenuItem(value: 'pdf', child: Text('Exporter en PDF')),
                    ],
                  )
                : const SizedBox.shrink();
            if (constraints.maxWidth < 420) {
              return Wrap(
                spacing: 8,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  const Text('Granularité', style: TextStyle(fontSize: 12)),
                  granularity,
                  exportAction,
                ],
              );
            }
            return Row(
              children: [
                const Text('Granularité', style: TextStyle(fontSize: 12)),
                const SizedBox(width: 10),
                granularity,
                const Spacer(),
                exportAction,
              ],
            );
          },
        ),
      ],
    );
  }


  Widget _buildDomainFilters() {
    final options = switch (_selected) {
      _ReportTab.users => <String, List<String>>{
          'role': ['owner', 'tenant'],
          'status': ['active', 'suspended', 'banned'],
        },
      _ReportTab.listings => <String, List<String>>{
          'property_type': ['apartment', 'house', 'studio', 'villa'],
          'availability_status': ['available', 'rented'],
          'moderation_status': ['normal', 'pending', 'flagged', 'removed'],
        },
      _ReportTab.visits => <String, List<String>>{
          'status': ['pending', 'awaiting_tenant_confirmation', 'reschedule_pending', 'confirmed', 'rejected', 'cancelled', 'completed', 'no_show', 'expired'],
        },
      _ReportTab.reviews => <String, List<String>>{
          'rating': ['1', '2', '3', '4', '5'],
          'status': ['published', 'pending', 'hidden', 'rejected', 'removed'],
        },
      _ReportTab.support => <String, List<String>>{
          'priority': ['low', 'medium', 'high', 'urgent'],
          'category': ['account', 'technical', 'other', 'listing', 'visit', 'review'],
          'status': ['open', 'pending', 'resolved', 'closed', 'reopened'],
        },
      _ => <String, List<String>>{},
    };
    if (options.isEmpty) return const SizedBox.shrink();
    return Wrap(
      spacing: 10,
      runSpacing: 8,
      children: [
        if (_selected == _ReportTab.listings)
          SizedBox(
            width: 175,
            child: TextFormField(
              key: ValueKey('neighborhood-${_filters['neighborhood'] ?? ''}'),
              initialValue: _filters['neighborhood'],
              decoration: const InputDecoration(labelText: 'Quartier', isDense: true, border: OutlineInputBorder()),
              onFieldSubmitted: (value) {
                setState(() {
                  if (value.trim().isEmpty) { _filters.remove('neighborhood'); }
                  else { _filters['neighborhood'] = value.trim(); }
                  _page = 1;
                  _data = null;
                });
                _load();
              },
            ),
          ),
        if (_selected == _ReportTab.visits || _selected == _ReportTab.reviews)
          SizedBox(
            width: 175,
            child: TextFormField(
              key: ValueKey('listing-id-${_filters['listing_id'] ?? ''}'),
              initialValue: _filters['listing_id'],
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'ID de l’annonce', isDense: true, border: OutlineInputBorder()),
              onFieldSubmitted: (value) {
                setState(() {
                  if (value.trim().isEmpty) { _filters.remove('listing_id'); }
                  else { _filters['listing_id'] = value.trim(); }
                  _page = 1;
                  _data = null;
                });
                _load();
              },
            ),
          ),
        ...options.entries.map((entry) {
        final selected = _filters[entry.key] ?? '';
        return SizedBox(
          width: 175,
          child: DropdownButtonFormField<String>(
            value: selected,
            isExpanded: true,
            decoration: InputDecoration(
              labelText: _label(entry.key),
              isDense: true,
              border: const OutlineInputBorder(),
              contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
            ),
            items: [
              const DropdownMenuItem(value: '', child: Text('Tous')),
              ...entry.value.map((value) => DropdownMenuItem(
                value: value,
                child: Text(_label(value), overflow: TextOverflow.ellipsis),
              )),
            ],
            onChanged: (value) {
              setState(() {
                if (value == null || value.isEmpty) {
                  _filters.remove(entry.key);
                } else {
                  _filters[entry.key] = value;
                }
                _page = 1;
                _data = null;
              });
              _load();
            },
          ),
        );
      }).toList(),
      ],
    );
  }

  Future<void> _chooseCustomPeriod() async {
    final now = DateTime.now();
    final selected = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime(now.year, now.month, now.day),
      initialDateRange: _customRange ?? DateTimeRange(
        start: now.subtract(const Duration(days: 29)),
        end: now,
      ),
    );
    if (selected == null || !mounted) return;
    setState(() {
      _customRange = selected;
      _period = 'custom';
      _data = null;
    });
    _load();
  }

  Future<void> _export(String format) async {
    try {
      final bytes = await _api.exportReport(
        report: _selected.endpoint,
        format: format,
        period: _period,
        timezone: 'Africa/Kinshasa',
        from: _period == 'custom' ? _formatDate(_customRange!.start) : null,
        to: _period == 'custom' ? _formatDate(_customRange!.end) : null,
        filters: Map.unmodifiable(_filters),
      );
      final directory = await getTemporaryDirectory();
      final file = File('${directory.path}/logefacile_${_selected.endpoint}_${DateTime.now().millisecondsSinceEpoch}.$format');
      await file.writeAsBytes(bytes, flush: true);
      if (!mounted) return;
      final result = await OpenFilex.open(file.path);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(result.type == ResultType.done
          ? 'Export généré et ouvert.'
          : 'Export enregistré : ${file.path}'),
      ));
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Échec de l’export : $error')),
      );
    }
  }

  String _formatDate(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

  Widget _buildOverview(Map<String, dynamic> data) {
    final reports = _map(data['reports']);
    if (reports.isEmpty) {
      return const _EmptyReport(message: 'Aucune donnée accessible pour cette vue.');
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final entry in reports.entries) ...[
          Text(_label(entry.key), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
          const SizedBox(height: 8),
          _summaryCards(_map(entry.value)),
          const SizedBox(height: 18),
        ],
      ],
    );
  }

  Widget _buildReport(Map<String, dynamic> data) {
    final summary = _map(data['summary']);
    final series = _list(data['series']);
    final breakdown = _map(data['breakdown']);
    final unavailable = _map(data['unavailable_metrics']);
    final definitions = _map(data['definitions']);
    if (summary.isEmpty && breakdown.isEmpty) {
      return const _EmptyReport(message: 'Aucune donnée disponible pour la période sélectionnée.');
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _summaryCards(summary),
        const SizedBox(height: 12),
        _buildComparison(_map(data['comparison'])),
        const SizedBox(height: 18),
        if (series.isNotEmpty) ...[
          const Text('Évolution sur la période', style: TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 10),
          _seriesChart(series),
          const SizedBox(height: 20),
        ],
        for (final entry in breakdown.entries) ...[
          Text(_label(entry.key), style: const TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          _breakdown(entry.value),
          const SizedBox(height: 18),
        ],
        if (unavailable.isNotEmpty)
          ExpansionTile(
            tilePadding: EdgeInsets.zero,
            title: const Text('Indicateurs indisponibles et limites'),
            children: unavailable.entries.map((e) => ListTile(
              dense: true,
              title: Text(_label(e.key)),
              subtitle: Text(e.value.toString()),
            )).toList(),
          ),
        _buildRows(_map(data['rows'])),
        if (definitions.isNotEmpty)
          ExpansionTile(
            tilePadding: EdgeInsets.zero,
            title: const Text('Définitions des indicateurs'),
            children: definitions.entries.map((e) => ListTile(
              dense: true,
              title: Text(_label(e.key)),
              subtitle: Text(e.value.toString()),
            )).toList(),
          ),
        if (data['generated_at'] != null)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Text('Généré le ${data['generated_at']}', style: Theme.of(context).textTheme.bodySmall),
          ),
      ],
    );
  }



  Widget _buildComparison(Map<String, dynamic> comparison) {
    final metrics = _map(comparison['metrics']);
    if (metrics.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Comparaison avec la période précédente', style: TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        ...metrics.entries.map((entry) {
          final metric = _map(entry.value);
          final current = metric['current'] ?? 0;
          final previous = metric['previous'] ?? 0;
          final change = metric['change_percent'];
          final changeLabel = change == null
              ? ((current as num) > 0 ? 'Nouveau' : '—')
              : '${(change as num) > 0 ? '+' : ''}${change.toString()} %';
          return ListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            title: Text(_label(entry.key)),
            subtitle: Text('Actuel : $current · Précédent : $previous'),
            trailing: Text(changeLabel, style: const TextStyle(fontWeight: FontWeight.w700)),
          );
        }),
      ],
    );
  }

  Widget _buildRows(Map<String, dynamic> paginator) {
    final raw = paginator['data'];
    if (raw is! List || raw.isEmpty) {
      return const _EmptyReport(message: 'Aucune ligne détaillée pour cette période.');
    }
    final rows = raw.whereType<Map>().map((row) => Map<String, dynamic>.from(row)).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Données détaillées ($_totalRows)', style: const TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        ...rows.map((row) {
          final entries = row.entries.where((entry) => entry.value != null).toList();
          final titleEntry = entries.isEmpty ? null : entries.first;
          final subtitle = entries.skip(1).map((e) => '${_label(e.key)} : ${e.value}').join(' · ');
          return Card(
            child: ListTile(
              dense: true,
              title: Text(titleEntry == null ? 'Élément' : '${_label(titleEntry.key)} : ${titleEntry.value}'),
              subtitle: subtitle.isEmpty ? null : Text(subtitle),
            ),
          );
        }),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Page $_page / $_lastPage', style: Theme.of(context).textTheme.bodySmall),
            Row(children: [
              IconButton(
                tooltip: 'Page précédente',
                onPressed: _page > 1 ? () {
                  setState(() { _page--; _data = null; });
                  _load();
                } : null,
                icon: const Icon(Icons.chevron_left),
              ),
              IconButton(
                tooltip: 'Page suivante',
                onPressed: _page < _lastPage ? () {
                  setState(() { _page++; _data = null; });
                  _load();
                } : null,
                icon: const Icon(Icons.chevron_right),
              ),
            ]),
          ],
        ),
      ],
    );
  }

  Widget _summaryCards(Map<String, dynamic> summary) {
    if (summary.isEmpty) return const _EmptyReport(message: 'Aucun indicateur disponible.');
    final entries = summary.entries.toList();
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: entries.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
        childAspectRatio: 1.45,
      ),
      itemBuilder: (context, index) {
        final entry = entries[index];
        final value = entry.value;
        return Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(_label(entry.key), maxLines: 2, overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall),
                const SizedBox(height: 7),
                Text(value == null ? '—' : value is num ? value.toString() : value.toString(),
                  maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700, color: AppColors.primary)),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _seriesChart(List<Map<String, dynamic>> rows) {
    final points = <FlSpot>[];
    for (var i = 0; i < rows.length; i++) {
      final value = rows[i]['value'];
      points.add(FlSpot(i.toDouble(), value is num ? value.toDouble() : 0));
    }
    if (points.isEmpty) return const _EmptyReport(message: 'Aucune évolution à afficher.');
    final maxY = points.map((e) => e.y).fold<double>(0, (a, b) => a > b ? a : b);
    return SizedBox(
      height: 190,
      child: LineChart(LineChartData(
        minY: 0,
        maxY: maxY == 0 ? 1 : maxY * 1.2,
        gridData: const FlGridData(show: true, drawVerticalLine: false),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          bottomTitles: AxisTitles(sideTitles: SideTitles(
            showTitles: true,
            interval: (rows.length / 4).ceilToDouble().clamp(1, 999),
            getTitlesWidget: (value, meta) {
              final index = value.toInt();
              if (index < 0 || index >= rows.length) return const SizedBox.shrink();
              return Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(rows[index]['period']?.toString() ?? '', style: const TextStyle(fontSize: 8)),
              );
            },
          )),
        ),
        lineBarsData: [LineChartBarData(
          spots: points,
          isCurved: true,
          barWidth: 2.5,
          dotData: const FlDotData(show: false),
          belowBarData: BarAreaData(show: true),
        )],
      )),
    );
  }

  Widget _breakdown(dynamic raw) {
    if (raw is! List || raw.isEmpty) return const _EmptyReport(message: 'Aucune répartition disponible.');
    final rows = raw.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
    final max = rows.map((e) => (e['value'] as num?)?.toDouble() ?? 0)
        .fold<double>(0, (a, b) => a > b ? a : b);
    return Column(
      children: rows.map((row) {
        final value = (row['value'] as num?)?.toDouble() ?? 0;
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                Expanded(child: Text(row['label']?.toString() ?? '—', style: const TextStyle(fontSize: 12))),
                Text(value.toStringAsFixed(value % 1 == 0 ? 0 : 1), style: const TextStyle(fontWeight: FontWeight.w600)),
              ]),
              const SizedBox(height: 5),
              LinearProgressIndicator(value: max <= 0 ? 0 : value / max, minHeight: 6),
            ],
          ),
        );
      }).toList(),
    );
  }

  Map<String, dynamic> _map(dynamic value) =>
      value is Map ? Map<String, dynamic>.from(value) : <String, dynamic>{};

  List<Map<String, dynamic>> _list(dynamic value) => value is List
      ? value.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList()
      : <Map<String, dynamic>>[];

  String _label(String key) => key
      .replaceAll('_', ' ')
      .replaceFirstMapped(RegExp(r'^[a-z]'), (m) => m[0]!.toUpperCase());

}

class _EmptyReport extends StatelessWidget {
  const _EmptyReport({required this.message});
  final String message;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(22),
    child: Center(child: Text(message, textAlign: TextAlign.center)),
  );
}
