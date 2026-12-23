import 'dart:io';

import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../routes/app_routes.dart';
import '../../../shared/auth/presentation/providers/auth_provider.dart';
import '../../data/sources/admin_real_estate_report_api.dart';
import '../widgets/admin_error_state.dart';
import '../widgets/admin_loading_state.dart';
import '../widgets/admin_scaffold.dart';

enum _ReportTab {
  overview(
    'Vue générale',
    'overview',
    'admin.reports.view',
    Icons.space_dashboard_outlined,
  ),
  users('Utilisateurs', 'users', 'admin.users.view', Icons.people_alt_outlined),
  listings(
    'Annonces',
    'listings',
    'admin.listings.view',
    Icons.apartment_outlined,
  ),
  visits(
    'Visites',
    'visits',
    'admin.visits.view',
    Icons.event_available_outlined,
  ),
  reviews(
    'Avis',
    'reviews',
    'admin.listing_reviews.view',
    Icons.star_outline_rounded,
  ),
  support(
    'Assistance',
    'support',
    'admin.support.view',
    Icons.support_agent_outlined,
  );

  const _ReportTab(this.label, this.endpoint, this.permission, this.icon);
  final String label;
  final String endpoint;
  final String permission;
  final IconData icon;
}

class AdminRealEstateReportsScreen extends StatefulWidget {
  const AdminRealEstateReportsScreen({super.key, this.api});

  final AdminRealEstateReportApi? api;

  @override
  State<AdminRealEstateReportsScreen> createState() =>
      _AdminRealEstateReportsScreenState();
}

class _AdminRealEstateReportsScreenState
    extends State<AdminRealEstateReportsScreen> {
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
  late bool _canExport;

  @override
  void initState() {
    super.initState();
    final user = context.read<AuthProvider>().user;
    _canExport =
        user?.isAdmin == true ||
        user?.permissions.contains('admin.reports.export') == true;
    _available = _ReportTab.values
        .where(
          (tab) =>
              user?.isAdmin == true ||
              user?.permissions.contains(tab.permission) == true,
        )
        .toList();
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
      final rows = data['rows'] is Map
          ? Map<String, dynamic>.from(data['rows'] as Map)
          : <String, dynamic>{};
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
      currentRoute: AppRoutes.adminRealEstateReports,
      onNavigate: (route) {
        if (route.isNotEmpty) Navigator.of(context).pushNamed(route);
      },
      onNotificationsTap: () =>
          Navigator.of(context).pushNamed(AppRoutes.adminNotifications),
      child: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_available.isEmpty) {
      return const Center(
        child: Text('Aucune permission de consultation des rapports.'),
      );
    }
    return RefreshIndicator(
      onRefresh: _load,
      child: SingleChildScrollView(
        key: const ValueKey('real-estate-reports-scroll'),
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildFilters(),
            const SizedBox(height: 14),
            _buildReportSelector(),
            const SizedBox(height: 14),
            _buildDomainFilters(),
            const SizedBox(height: 18),
            if (_loading && _data == null)
              const AdminLoadingState(type: AdminLoadingType.list, itemCount: 4)
            else if (_error != null && _data == null)
              AdminErrorState(message: '$_error', onRetry: _load)
            else if (_loading)
              const LinearProgressIndicator()
            else if (_error != null)
              AdminErrorState(message: '$_error', onRetry: _load)
            else if (_data != null)
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 220),
                child: KeyedSubtree(
                  key: ValueKey('${_selected.endpoint}-${_data.hashCode}'),
                  child: _selected == _ReportTab.overview
                      ? _buildOverview(_data!)
                      : _buildReport(_data!),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildReportSelector() {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: _surfaceDecoration(),
      child: SizedBox(
        height: 44,
        child: ListView.separated(
          key: const ValueKey('real-estate-report-tabs'),
          scrollDirection: Axis.horizontal,
          itemCount: _available.length,
          separatorBuilder: (_, _) => const SizedBox(width: 8),
          itemBuilder: (context, index) {
            final tab = _available[index];
            final selected = tab == _selected;
            return ChoiceChip(
              avatar: Icon(
                tab.icon,
                size: 17,
                color: selected ? AppColors.black : AppColors.textSecondary,
              ),
              label: Text(tab.label),
              selected: selected,
              showCheckmark: false,
              backgroundColor: AppColors.surfaceMuted,
              selectedColor: AppColors.accentSoft,
              side: BorderSide(
                color: selected ? AppColors.accent : AppColors.border,
              ),
              labelStyle: TextStyle(
                color: AppColors.textPrimary,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                fontSize: 12,
              ),
              onSelected: (_) {
                if (tab == _selected) return;
                setState(() {
                  _selected = tab;
                  _filters.clear();
                  _data = null;
                  _page = 1;
                  _lastPage = 1;
                  _totalRows = 0;
                });
                _load();
              },
            );
          },
        ),
      ),
    );
  }

  Widget _buildFilters() {
    const periods = {
      'today': 'Aujourd’hui',
      '7d': '7 jours',
      '30d': '30 jours',
      '90d': '90 jours',
      'month_to_date': 'Ce mois',
      'previous_month': 'Mois précédent',
      '12m': '12 mois',
      'year_to_date': 'Cette année',
    };
    final theme = Theme.of(context);
    final activeRange = _period == 'custom' && _customRange != null
        ? '${DateFormat('dd/MM/yyyy').format(_customRange!.start)} – ${DateFormat('dd/MM/yyyy').format(_customRange!.end)}'
        : 'Fuseau horaire : Africa/Kinshasa';
    final periodChips = [
      ...periods.entries.map(
        (entry) => _periodChip(
          label: entry.value,
          selected: _period == entry.key,
          onSelected: () {
            if (_period == entry.key) return;
            setState(() {
              _period = entry.key;
              _data = null;
              _page = 1;
            });
            _load();
          },
        ),
      ),
      if (_period == 'custom' && _customRange != null)
        _periodChip(
          label: 'Personnalisée',
          selected: true,
          onSelected: _chooseCustomPeriod,
        ),
    ];
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _surfaceDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: AppColors.accentSoft,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.calendar_month_outlined,
                  color: AppColors.black,
                  size: 20,
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Période analysée',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      activeRange,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              OutlinedButton.icon(
                onPressed: _chooseCustomPeriod,
                icon: const Icon(Icons.tune_rounded, size: 16),
                label: const Text('Personnaliser'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.textPrimary,
                  side: const BorderSide(color: AppColors.border),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  textStyle: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 40,
            child: SingleChildScrollView(
              key: const ValueKey('real-estate-report-periods'),
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (var index = 0; index < periodChips.length; index++) ...[
                    if (index > 0) const SizedBox(width: 8),
                    periodChips[index],
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          LayoutBuilder(
            builder: (context, constraints) {
              final exportAction =
                  _selected != _ReportTab.overview && _canExport
                  ? PopupMenuButton<String>(
                      tooltip: 'Exporter le rapport',
                      onSelected: _export,
                      itemBuilder: (_) => const [
                        PopupMenuItem(
                          value: 'csv',
                          child: Row(
                            children: [
                              Icon(Icons.table_view_outlined, size: 18),
                              SizedBox(width: 10),
                              Text('Exporter en CSV'),
                            ],
                          ),
                        ),
                      ],
                      child: Container(
                        height: 44,
                        width: 44,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: AppColors.surfaceMuted,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: const Icon(
                          Icons.download_outlined,
                          size: 20,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    )
                  : const SizedBox.shrink();
              final granularity = Container(
                height: 44,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: AppColors.surfaceMuted,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.border),
                ),
                child: DropdownButtonHideUnderline(
                  child: SizedBox(
                    width: 82,
                    child: DropdownButton<String>(
                      isExpanded: true,
                      value: _groupBy,
                      icon: const Icon(Icons.expand_more_rounded, size: 19),
                      items: const [
                        DropdownMenuItem(value: 'day', child: Text('Jour')),
                        DropdownMenuItem(value: 'week', child: Text('Semaine')),
                        DropdownMenuItem(value: 'month', child: Text('Mois')),
                      ],
                      onChanged: (value) {
                        if (value == null || value == _groupBy) return;
                        setState(() {
                          _groupBy = value;
                          _data = null;
                        });
                        _load();
                      },
                    ),
                  ),
                ),
              );
              final granularityControl = Tooltip(
                message: 'Granularité',
                child: granularity,
              );
              final isCompact = constraints.maxWidth < 390;
              final controls = Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (!isCompact) ...[
                    const Icon(
                      Icons.stacked_line_chart_rounded,
                      size: 17,
                      color: AppColors.textSecondary,
                    ),
                    const SizedBox(width: 7),
                  ],
                  Text(
                    'Granularité',
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontSize: isCompact ? 10 : null,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  SizedBox(width: isCompact ? 4 : 8),
                  granularityControl,
                ],
              );
              if (constraints.maxWidth < 390) {
                return Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Granularité',
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    granularityControl,
                    if (_canExport && _selected != _ReportTab.overview) ...[
                      const SizedBox(width: 8),
                      exportAction,
                    ],
                  ],
                );
              }
              return Row(
                children: [
                  controls,
                  const Spacer(),
                  if (_canExport && _selected != _ReportTab.overview)
                    exportAction,
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _periodChip({
    required String label,
    required bool selected,
    required VoidCallback onSelected,
  }) {
    return ChoiceChip(
      avatar: selected
          ? const Icon(Icons.check_rounded, size: 16, color: AppColors.black)
          : null,
      label: Text(label),
      selected: selected,
      showCheckmark: false,
      backgroundColor: AppColors.surfaceMuted,
      selectedColor: AppColors.accentSoft,
      side: BorderSide(color: selected ? AppColors.accent : AppColors.border),
      labelStyle: TextStyle(
        color: AppColors.textPrimary,
        fontSize: 12,
        fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
      ),
      onSelected: (_) => onSelected(),
    );
  }

  Widget _buildDomainFilters() {
    final options = switch (_selected) {
      _ReportTab.users => <String, List<String>>{
        'role': ['owner', 'seller', 'tenant', 'client'],
        'status': ['active', 'suspended', 'banned'],
      },
      _ReportTab.listings => <String, List<String>>{
        'publication_status': ['draft', 'published'],
        'property_type': ['apartment', 'house', 'studio', 'villa'],
        'availability_status': ['available', 'rented', 'unavailable'],
        'moderation_status': [
          'normal',
          'compliant',
          'pending',
          'under_review',
          'flagged',
          'removed',
          'reinstated',
        ],
      },
      _ReportTab.visits => <String, List<String>>{
        'status': [
          'pending',
          'awaiting_tenant_confirmation',
          'reschedule_pending',
          'confirmed',
          'rejected',
          'cancelled',
          'completed',
          'no_show',
          'expired',
        ],
      },
      _ReportTab.reviews => <String, List<String>>{
        'rating': ['1', '2', '3', '4', '5'],
        'status': ['published', 'pending', 'hidden', 'rejected', 'removed'],
      },
      _ReportTab.support => <String, List<String>>{
        'priority': ['low', 'medium', 'high', 'urgent'],
        'category': [
          'account',
          'technical',
          'other',
          'listing',
          'visit',
          'review',
        ],
        'status': ['open', 'pending', 'resolved', 'closed', 'reopened'],
      },
      _ => <String, List<String>>{},
    };
    if (options.isEmpty) return const SizedBox.shrink();
    final theme = Theme.of(context);
    final activeFilterCount = _filters.length;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _surfaceDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Affiner les résultats',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Filtrez les données de ${_selected.label.toLowerCase()}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              if (activeFilterCount > 0)
                TextButton.icon(
                  onPressed: () {
                    setState(() {
                      _filters.clear();
                      _page = 1;
                      _data = null;
                    });
                    _load();
                  },
                  icon: const Icon(Icons.restart_alt_rounded, size: 17),
                  label: const Text('Effacer'),
                ),
            ],
          ),
          const SizedBox(height: 14),
          LayoutBuilder(
            builder: (context, constraints) {
              final columns = constraints.maxWidth >= 740
                  ? 3
                  : constraints.maxWidth >= 390
                  ? 2
                  : 1;
              final fieldWidth =
                  (constraints.maxWidth - (columns - 1) * 10) / columns;
              final fields = <Widget>[];
              if (_selected == _ReportTab.listings) {
                fields.add(
                  SizedBox(
                    width: fieldWidth,
                    child: TextFormField(
                      key: ValueKey(
                        'neighborhood-${_filters['neighborhood'] ?? ''}',
                      ),
                      initialValue: _filters['neighborhood'],
                      decoration: _filterDecoration(
                        'Quartier',
                        Icons.location_on_outlined,
                      ),
                      onFieldSubmitted: (value) =>
                          _submitTextFilter('neighborhood', value),
                    ),
                  ),
                );
              }
              if (_selected == _ReportTab.visits ||
                  _selected == _ReportTab.reviews) {
                fields.add(
                  SizedBox(
                    width: fieldWidth,
                    child: TextFormField(
                      key: ValueKey(
                        'listing-id-${_filters['listing_id'] ?? ''}',
                      ),
                      initialValue: _filters['listing_id'],
                      keyboardType: TextInputType.number,
                      decoration: _filterDecoration(
                        'ID de l’annonce',
                        Icons.apartment_outlined,
                      ),
                      onFieldSubmitted: (value) =>
                          _submitTextFilter('listing_id', value),
                    ),
                  ),
                );
              }
              for (final entry in options.entries) {
                fields.add(
                  SizedBox(
                    width: fieldWidth,
                    child: DropdownButtonFormField<String>(
                      key: ValueKey('report-filter-${entry.key}'),
                      initialValue: _filters[entry.key] ?? '',
                      isExpanded: true,
                      decoration: _filterDecoration(
                        _label(entry.key),
                        _filterIcon(entry.key),
                      ),
                      items: [
                        const DropdownMenuItem(value: '', child: Text('Tous')),
                        ...entry.value.map(
                          (value) => DropdownMenuItem(
                            value: value,
                            child: Text(
                              _label(value),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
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
                  ),
                );
              }
              return Wrap(spacing: 10, runSpacing: 10, children: fields);
            },
          ),
        ],
      ),
    );
  }

  InputDecoration _filterDecoration(String label, IconData icon) =>
      InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, size: 18),
        filled: true,
        fillColor: AppColors.surfaceMuted,
        isDense: true,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.accent, width: 1.4),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 13,
        ),
      );

  IconData _filterIcon(String key) => switch (key) {
    'role' => Icons.badge_outlined,
    'status' ||
    'publication_status' ||
    'availability_status' => Icons.toggle_on_outlined,
    'property_type' || 'category' => Icons.category_outlined,
    'moderation_status' => Icons.fact_check_outlined,
    'rating' => Icons.star_outline_rounded,
    'priority' => Icons.flag_outlined,
    _ => Icons.filter_alt_outlined,
  };

  void _submitTextFilter(String key, String value) {
    setState(() {
      if (value.trim().isEmpty) {
        _filters.remove(key);
      } else {
        _filters[key] = value.trim();
      }
      _page = 1;
      _data = null;
    });
    _load();
  }

  Future<void> _chooseCustomPeriod() async {
    final now = DateTime.now();
    final selected = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime(now.year, now.month, now.day),
      initialDateRange:
          _customRange ??
          DateTimeRange(
            start: now.subtract(const Duration(days: 29)),
            end: now,
          ),
    );
    if (selected == null || !mounted) return;
    setState(() {
      _customRange = selected;
      _period = 'custom';
      _data = null;
      _page = 1;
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
      final file = File(
        '${directory.path}/logefacile_${_selected.endpoint}_${DateTime.now().millisecondsSinceEpoch}.$format',
      );
      await file.writeAsBytes(bytes, flush: true);
      if (!mounted) return;
      final result = await OpenFilex.open(file.path);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            result.type == ResultType.done
                ? 'Export généré et ouvert.'
                : 'Export enregistré : ${file.path}',
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Échec de l’export : $error')));
    }
  }

  String _formatDate(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

  Widget _buildOverview(Map<String, dynamic> data) {
    final reports = _map(data['reports']);
    if (reports.isEmpty) {
      return const _EmptyReport(
        message: 'Aucune donnée accessible pour cette vue.',
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final entry in reports.entries) ...[
          _sectionHeading(
            _label(entry.key),
            icon: _reportIcon(entry.key),
            subtitle: 'Indicateurs clés de la période',
          ),
          const SizedBox(height: 10),
          _summaryCards(_map(entry.value)),
          const SizedBox(height: 22),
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
      return const _EmptyReport(
        message: 'Aucune donnée disponible pour la période sélectionnée.',
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _summaryCards(summary),
        const SizedBox(height: 18),
        _buildComparison(_map(data['comparison'])),
        const SizedBox(height: 20),
        if (series.isNotEmpty) ...[
          _sectionHeading(
            'Évolution sur la période',
            icon: Icons.show_chart_rounded,
            subtitle: 'Tendance selon la granularité sélectionnée',
          ),
          const SizedBox(height: 10),
          _seriesChart(series),
          const SizedBox(height: 22),
        ],
        for (final entry in breakdown.entries) ...[
          _sectionHeading(
            _label(entry.key),
            icon: _filterIcon(entry.key),
            subtitle: 'Répartition des éléments sur la période',
          ),
          const SizedBox(height: 8),
          _breakdown(entry.value),
          const SizedBox(height: 22),
        ],
        if (unavailable.isNotEmpty)
          _buildExpandableDetails(
            title: 'Indicateurs indisponibles et limites',
            icon: Icons.info_outline_rounded,
            entries: unavailable,
          ),
        const SizedBox(height: 16),
        _buildRows(_map(data['rows'])),
        if (definitions.isNotEmpty)
          _buildExpandableDetails(
            title: 'Définitions des indicateurs',
            icon: Icons.menu_book_outlined,
            entries: definitions,
          ),
        if (data['generated_at'] != null)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Text(
              'Généré le ${_formatRecordValue(data['generated_at'], 'generated_at')}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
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
        _sectionHeading(
          'Comparaison avec la période précédente',
          icon: Icons.compare_arrows_rounded,
          subtitle: 'Suivez la progression de chaque indicateur',
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: _surfaceDecoration(),
          child: Column(
            children: [
              for (final entry in metrics.entries)
                _comparisonRow(entry.key, _map(entry.value)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _comparisonRow(String key, Map<String, dynamic> metric) {
    final current = metric['current'];
    final previous = metric['previous'];
    final change = metric['change_percent'];
    final changeValue = change is num ? change.toDouble() : null;
    final isPositive = changeValue != null && changeValue > 0;
    final isNegative = changeValue != null && changeValue < 0;
    final trendColor = isPositive
        ? const Color(0xFF167D54)
        : isNegative
        ? AppColors.danger
        : AppColors.textSecondary;
    final trendBg = isPositive
        ? const Color(0xFFE7F5EE)
        : isNegative
        ? AppColors.dangerSoft
        : AppColors.surfaceMuted;
    final changeLabel = changeValue == null
        ? ((current is num && current > 0) ? 'Nouveau' : 'Stable')
        : '${changeValue > 0 ? '+' : ''}${changeValue.toStringAsFixed(changeValue % 1 == 0 ? 0 : 1)} %';

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 13),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _label(key),
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Actuel ${_formatMetric(current)}  ·  Précédent ${_formatMetric(previous)}',
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: trendBg,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (changeValue != null)
                  Icon(
                    isPositive
                        ? Icons.trending_up_rounded
                        : isNegative
                        ? Icons.trending_down_rounded
                        : Icons.trending_flat_rounded,
                    size: 15,
                    color: trendColor,
                  ),
                if (changeValue != null) const SizedBox(width: 4),
                Text(
                  changeLabel,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: trendColor,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRows(Map<String, dynamic> paginator) {
    final raw = paginator['data'];
    if (raw is! List || raw.isEmpty) {
      return const _EmptyReport(
        message: 'Aucune ligne détaillée pour cette période.',
      );
    }
    final rows = raw
        .whereType<Map>()
        .map((row) => Map<String, dynamic>.from(row))
        .toList();
    final firstItem = _page == 1 ? 1 : ((_page - 1) * 25) + 1;
    final lastItem = firstItem + rows.length - 1;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionHeading(
          'Données détaillées',
          icon: Icons.view_list_rounded,
          subtitle: '$_totalRows enregistrement${_totalRows == 1 ? '' : 's'}',
        ),
        const SizedBox(height: 10),
        for (final row in rows) _reportRowCard(row),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: _surfaceDecoration(),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'Affichage $firstItem–$lastItem sur $_totalRows',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              _pageButton(
                tooltip: 'Page précédente',
                icon: Icons.chevron_left_rounded,
                enabled: _page > 1,
                onPressed: () {
                  setState(() {
                    _page--;
                    _data = null;
                  });
                  _load();
                },
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Text(
                  '$_page / $_lastPage',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              _pageButton(
                tooltip: 'Page suivante',
                icon: Icons.chevron_right_rounded,
                enabled: _page < _lastPage,
                onPressed: () {
                  setState(() {
                    _page++;
                    _data = null;
                  });
                  _load();
                },
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _reportRowCard(Map<String, dynamic> row) {
    final entries = row.entries.where((entry) => entry.value != null).toList();
    const preferredTitleKeys = [
      'name',
      'title',
      'reference',
      'email',
      'subject',
      'id',
    ];
    final titleEntry = entries.cast<MapEntry<String, dynamic>?>().firstWhere(
      (entry) => preferredTitleKeys.contains(entry?.key),
      orElse: () => entries.isEmpty ? null : entries.first,
    );
    final shownFields = entries
        .where((entry) => entry.key != titleEntry?.key && entry.key != 'id')
        .toList();
    final compactFields = shownFields.take(4).toList();
    final additionalFields = shownFields.skip(4).toList();
    final title = titleEntry == null
        ? 'Enregistrement'
        : _formatRecordValue(titleEntry.value, titleEntry.key);
    final icon = switch (_selected) {
      _ReportTab.users => Icons.person_outline_rounded,
      _ReportTab.listings => Icons.apartment_outlined,
      _ReportTab.visits => Icons.event_available_outlined,
      _ReportTab.reviews => Icons.star_outline_rounded,
      _ReportTab.support => Icons.support_agent_outlined,
      _ReportTab.overview => Icons.analytics_outlined,
    };

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: AppColors.surface,
        elevation: 1,
        shadowColor: AppColors.black.withValues(alpha: 0.035),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: AppColors.border.withValues(alpha: 0.8)),
        ),
        clipBehavior: Clip.antiAlias,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: AppColors.accentSoft,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(icon, size: 19, color: AppColors.black),
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        if (titleEntry != null &&
                            titleEntry.key != 'name' &&
                            titleEntry.key != 'title') ...[
                          const SizedBox(height: 3),
                          Text(
                            _label(titleEntry.key),
                            style: const TextStyle(
                              fontSize: 10,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
              if (compactFields.isNotEmpty) ...[
                const SizedBox(height: 14),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final columns = constraints.maxWidth > 500 ? 3 : 2;
                    final width =
                        (constraints.maxWidth - (columns - 1) * 8) / columns;
                    return Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: compactFields
                          .map(
                            (entry) => SizedBox(
                              width: width,
                              child: _recordField(entry.key, entry.value),
                            ),
                          )
                          .toList(),
                    );
                  },
                ),
              ],
              if (additionalFields.isNotEmpty)
                Material(
                  color: Colors.transparent,
                  child: ExpansionTile(
                    tilePadding: EdgeInsets.zero,
                    childrenPadding: const EdgeInsets.only(bottom: 4),
                    title: Text(
                      'Afficher ${additionalFields.length} autre${additionalFields.length == 1 ? '' : 's'} détail${additionalFields.length == 1 ? '' : 's'}',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    children: additionalFields
                        .map((entry) => _recordField(entry.key, entry.value))
                        .toList(),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _recordField(String key, dynamic value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
      decoration: BoxDecoration(
        color: AppColors.surfaceMuted,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _label(key),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 10,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            _formatRecordValue(value, key),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }

  Widget _pageButton({
    required String tooltip,
    required IconData icon,
    required bool enabled,
    required VoidCallback onPressed,
  }) {
    return IconButton(
      tooltip: tooltip,
      visualDensity: VisualDensity.compact,
      onPressed: enabled ? onPressed : null,
      style: IconButton.styleFrom(
        backgroundColor: enabled
            ? AppColors.accentSoft
            : AppColors.surfaceMuted,
        foregroundColor: AppColors.textPrimary,
        disabledForegroundColor: AppColors.textMuted,
      ),
      icon: Icon(icon, size: 20),
    );
  }

  Widget _summaryCards(Map<String, dynamic> summary) {
    if (summary.isEmpty) {
      return const _EmptyReport(message: 'Aucun indicateur disponible.');
    }
    final entries = summary.entries.toList();
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 1000
            ? 4
            : constraints.maxWidth >= 620
            ? 3
            : 2;
        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: entries.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            crossAxisSpacing: 10,
            mainAxisSpacing: 10,
            childAspectRatio: constraints.maxWidth < 360 ? 1.18 : 1.38,
          ),
          itemBuilder: (context, index) {
            final entry = entries[index];
            return Container(
              padding: const EdgeInsets.all(13),
              decoration: _surfaceDecoration(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: AppColors.accentSoft,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(
                          _metricIcon(entry.key),
                          size: 17,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _label(entry.key),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          fontSize: 11,
                          color: AppColors.textSecondary,
                          height: 1.25,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        _formatMetric(entry.value),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 21,
                          height: 1.1,
                          fontWeight: FontWeight.w800,
                          color: AppColors.accentPressed,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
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
    if (points.isEmpty) {
      return const _EmptyReport(message: 'Aucune évolution à afficher.');
    }
    final maxY = points
        .map((e) => e.y)
        .fold<double>(0, (a, b) => a > b ? a : b);
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 16, 16, 10),
      decoration: _surfaceDecoration(),
      child: SizedBox(
        height: 220,
        child: LineChart(
          LineChartData(
            minY: 0,
            maxY: maxY == 0 ? 1 : maxY * 1.2,
            gridData: FlGridData(
              show: true,
              drawVerticalLine: false,
              getDrawingHorizontalLine: (_) => FlLine(
                color: AppColors.border.withValues(alpha: 0.75),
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
                  reservedSize: 32,
                  getTitlesWidget: (value, meta) => Text(
                    _formatMetric(value),
                    style: const TextStyle(
                      fontSize: 9,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              ),
              bottomTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  interval: (rows.length / 4).ceilToDouble().clamp(1, 999),
                  getTitlesWidget: (value, meta) {
                    final index = value.toInt();
                    if (index < 0 || index >= rows.length) {
                      return const SizedBox.shrink();
                    }
                    return Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        _shortPeriodLabel(rows[index]['period']?.toString()),
                        style: const TextStyle(
                          fontSize: 9,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
            lineBarsData: [
              LineChartBarData(
                spots: points,
                isCurved: true,
                curveSmoothness: 0.28,
                color: AppColors.accentPressed,
                barWidth: 3,
                dotData: FlDotData(
                  show: points.length <= 12,
                  getDotPainter: (spot, percent, bar, index) =>
                      FlDotCirclePainter(
                        radius: 3,
                        color: AppColors.accentPressed,
                        strokeWidth: 2,
                        strokeColor: AppColors.white,
                      ),
                ),
                belowBarData: BarAreaData(
                  show: true,
                  color: AppColors.accent.withValues(alpha: 0.12),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _breakdown(dynamic raw) {
    if (raw is! List || raw.isEmpty) {
      return const _EmptyReport(message: 'Aucune répartition disponible.');
    }
    final rows = raw
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
    final total = rows
        .map((e) => (e['value'] as num?)?.toDouble() ?? 0)
        .fold<double>(0, (a, b) => a + b);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: _surfaceDecoration(),
      child: Column(
        children: rows.asMap().entries.map((indexedRow) {
          final index = indexedRow.key;
          final row = indexedRow.value;
          final value = (row['value'] as num?)?.toDouble() ?? 0;
          final share = total <= 0 ? 0.0 : value / total;
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 7,
                      height: 7,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: index.isEven
                            ? AppColors.accentPressed
                            : AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _label(row['label']?.toString() ?? '—'),
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    Text(
                      _formatMetric(value),
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(width: 8),
                    SizedBox(
                      width: 42,
                      child: Text(
                        '${(share * 100).round()}%',
                        textAlign: TextAlign.end,
                        style: const TextStyle(
                          fontSize: 10,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: share.clamp(0, 1),
                    minHeight: 7,
                    backgroundColor: AppColors.surfaceMuted,
                    valueColor: AlwaysStoppedAnimation(
                      index.isEven
                          ? AppColors.accent
                          : AppColors.textSecondary.withValues(alpha: 0.55),
                    ),
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _sectionHeading(
    String title, {
    required IconData icon,
    String? subtitle,
  }) {
    return Row(
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: AppColors.accentSoft,
            borderRadius: BorderRadius.circular(11),
          ),
          child: Icon(icon, size: 18, color: AppColors.textPrimary),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (subtitle != null) ...[
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 10,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildExpandableDetails({
    required String title,
    required IconData icon,
    required Map<String, dynamic> entries,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: AppColors.border.withValues(alpha: 0.8)),
        ),
        clipBehavior: Clip.antiAlias,
        child: ExpansionTile(
          leading: Icon(icon, color: AppColors.textSecondary),
          title: Text(
            title,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
          ),
          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          children: entries.entries
              .map(
                (entry) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        flex: 2,
                        child: Text(
                          _label(entry.key),
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        flex: 3,
                        child: Text(
                          _formatRecordValue(entry.value, entry.key),
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              )
              .toList(),
        ),
      ),
    );
  }

  BoxDecoration _surfaceDecoration() => BoxDecoration(
    color: AppColors.surface,
    borderRadius: BorderRadius.circular(16),
    border: Border.all(color: AppColors.border.withValues(alpha: 0.8)),
    boxShadow: [
      BoxShadow(
        color: AppColors.black.withValues(alpha: 0.035),
        blurRadius: 12,
        offset: const Offset(0, 3),
      ),
    ],
  );

  IconData _reportIcon(String key) => switch (key) {
    'users' => Icons.people_alt_outlined,
    'listings' => Icons.apartment_outlined,
    'visits' => Icons.event_available_outlined,
    'reviews' => Icons.star_outline_rounded,
    'support' => Icons.support_agent_outlined,
    'summary' => Icons.insights_rounded,
    _ => Icons.analytics_outlined,
  };

  IconData _metricIcon(String key) => switch (key) {
    'new_owners' ||
    'owner_registrations' ||
    'total_owners' => Icons.real_estate_agent_outlined,
    'new_tenants' ||
    'tenant_registrations' ||
    'total_tenants' => Icons.person_add_alt_outlined,
    'registrations' ||
    'new_users' ||
    'total_users' => Icons.people_alt_outlined,
    'listings_created' ||
    'total_listings' ||
    'published_listings' ||
    'currently_published' => Icons.apartment_outlined,
    'available_listings' || 'available_now' => Icons.key_outlined,
    'rented_listings' || 'rented_now' => Icons.home_work_outlined,
    'requests_received' ||
    'visits_created' ||
    'visits_requests' => Icons.event_note_outlined,
    'confirmations' || 'visits_confirmed' => Icons.event_available_outlined,
    'reviews_created' ||
    'total_reviews' ||
    'published_reviews' ||
    'average_published_rating' => Icons.star_outline_rounded,
    'tickets_created' ||
    'support_tickets_created' => Icons.support_agent_outlined,
    'open_now' || 'open_tickets' => Icons.mark_email_unread_outlined,
    'average_rating' => Icons.star_rate_rounded,
    'average_first_owner_action_minutes' ||
    'average_owner_response_hours' => Icons.schedule_rounded,
    _ => Icons.query_stats_rounded,
  };

  String _formatMetric(dynamic value) {
    if (value == null) return '—';
    if (value is int) return value.toString();
    if (value is double) {
      if (value.isNaN || value.isInfinite) return '—';
      return value == value.roundToDouble()
          ? value.toInt().toString()
          : value.toStringAsFixed(1);
    }
    if (value is num) return value.toString();
    return value.toString();
  }

  String _formatRecordValue(dynamic value, String key) {
    if (value == null) return '—';
    if (value is bool) return value ? 'Oui' : 'Non';
    if (value is num) return _formatMetric(value);
    if (value is Map) return 'Détails supplémentaires';
    if (value is List) {
      if (value.isEmpty) return 'Aucun';
      if (value.every((item) => item is String || item is num)) {
        return value.map((item) => _label(item.toString())).join(', ');
      }
      return '${value.length} élément${value.length == 1 ? '' : 's'}';
    }
    final text = value.toString();
    final parsedDate = DateTime.tryParse(text);
    if (parsedDate != null && text.contains('T')) {
      return DateFormat('dd/MM/yyyy HH:mm').format(parsedDate.toLocal());
    }
    if (key.contains('status') ||
        key == 'role' ||
        key == 'roles' ||
        key == 'priority' ||
        key == 'category' ||
        key == 'property_type') {
      return _label(text);
    }
    return text;
  }

  String _shortPeriodLabel(String? value) {
    if (value == null || value.isEmpty) return '';
    final date = DateTime.tryParse(value);
    if (date != null) return DateFormat('dd/MM').format(date);
    return value.length > 10 ? value.substring(0, 10) : value;
  }

  Map<String, dynamic> _map(dynamic value) =>
      value is Map ? Map<String, dynamic>.from(value) : <String, dynamic>{};

  List<Map<String, dynamic>> _list(dynamic value) => value is List
      ? value.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList()
      : <Map<String, dynamic>>[];

  String _label(String key) {
    const labels = {
      'overview': 'Vue générale',
      'summary': 'Indicateurs clés',
      'role': 'Rôle',
      'status': 'Statut',
      'property_type': 'Type de logement',
      'publication_status': 'Publication',
      'availability_status': 'Disponibilité',
      'moderation_status': 'Modération',
      'neighborhood': 'Quartier',
      'listing_id': 'ID de l’annonce',
      'rating': 'Note',
      'priority': 'Priorité',
      'category': 'Catégorie',
      'by_status': 'Par statut',
      'by_rating': 'Par note',
      'by_moderation_status': 'Par statut de modération',
      'users': 'Utilisateurs',
      'listings': 'Annonces',
      'visits': 'Visites',
      'reviews': 'Avis',
      'support': 'Assistance',
      'new_owners': 'Nouveaux propriétaires',
      'owner_registrations': 'Inscriptions propriétaires',
      'new_tenants': 'Nouveaux locataires',
      'tenant_registrations': 'Inscriptions locataires',
      'registrations': 'Inscriptions',
      'new_users': 'Nouveaux utilisateurs',
      'total_users': 'Utilisateurs au total',
      'total_owners': 'Propriétaires au total',
      'total_tenants': 'Locataires au total',
      'authorized_accounts': 'Comptes autorisés',
      'active_users': 'Comptes actifs',
      'suspended_users': 'Comptes suspendus',
      'suspension_events': 'Événements de suspension',
      'reactivation_events': 'Réactivations',
      'unique_accounts': 'Comptes uniques',
      'unique_accounts_with_platform_roles': 'Comptes avec un rôle LogeFacile',
      'listings_created': 'Annonces créées',
      'total_listings': 'Annonces au total',
      'created_listings': 'Annonces créées',
      'removed_by_admin_events': 'Retraits par l’administration',
      'currently_published': 'Annonces publiées',
      'published_listings': 'Annonces publiées',
      'available_now': 'Disponibles actuellement',
      'available_listings': 'Annonces disponibles',
      'rented_now': 'Louées actuellement',
      'rented_listings': 'Annonces louées',
      'draft_listings': 'Annonces en brouillon',
      'pending_moderation': 'En attente de modération',
      'requests_received': 'Demandes reçues',
      'visits_created': 'Visites créées',
      'visits_requests': 'Demandes de visite',
      'confirmations': 'Confirmations',
      'visits_confirmed': 'Visites confirmées',
      'completed': 'Visites terminées',
      'completed_events': 'Visites terminées',
      'confirmed_currently': 'Confirmées actuellement',
      'cancellations': 'Annulations',
      'expirations': 'Expirations',
      'rejections': 'Refus',
      'no_show_declared': 'Absences déclarées',
      'open_disputes': 'Contestations ouvertes',
      'no_show_contested': 'Absences contestées',
      'no_show_confirmed': 'Absences confirmées',
      'owner_responses': 'Réponses des propriétaires',
      'average_owner_response_hours': 'Délai moyen de réponse',
      'average_first_owner_action_minutes':
          'Délai moyen de première action (min)',
      'requests_without_owner_action': 'Sans action du propriétaire',
      'reviews_created': 'Avis publiés',
      'published_reviews': 'Avis publiés',
      'total_reviews': 'Avis au total',
      'average_rating': 'Note moyenne',
      'average_published_rating': 'Note moyenne des avis publiés',
      'open_reports': 'Signalements ouverts',
      'hidden_reviews': 'Avis masqués',
      'reported_reviews': 'Avis signalés',
      'tickets_created': 'Tickets créés',
      'support_tickets_created': 'Tickets créés',
      'open_now': 'Ouverts actuellement',
      'open_tickets': 'Tickets ouverts',
      'urgent_open_now': 'Urgents ouverts',
      'resolved_in_period': 'Résolus sur la période',
      'average_first_response_hours': 'Délai moyen de première réponse',
      'average_resolution_hours': 'Délai moyen de résolution',
      'owner': 'Propriétaire',
      'seller': 'Vendeur',
      'tenant': 'Locataire',
      'client': 'Client',
      'active': 'Actif',
      'suspended': 'Suspendu',
      'banned': 'Banni',
      'published': 'Publié',
      'draft': 'Brouillon',
      'normal': 'À modérer',
      'compliant': 'Conforme',
      'available': 'Disponible',
      'rented': 'Loué',
      'unavailable': 'Indisponible',
      'pending': 'En attente',
      'under_review': 'En cours d’examen',
      'awaiting_tenant_confirmation': 'En attente de confirmation du locataire',
      'reschedule_pending': 'Modification en attente',
      'flagged': 'Signalé',
      'removed': 'Retiré',
      'reinstated': 'Rétabli',
      'confirmed': 'Confirmé',
      'rejected': 'Refusé',
      'cancelled': 'Annulé',
      'expired': 'Expiré',
      'no_show': 'Absence déclarée',
      'open': 'Ouvert',
      'resolved': 'Résolu',
      'closed': 'Fermé',
      'reopened': 'Réouvert',
      'completed_status': 'Terminé',
      'urgent': 'Urgente',
      'high': 'Élevée',
      'medium': 'Moyenne',
      'low': 'Faible',
      'house': 'Maison',
      'apartment': 'Appartement',
      'studio': 'Studio',
      'villa': 'Villa',
      'account': 'Compte',
      'technical': 'Technique',
      'other': 'Autre',
      'listing': 'Annonce',
      'visit': 'Visite',
      'review': 'Avis',
    };
    return labels[key] ??
        key
            .replaceAll('_', ' ')
            .replaceFirstMapped(RegExp(r'^[a-z]'), (m) => m[0]!.toUpperCase());
  }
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
