import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/services/file_download_service.dart';
import '../../../../routes/app_routes.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../data/sources/admin_governance_api.dart';
import '../widgets/admin_scaffold.dart';

class AdminAuditScreen extends StatefulWidget {
  const AdminAuditScreen({super.key, this.api});

  final AdminGovernanceApi? api;

  @override
  State<AdminAuditScreen> createState() => _AdminAuditScreenState();
}

class _AdminAuditScreenState extends State<AdminAuditScreen> {
  late final _api = widget.api ?? AdminGovernanceApi();
  var _section = 'logs';
  var _loading = true;
  var _exporting = false;
  String? _error;
  List<Map<String, dynamic>> _items = [];
  final _searchController = TextEditingController();
  DateTimeRange? _dateRange;
  String? _module;
  String? _severity;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final items = await _api.getAuditLogs(
        _section,
        filters: {
          if (_section == 'logs' && _module != null) 'module': _module,
          if (_section == 'logs' && _searchController.text.trim().isNotEmpty)
            'search': _searchController.text.trim(),
          if (_section == 'security' &&
              _searchController.text.trim().isNotEmpty)
            'event_type': _searchController.text.trim(),
          if (_section == 'security' && _severity != null)
            'severity': _severity,
          if (_section != 'technical' && _dateRange != null) ...{
            'from': _formatDate(_dateRange!.start),
            'to': _formatDate(_dateRange!.end),
          },
        },
      );
      if (!mounted) return;
      setState(() {
        _items = items;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString();
        _loading = false;
      });
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    final canExport =
        user?.isAdmin == true ||
        user?.permissions.contains('admin.audit.export') == true;
    return AdminScaffold(
      title: 'Centre d’audit',
      subtitle: 'Journaux en lecture seule',
      currentRoute: AppRoutes.adminAudit,
      onNavigate: (route) {
        if (route.isNotEmpty) Navigator.of(context).pushNamed(route);
      },
      onNotificationsTap: () {
        Navigator.of(context).pushNamed(AppRoutes.adminNotifications);
      },
      onLogout: () {},
      child: _content(canExport),
    );
  }

  Widget _buildFilters() {
    final isSecurity = _section == 'security';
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
            'Affiner les résultats',
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _searchController,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: isSecurity
                  ? 'Type d’événement exact'
                  : 'Description ou cible',
              prefixIcon: const Icon(Icons.search_rounded, size: 20),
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
                borderSide: const BorderSide(color: AppColors.borderColor),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(13),
                borderSide: const BorderSide(
                  color: AppColors.primary,
                  width: 1.4,
                ),
              ),
            ),
            onSubmitted: (_) => _load(),
          ),
          const SizedBox(height: 9),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _chooseDateRange,
                  icon: const Icon(Icons.calendar_month_outlined, size: 17),
                  label: Text(
                    _dateRange == null
                        ? 'Période'
                        : '${_formatDate(_dateRange!.start)} – ${_formatDate(_dateRange!.end)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  style: OutlinedButton.styleFrom(
                    alignment: Alignment.centerLeft,
                    foregroundColor: AppColors.textSecondary,
                    side: const BorderSide(color: AppColors.borderColor),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 13,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(13),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              FilledButton.icon(
                onPressed: _loading ? null : _load,
                icon: const Icon(Icons.tune_rounded, size: 17),
                label: const Text('Filtrer'),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 13,
                    vertical: 13,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(13),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 9),
          if (_section == 'logs')
            DropdownButtonFormField<String?>(
              isExpanded: true,
              initialValue: _module,
              decoration: _dropdownDecoration('Module'),
              items: const [
                DropdownMenuItem(value: null, child: Text('Tous les modules')),
                DropdownMenuItem(value: 'users', child: Text('Utilisateurs')),
                DropdownMenuItem(value: 'sellers', child: Text('Vendeurs')),
                DropdownMenuItem(value: 'orders', child: Text('Commandes')),
                DropdownMenuItem(value: 'products', child: Text('Produits')),
                DropdownMenuItem(value: 'settings', child: Text('Paramètres')),
                DropdownMenuItem(value: 'faq', child: Text('FAQ')),
                DropdownMenuItem(value: 'legal', child: Text('Légal')),
              ],
              onChanged: (value) => setState(() => _module = value),
            )
          else
            DropdownButtonFormField<String?>(
              isExpanded: true,
              initialValue: _severity,
              decoration: _dropdownDecoration('Niveau de gravité'),
              items: const [
                DropdownMenuItem(value: null, child: Text('Tous les niveaux')),
                DropdownMenuItem(value: 'info', child: Text('Information')),
                DropdownMenuItem(value: 'warning', child: Text('Alerte')),
                DropdownMenuItem(value: 'critical', child: Text('Critique')),
              ],
              onChanged: (value) => setState(() => _severity = value),
            ),
        ],
      ),
    );
  }

  InputDecoration _dropdownDecoration(String label) => InputDecoration(
    labelText: label,
    isDense: true,
    filled: true,
    fillColor: AppColors.surfaceAlt,
    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(13),
      borderSide: BorderSide.none,
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(13),
      borderSide: const BorderSide(color: AppColors.borderColor),
    ),
  );

  Future<void> _chooseDateRange() async {
    final now = DateTime.now();
    final selected = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2018),
      lastDate: now,
      initialDateRange: _dateRange,
    );
    if (selected == null || !mounted) return;
    setState(() => _dateRange = selected);
    _load();
  }

  Widget _content(bool canExport) => RefreshIndicator(
    onRefresh: _load,
    color: AppColors.primary,
    child: CustomScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
          sliver: SliverList(
            delegate: SliverChildListDelegate([
              _buildIntro(),
              const SizedBox(height: 14),
              _buildSectionSelector(),
              if (_section != 'technical') ...[
                const SizedBox(height: 12),
                _buildFilters(),
              ],
              if (_section == 'logs' && canExport) ...[
                const SizedBox(height: 10),
                _buildExportButton(),
              ],
              if (!_loading && _error == null && _items.isNotEmpty) ...[
                const SizedBox(height: 12),
                _buildResultsSummary(),
              ],
            ]),
          ),
        ),
        if (_loading)
          const SliverFillRemaining(
            hasScrollBody: false,
            child: Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            ),
          )
        else if (_error != null)
          SliverFillRemaining(
            hasScrollBody: false,
            child: _buildErrorState(),
          )
        else if (_items.isEmpty)
          const SliverFillRemaining(
            hasScrollBody: false,
            child: _AuditEmptyState(),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            sliver: SliverList(
              delegate: SliverChildBuilderDelegate(
                (context, index) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _buildEventCard(_items[index], index),
                ),
                childCount: _items.length,
              ),
            ),
          ),
      ],
    ),
  );

  Widget _buildIntro() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.borderColor),
        boxShadow: AppColors.cardShadow,
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              gradient: AppColors.primaryGradient,
              borderRadius: BorderRadius.circular(15),
            ),
            child: const Icon(
              Icons.fact_check_outlined,
              color: Colors.white,
              size: 24,
            ),
          ),
          const SizedBox(width: 13),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Traçabilité des opérations',
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                SizedBox(height: 3),
                Text(
                  'Consultez les événements enregistrés',
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 10,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            decoration: BoxDecoration(
              color: AppColors.primarySoft,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              '${_items.length}',
              style: const TextStyle(
                fontFamily: 'Poppins',
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppColors.primary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionSelector() => Container(
    padding: const EdgeInsets.all(4),
    decoration: BoxDecoration(
      color: AppColors.card,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: AppColors.borderColor),
    ),
    child: SegmentedButton<String>(
      showSelectedIcon: false,
      segments: const [
        ButtonSegment(
          value: 'logs',
          icon: Icon(Icons.history_rounded, size: 16),
          label: Text('Activité'),
        ),
        ButtonSegment(
          value: 'security',
          icon: Icon(Icons.shield_outlined, size: 16),
          label: Text('Sécurité'),
        ),
        ButtonSegment(
          value: 'technical',
          icon: Icon(Icons.build_outlined, size: 16),
          label: Text('Technique'),
        ),
      ],
      selected: {_section},
      onSelectionChanged: (value) {
        setState(() {
          _section = value.first;
          _items = [];
        });
        _load();
      },
      style: ButtonStyle(
        visualDensity: VisualDensity.compact,
        textStyle: const WidgetStatePropertyAll(
          TextStyle(fontFamily: 'Poppins', fontSize: 10),
        ),
        foregroundColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? Colors.white
              : AppColors.textSecondary,
        ),
        backgroundColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? AppColors.primary
              : Colors.transparent,
        ),
        side: const WidgetStatePropertyAll(BorderSide.none),
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
    ),
  );

  Widget _buildExportButton() => OutlinedButton.icon(
    onPressed: _exporting ? null : _export,
    icon: _exporting
        ? const SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(strokeWidth: 2),
          )
        : const Icon(Icons.file_download_outlined, size: 18),
    label: const Text('Exporter le journal en CSV'),
    style: OutlinedButton.styleFrom(
      foregroundColor: AppColors.primary,
      backgroundColor: AppColors.card,
      side: const BorderSide(color: AppColors.borderColor),
      padding: const EdgeInsets.symmetric(vertical: 13),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      textStyle: const TextStyle(
        fontFamily: 'Poppins',
        fontSize: 11,
        fontWeight: FontWeight.w600,
      ),
    ),
  );

  Widget _buildResultsSummary() {
    final counts = {
      'Info': _countSeverity('info'),
      'Alertes': _countSeverity('warning'),
      'Critiques': _countSeverity('critical'),
    };
    final hasSeverity = counts.values.any((count) => count > 0);
    final summaryColor = _section == 'security'
        ? AppColors.error
        : AppColors.primary;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.borderColor),
        boxShadow: AppColors.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.insights_outlined, size: 18, color: summaryColor),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Dans cette vue',
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              Text(
                '${_items.length} événements',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: summaryColor,
                ),
              ),
            ],
          ),
          if (_section == 'security' && hasSeverity) ...[
            const SizedBox(height: 13),
            ClipRRect(
              borderRadius: BorderRadius.circular(99),
              child: SizedBox(
                height: 7,
                child: Row(
                  children: [
                    for (final entry in counts.entries)
                      if (entry.value > 0)
                        Expanded(
                          flex: entry.value,
                          child: ColoredBox(
                            color: _severityColor(entry.key.toLowerCase()),
                          ),
                        ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 12,
              runSpacing: 6,
              children: counts.entries
                  .where((entry) => entry.value > 0)
                  .map(
                    (entry) => _summaryLegend(
                      entry.key,
                      entry.value,
                      _severityColor(entry.key.toLowerCase()),
                    ),
                  )
                  .toList(),
            ),
          ] else ...[
            const SizedBox(height: 5),
            Text(
              _section == 'technical'
                  ? 'Événements techniques et traitements signalés'
                  : 'Journal des opérations administratives',
              style: const TextStyle(
                fontFamily: 'Poppins',
                fontSize: 10,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ],
      ),
    );
  }

  int _countSeverity(String severity) => _items.where((item) {
    final value = '${item['severity'] ?? item['level'] ?? ''}'.toLowerCase();
    return value == severity;
  }).length;

  Color _severityColor(String severity) => switch (severity) {
    'critical' || 'critique' || 'critiques' => AppColors.error,
    'warning' || 'alerte' || 'alertes' => AppColors.warning,
    _ => AppColors.info,
  };

  Widget _summaryLegend(String label, int value, Color color) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 7,
        height: 7,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      ),
      const SizedBox(width: 5),
      Text(
        '$label $value',
        style: const TextStyle(
          fontFamily: 'Poppins',
          fontSize: 9,
          color: AppColors.textSecondary,
        ),
      ),
    ],
  );

  Widget _buildEventCard(Map<String, dynamic> item, int index) {
    final severity = '${item['severity'] ?? item['level'] ?? ''}'.toLowerCase();
    final accent = severity.isEmpty
        ? AppColors.primary
        : _severityColor(severity);
    final icon = switch (_section) {
      'security' => Icons.shield_outlined,
      'technical' => Icons.settings_suggest_outlined,
      _ => Icons.history_rounded,
    };
    final title =
        item['description'] ??
        item['event_type'] ??
        item['action'] ??
        'Événement enregistré';
    final date = _formatEventDate(
      item['created_at'] ??
          item['failed_at'] ??
          item['timestamp'] ??
          item['event_time'],
    );
    final actor = item['actor']?.toString();
    final module = item['module']?.toString();

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(
        milliseconds: 220 + (index.clamp(0, 5) * 35).toInt(),
      ),
      curve: Curves.easeOutCubic,
      builder: (context, progress, child) => Opacity(
        opacity: progress,
        child: Transform.translate(
          offset: Offset(0, 8 * (1 - progress)),
          child: child,
        ),
      ),
      child: Material(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          onTap: () => _showEventDetails(item),
          borderRadius: BorderRadius.circular(18),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.borderColor),
              boxShadow: AppColors.cardShadow,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Icon(icon, size: 20, color: accent),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Text(
                              '$title',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontFamily: 'Poppins',
                                fontSize: 12,
                                height: 1.35,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ),
                          if (severity.isNotEmpty) ...[
                            const SizedBox(width: 6),
                            _severityBadge(severity),
                          ],
                        ],
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 10,
                        runSpacing: 5,
                        children: [
                          if (actor != null && actor.isNotEmpty)
                            _eventMetadata(Icons.person_outline, actor),
                          if (module != null && module.isNotEmpty)
                            _eventMetadata(
                              Icons.folder_open_outlined,
                              _moduleLabel(module),
                            ),
                        ],
                      ),
                      if (date.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        _eventMetadata(Icons.schedule_outlined, date),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 3),
                const Icon(
                  Icons.chevron_right_rounded,
                  size: 20,
                  color: AppColors.textTertiary,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _severityBadge(String severity) {
    final label = switch (severity) {
      'critical' || 'critique' => 'Critique',
      'warning' || 'alerte' => 'Alerte',
      _ => 'Info',
    };
    final color = _severityColor(severity);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontFamily: 'Poppins',
          fontSize: 8,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }

  Widget _eventMetadata(IconData icon, String label) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, size: 12, color: AppColors.textTertiary),
      const SizedBox(width: 4),
      ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 190),
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontFamily: 'Poppins',
            fontSize: 9,
            color: AppColors.textSecondary,
          ),
        ),
      ),
    ],
  );

  String _moduleLabel(String module) => switch (module.toLowerCase()) {
    'users' => 'Utilisateurs',
    'sellers' => 'Vendeurs',
    'orders' => 'Commandes',
    'products' => 'Produits',
    'settings' => 'Paramètres',
    'faq' => 'FAQ',
    'legal' => 'Légal',
    _ => module,
  };

  String _formatEventDate(dynamic value) {
    if (value == null || value.toString().isEmpty) return '';
    final date = value is DateTime ? value : DateTime.tryParse('$value');
    if (date == null) return '$value';
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    final hour = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');
    return '$day/$month/${date.year} · $hour:$minute';
  }

  Widget _buildErrorState() => Padding(
    padding: const EdgeInsets.all(24),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          width: 56,
          height: 56,
          decoration: const BoxDecoration(
            color: AppColors.errorLight,
            shape: BoxShape.circle,
          ),
          child: const Icon(Icons.cloud_off_outlined, color: AppColors.error),
        ),
        const SizedBox(height: 12),
        const Text(
          'Impossible de charger le journal',
          style: TextStyle(
            fontFamily: 'Poppins',
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          _error ?? '',
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontFamily: 'Poppins',
            fontSize: 10,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: _load,
          icon: const Icon(Icons.refresh_rounded, size: 17),
          label: const Text('Réessayer'),
        ),
      ],
    ),
  );

  Future<void> _showEventDetails(Map<String, dynamic> item) async {
    final oldData = item['old_data'];
    final newData = item['new_data'];
    final metadata = item['metadata'];
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          '${item['description'] ?? item['event_type'] ?? item['action'] ?? 'Événement'}',
        ),
        content: SizedBox(
          width: 520,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _detail('Acteur', item['actor']),
                _detail('Action', item['action'] ?? item['event_type']),
                _detail('Module', item['module']),
                _detail('Cible', item['target_type']),
                _detail('Identifiant cible', item['target_id']),
                _detail('IP', item['ip_address']),
                _detail('Date', item['created_at'] ?? item['failed_at']),
                if (oldData is Map) _detail('Avant', jsonEncode(oldData)),
                if (newData is Map) _detail('Après', jsonEncode(newData)),
                if (metadata is Map) _detail('Détails', jsonEncode(metadata)),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Fermer'),
          ),
        ],
      ),
    );
  }

  Widget _detail(String label, Object? value) {
    if (value == null || value.toString().isEmpty) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: SelectableText('$label : $value'),
    );
  }

  String _formatDate(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';

  Future<void> _export() async {
    setState(() => _exporting = true);
    try {
      final bytes = await _api.exportAuditLogs();
      final directory = await getTemporaryDirectory();
      final file = File(
        '${directory.path}${Platform.pathSeparator}audit-shoppro-${DateTime.now().millisecondsSinceEpoch}.csv',
      );
      await file.writeAsBytes(bytes, flush: true);
      final shared = await FileDownloadService().shareFile(
        file: file,
        subject: 'Export du journal d’audit ShopPro',
      );
      if (!shared) _message('Le partage du fichier a été annulé.');
    } catch (error) {
      _message(error.toString());
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  void _message(String value) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(value)));
  }
}

class _AuditEmptyState extends StatelessWidget {
  const _AuditEmptyState();

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 68,
            height: 68,
            decoration: BoxDecoration(
              color: AppColors.primarySoft.withValues(alpha: 0.7),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.inbox_outlined,
              size: 31,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 14),
          const Text(
            'Aucun événement à afficher',
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 5),
          const Text(
            'Essayez une autre période ou modifiez vos filtres.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 10,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    ),
  );
}
