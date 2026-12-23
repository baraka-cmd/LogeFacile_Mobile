import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../../core/constants/app_colors.dart';
import '../../../../../core/services/api_media_url_resolver.dart';
import '../../data/models/admin_visit_model.dart';
import '../providers/admin_visit_provider.dart';
import '../../../../../routes/app_routes.dart';
import '../../../presentation/widgets/admin_scaffold.dart';

class AdminVisitsScreen extends StatefulWidget {
  const AdminVisitsScreen({super.key});

  @override
  State<AdminVisitsScreen> createState() => _AdminVisitsScreenState();
}

class _AdminVisitsScreenState extends State<AdminVisitsScreen> {
  final _search = TextEditingController();
  DateTime? _dateFrom;
  DateTime? _dateTo;

  @override
  void initState() {
    super.initState();
    final provider = context.read<AdminVisitProvider>();
    _search.text = provider.visitFilters['search'] ?? '';
    _dateFrom = DateTime.tryParse(provider.visitFilters['date_from'] ?? '');
    _dateTo = DateTime.tryParse(provider.visitFilters['date_to'] ?? '');
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) provider.loadVisits();
    });
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AdminScaffold(
      title: 'Visites immobilières',
      subtitle: 'Supervision du processus de visite',
      currentRoute: AppRoutes.adminVisits,
      onNavigate: (route) {
        if (route.isNotEmpty) Navigator.pushNamed(context, route);
      },
      child: Consumer<AdminVisitProvider>(
        builder: (context, provider, _) {
          return RefreshIndicator(
            onRefresh: provider.loadVisits,
            child: ListView(
              key: const ValueKey('admin-visits-scroll'),
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.only(bottom: 24),
              children: [
                _filters(context, provider),
                const SizedBox(height: 12),
                _summary(provider),
                if (provider.ownerGroups.isNotEmpty &&
                    provider.visitFilters['owner_id'] == null) ...[
                  const SizedBox(height: 16),
                  _ownerGroups(context, provider),
                ],
                if (provider.visitFilters['owner_id'] != null)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: ActionChip(
                        avatar: const Icon(Icons.arrow_back, size: 17),
                        label: const Text('Tous les propriétaires'),
                        onPressed: () => _applyFilter(provider, 'owner_id', ''),
                      ),
                    ),
                  ),
                const SizedBox(height: 18),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Résultats',
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                      ),
                      if (provider.total > 0)
                        Text(
                          '${provider.total} visite${provider.total == 1 ? '' : 's'}',
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: AppColors.textSecondary),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                if (provider.isLoading && provider.visits.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(36),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (provider.errorMessage != null &&
                    provider.visits.isEmpty)
                  _message(provider.errorMessage!, onRetry: provider.loadVisits)
                else if (provider.visits.isEmpty)
                  _emptyState()
                else ...[
                  if (provider.errorMessage != null)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                      child: _errorBanner(provider.errorMessage!),
                    ),
                  for (final visit in provider.visits)
                    _visitCard(context, visit),
                  _pagination(provider),
                ],
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _ownerGroups(BuildContext context, AdminVisitProvider provider) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Text(
            'Visites par propriétaire',
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
        ),
        const SizedBox(height: 8),
        for (final group in provider.ownerGroups) ...[
          Builder(
            builder: (context) {
              final owner = group['owner'] is Map
                  ? Map<String, dynamic>.from(group['owner'] as Map)
                  : <String, dynamic>{};
              final counts = group['visits'] is Map
                  ? Map<String, dynamic>.from(group['visits'] as Map)
                  : <String, dynamic>{};
              final ownerId = (owner['id'] as num?)?.toInt();
              final ownerAvatar = ApiMediaUrlResolver.resolve(
                owner['avatar']?.toString(),
              );
              final disputeSummary = counts.containsKey('open_disputes')
                  ? ' · ${counts['open_disputes']} contestation(s) ouverte(s)'
                  : '';
              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundImage: ownerAvatar == null || ownerAvatar.isEmpty
                        ? null
                        : NetworkImage(ownerAvatar),
                    child: ownerAvatar == null || ownerAvatar.isEmpty
                        ? const Icon(Icons.person_outline)
                        : null,
                  ),
                  title: Text(owner['name']?.toString() ?? 'Propriétaire'),
                  subtitle: Text(
                    '${counts['total'] ?? 0} visite(s) · ${counts['pending'] ?? 0} en attente · ${counts['confirmed'] ?? 0} confirmée(s)$disputeSummary',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: ownerId == null
                      ? null
                      : () => _applyFilter(provider, 'owner_id', '$ownerId'),
                ),
              );
            },
          ),
        ],
        if (provider.hasMoreOwners)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: OutlinedButton(
              onPressed: provider.isLoadingMoreOwners
                  ? null
                  : provider.loadMoreOwnerGroups,
              child: provider.isLoadingMoreOwners
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Afficher plus de propriétaires'),
            ),
          ),
      ],
    );
  }

  Widget _filters(BuildContext context, AdminVisitProvider provider) {
    const statuses = <String, String>{
      '': 'Toutes les visites',
      'pending': 'En attente',
      'awaiting_tenant_confirmation': 'Confirmation attendue',
      'reschedule_pending': 'Changement en attente',
      'confirmed': 'Confirmées',
      'rejected': 'Refusées',
      'cancelled': 'Annulées',
      'completed': 'Terminées',
      'no_show': 'Absence déclarée',
      'expired': 'Expirées',
    };
    final disputeStatuses = <String, String>{
      '': 'Tous les états',
      'open': 'Ouverte',
      'under_review': 'En cours d’examen',
      'awaiting_response': 'Réponse attendue',
      'awaiting_evidence': 'Preuve attendue',
      'escalated': 'Escaladée',
      'resolved': 'Résolue',
      'dismissed': 'Clôturée sans suite',
    };
    final hasActiveFilters = provider.visitFilters.entries.any(
      (entry) => entry.key != 'per_page' && entry.value.isNotEmpty,
    );
    final selectedStatus = provider.visitFilters['status'] ?? '';
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      padding: const EdgeInsets.all(14),
      decoration: _surfaceDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: AppColors.accentSoft,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: const Icon(
                  Icons.filter_alt_outlined,
                  size: 19,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Rechercher et filtrer',
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      'Affinez la supervision des visites',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              if (hasActiveFilters)
                TextButton(
                  onPressed: () => _clearFilters(provider),
                  child: const Text('Effacer'),
                ),
            ],
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _search,
            textInputAction: TextInputAction.search,
            onSubmitted: (value) => _applyFilter(provider, 'search', value),
            decoration: InputDecoration(
              hintText: 'Référence, logement ou participant',
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon: IconButton(
                tooltip: 'Rechercher',
                onPressed: () => _applyFilter(provider, 'search', _search.text),
                icon: const Icon(Icons.arrow_forward_rounded),
              ),
              filled: true,
              fillColor: AppColors.surfaceMuted,
              isDense: true,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(13),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          const SizedBox(height: 10),
          DropdownButtonFormField<String>(
            key: ValueKey('visit-status-$selectedStatus'),
            initialValue: selectedStatus,
            isExpanded: true,
            decoration: _filterDecoration('Statut de la visite'),
            items: statuses.entries
                .map(
                  (entry) => DropdownMenuItem(
                    value: entry.key,
                    child: Text(entry.value, overflow: TextOverflow.ellipsis),
                  ),
                )
                .toList(),
            onChanged: (value) => _applyFilter(provider, 'status', value ?? ''),
          ),
          const SizedBox(height: 8),
          LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth;
              return Wrap(
                spacing: 6,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  FilterChip(
                    avatar: const Icon(Icons.report_problem_outlined, size: 17),
                    label: const Text('Contestées'),
                    selected: provider.visitFilters['has_dispute'] == 'true',
                    onSelected: (selected) => _applyFilter(
                      provider,
                      'has_dispute',
                      selected ? 'true' : '',
                    ),
                  ),
                  FilterChip(
                    avatar: const Icon(Icons.person_off_outlined, size: 17),
                    label: const Text('Absence signalée'),
                    selected:
                        provider.visitFilters['absence_reported'] == 'true',
                    onSelected: (selected) => _applyFilter(
                      provider,
                      'absence_reported',
                      selected ? 'true' : '',
                    ),
                  ),
                  SizedBox(
                    width: width >= 420 ? 190 : width,
                    child: OutlinedButton.icon(
                      onPressed: () => _choosePeriod(provider),
                      icon: const Icon(Icons.date_range_outlined, size: 18),
                      label: Text(
                        _periodLabel(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                  SizedBox(
                    width: width >= 420 ? 160 : width,
                    child: OutlinedButton.icon(
                      onPressed: () => _advancedFilters(context, provider),
                      icon: const Icon(Icons.tune_rounded, size: 18),
                      label: const Text('Filtres avancés'),
                    ),
                  ),
                  if (provider.visitFilters['dispute_status'] != null)
                    SizedBox(
                      width: width,
                      child: DropdownButtonFormField<String>(
                        key: ValueKey(
                          'visit-dispute-status-${provider.visitFilters['dispute_status']}',
                        ),
                        initialValue:
                            provider.visitFilters['dispute_status'] ?? '',
                        isExpanded: true,
                        decoration: _filterDecoration('État de contestation'),
                        items: disputeStatuses.entries
                            .map(
                              (entry) => DropdownMenuItem(
                                value: entry.key,
                                child: Text(
                                  entry.value,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: (value) => _applyFilter(
                          provider,
                          'dispute_status',
                          value ?? '',
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  InputDecoration _filterDecoration(String label) => InputDecoration(
    labelText: label,
    filled: true,
    fillColor: AppColors.surfaceMuted,
    isDense: true,
    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide.none,
    ),
  );

  void _applyFilter(AdminVisitProvider provider, String key, String value) {
    if (value.trim().isEmpty) {
      provider.visitFilters.remove(key);
    } else {
      provider.visitFilters[key] = value.trim();
    }
    provider.loadVisits();
  }

  void _clearFilters(AdminVisitProvider provider) {
    provider.visitFilters.removeWhere((key, _) => key != 'per_page');
    _search.clear();
    setState(() {
      _dateFrom = null;
      _dateTo = null;
    });
    provider.loadVisits();
  }

  Future<void> _choosePeriod(AdminVisitProvider provider) async {
    final now = DateTime.now();
    final range = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime(now.year + 5),
      initialDateRange: _dateFrom != null && _dateTo != null
          ? DateTimeRange(start: _dateFrom!, end: _dateTo!)
          : null,
    );
    if (range == null || !mounted) return;
    setState(() {
      _dateFrom = range.start;
      _dateTo = range.end;
    });
    provider.visitFilters['date_from'] = _dateKey(range.start);
    provider.visitFilters['date_to'] = _dateKey(range.end);
    provider.loadVisits();
  }

  String _periodLabel() {
    if (_dateFrom == null || _dateTo == null) return 'Période';
    return '${_shortDate(_dateFrom!)} – ${_shortDate(_dateTo!)}';
  }

  String _dateKey(DateTime value) =>
      '${value.year.toString().padLeft(4, '0')}-${value.month.toString().padLeft(2, '0')}-${value.day.toString().padLeft(2, '0')}';

  String _shortDate(DateTime value) =>
      '${value.day.toString().padLeft(2, '0')}/${value.month.toString().padLeft(2, '0')}/${value.year}';

  Future<void> _advancedFilters(
    BuildContext context,
    AdminVisitProvider provider,
  ) async {
    final owner = TextEditingController(
      text: provider.visitFilters['owner_id'] ?? '',
    );
    final tenant = TextEditingController(
      text: provider.visitFilters['tenant_id'] ?? '',
    );
    final listing = TextEditingController(
      text: provider.visitFilters['listing_id'] ?? '',
    );
    final neighborhood = TextEditingController(
      text: provider.visitFilters['neighborhood'] ?? '',
    );
    final agent = TextEditingController(
      text: provider.visitFilters['assigned_to'] ?? '',
    );
    var disputeStatus = provider.visitFilters['dispute_status'] ?? '';
    final applied = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: const Text('Filtres avancés'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _filterField(owner, 'Identifiant propriétaire', numeric: true),
                _filterField(tenant, 'Identifiant locataire', numeric: true),
                _filterField(listing, 'Identifiant annonce', numeric: true),
                _filterField(neighborhood, 'Quartier'),
                _filterField(agent, 'Agent affecté (ID)', numeric: true),
                DropdownButtonFormField<String>(
                  initialValue: disputeStatus,
                  isExpanded: true,
                  decoration: _filterDecoration('État de contestation'),
                  items: const [
                    DropdownMenuItem(value: '', child: Text('Tous les états')),
                    DropdownMenuItem(value: 'open', child: Text('Ouverte')),
                    DropdownMenuItem(
                      value: 'under_review',
                      child: Text('En cours d’examen'),
                    ),
                    DropdownMenuItem(
                      value: 'awaiting_response',
                      child: Text('Réponse attendue'),
                    ),
                    DropdownMenuItem(
                      value: 'awaiting_evidence',
                      child: Text('Preuve attendue'),
                    ),
                    DropdownMenuItem(
                      value: 'escalated',
                      child: Text('Escaladée'),
                    ),
                    DropdownMenuItem(value: 'resolved', child: Text('Résolue')),
                    DropdownMenuItem(
                      value: 'dismissed',
                      child: Text('Clôturée sans suite'),
                    ),
                  ],
                  onChanged: (value) =>
                      setDialogState(() => disputeStatus = value ?? ''),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Annuler'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Appliquer'),
            ),
          ],
        ),
      ),
    );
    if (applied == true) {
      void set(String key, String value) {
        if (value.trim().isEmpty) {
          provider.visitFilters.remove(key);
        } else {
          provider.visitFilters[key] = value.trim();
        }
      }

      set('owner_id', owner.text);
      set('tenant_id', tenant.text);
      set('listing_id', listing.text);
      set('neighborhood', neighborhood.text);
      set('assigned_to', agent.text);
      set('dispute_status', disputeStatus);
      await provider.loadVisits();
    }
    owner.dispose();
    tenant.dispose();
    listing.dispose();
    neighborhood.dispose();
    agent.dispose();
  }

  Widget _filterField(
    TextEditingController controller,
    String label, {
    bool numeric = false,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: TextField(
      controller: controller,
      keyboardType: numeric ? TextInputType.number : TextInputType.text,
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
      ),
    ),
  );

  Widget _summary(AdminVisitProvider provider) {
    final items = <(String, String, IconData, Color)>[
      ('Toutes', 'total', Icons.calendar_month_outlined, AppColors.accent),
      ('En attente', 'pending', Icons.hourglass_empty, AppColors.accent),
      (
        'Confirmation attendue',
        'awaiting_tenant_confirmation',
        Icons.mark_email_unread_outlined,
        AppColors.textSecondary,
      ),
      (
        'Changement demandé',
        'reschedule_pending',
        Icons.edit_calendar_outlined,
        AppColors.textSecondary,
      ),
      (
        'Confirmées',
        'confirmed',
        Icons.event_available_outlined,
        AppColors.textSecondary,
      ),
      (
        'Terminées',
        'completed',
        Icons.task_alt_outlined,
        AppColors.textSecondary,
      ),
      ('Annulées', 'cancelled', Icons.event_busy_outlined, AppColors.textMuted),
      ('Refusées', 'rejected', Icons.event_busy_outlined, AppColors.danger),
      (
        'Absence déclarée',
        'no_show',
        Icons.person_off_outlined,
        AppColors.danger,
      ),
      ('Expirées', 'expired', Icons.timer_off_outlined, AppColors.textMuted),
      (
        'Contestations ouvertes',
        'open_disputes',
        Icons.report_problem_outlined,
        AppColors.danger,
      ),
      (
        'Réponse attendue',
        'awaiting_response',
        Icons.mark_email_unread_outlined,
        AppColors.accentPressed,
      ),
    ];
    final visibleItems = items
        .where((item) => provider.summary.containsKey(item.$2))
        .toList();
    if (visibleItems.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final columns = constraints.maxWidth >= 900
              ? 4
              : constraints.maxWidth >= 580
              ? 3
              : 2;
          final width = (constraints.maxWidth - (columns - 1) * 10) / columns;
          return Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final item in visibleItems)
                SizedBox(
                  width: width,
                  child: Container(
                    height: 96,
                    padding: const EdgeInsets.all(12),
                    decoration: _surfaceDecoration(),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 30,
                              height: 30,
                              decoration: BoxDecoration(
                                color: item.$4.withValues(alpha: 0.13),
                                borderRadius: BorderRadius.circular(9),
                              ),
                              child: Icon(item.$3, size: 17, color: item.$4),
                            ),
                            const Spacer(),
                            Text(
                              '${provider.summary[item.$2]}',
                              style: Theme.of(context).textTheme.titleLarge
                                  ?.copyWith(
                                    fontWeight: FontWeight.w800,
                                    height: 1,
                                  ),
                            ),
                          ],
                        ),
                        Text(
                          item.$1,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(
                                color: AppColors.textSecondary,
                                fontWeight: FontWeight.w600,
                              ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _pagination(AdminVisitProvider provider) {
    final perPage = int.tryParse(provider.visitFilters['per_page'] ?? '') ?? 25;
    final first = ((provider.currentPage - 1) * perPage) + 1;
    final last = (first + provider.visits.length - 1).clamp(0, provider.total);
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 2, 16, 4),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: _surfaceDecoration(),
      child: Row(
        children: [
          Expanded(
            child: Text(
              'Affichage $first–$last sur ${provider.total}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          IconButton(
            tooltip: 'Page précédente',
            visualDensity: VisualDensity.compact,
            onPressed: provider.currentPage > 1 && !provider.isLoading
                ? () => provider.loadVisits(page: provider.currentPage - 1)
                : null,
            icon: const Icon(Icons.chevron_left_rounded),
          ),
          Text(
            '${provider.currentPage} / ${provider.lastPage}',
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
          ),
          IconButton(
            tooltip: 'Page suivante',
            visualDensity: VisualDensity.compact,
            onPressed: provider.hasMoreVisits && !provider.isLoading
                ? () => provider.loadVisits(page: provider.currentPage + 1)
                : null,
            icon: const Icon(Icons.chevron_right_rounded),
          ),
        ],
      ),
    );
  }

  Widget _emptyState() => Padding(
    padding: const EdgeInsets.fromLTRB(24, 42, 24, 48),
    child: Column(
      children: [
        Container(
          width: 62,
          height: 62,
          decoration: BoxDecoration(
            color: AppColors.surfaceMuted,
            borderRadius: BorderRadius.circular(20),
          ),
          child: const Icon(
            Icons.event_busy_outlined,
            size: 30,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 14),
        const Text(
          'Aucune visite trouvée',
          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
        ),
        const SizedBox(height: 5),
        const Text(
          'Aucune visite ne correspond aux filtres sélectionnés.',
          textAlign: TextAlign.center,
          style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
        ),
      ],
    ),
  );

  Widget _errorBanner(String message) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: AppColors.dangerSoft,
      borderRadius: BorderRadius.circular(12),
    ),
    child: Row(
      children: [
        const Icon(Icons.error_outline_rounded, color: AppColors.danger),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            message,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 12),
          ),
        ),
      ],
    ),
  );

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

  Widget _visitCard(BuildContext context, AdminVisitModel visit) {
    final disputed = visit.disputes.any(
      (d) => !['resolved', 'dismissed'].contains(d['status']?.toString()),
    );
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 10),
      decoration: _surfaceDecoration(),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => Navigator.pushNamed(
            context,
            AppRoutes.adminVisitDetail,
            arguments: {'visit_id': visit.id},
          ),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(11),
                      child: SizedBox(
                        width: 58,
                        height: 58,
                        child: visit.listingPhotoUrl == null
                            ? Container(
                                color: AppColors.accentSoft,
                                child: const Icon(Icons.home_work_outlined),
                              )
                            : Image.network(
                                visit.listingPhotoUrl!,
                                fit: BoxFit.cover,
                                errorBuilder: (_, _, _) => Container(
                                  color: AppColors.accentSoft,
                                  child: const Icon(Icons.home_work_outlined),
                                ),
                              ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            visit.reference,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.textSecondary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            visit.listingTitle,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 14,
                              height: 1.2,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 6),
                    _statusChip(context, visit.status),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Icon(
                      Icons.location_on_outlined,
                      size: 15,
                      color: AppColors.textSecondary,
                    ),
                    const SizedBox(width: 5),
                    Expanded(
                      child: Text(
                        visit.neighborhood,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 11),
                  child: Divider(height: 1),
                ),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final columns = constraints.maxWidth >= 440 ? 2 : 1;
                    final width =
                        (constraints.maxWidth - (columns - 1) * 12) / columns;
                    return Wrap(
                      spacing: 12,
                      runSpacing: 10,
                      children: [
                        SizedBox(
                          width: width,
                          child: _participant(
                            Icons.person_outline_rounded,
                            'Locataire',
                            visit.tenantName,
                          ),
                        ),
                        SizedBox(
                          width: width,
                          child: _participant(
                            Icons.home_work_outlined,
                            'Propriétaire',
                            visit.ownerName,
                          ),
                        ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 9,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceMuted,
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.schedule_rounded,
                        size: 17,
                        color: AppColors.textSecondary,
                      ),
                      const SizedBox(width: 7),
                      Expanded(
                        child: Text(
                          _date(
                            visit.scheduledAt ??
                                visit.proposedFor ??
                                visit.requestedFor,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      if (disputed) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.dangerSoft,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: const Text(
                            'Contestée',
                            style: TextStyle(
                              color: AppColors.danger,
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(width: 3),
                      const Icon(
                        Icons.chevron_right_rounded,
                        size: 18,
                        color: AppColors.textMuted,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _participant(IconData icon, String label, String name) => Row(
    children: [
      Icon(icon, size: 17, color: AppColors.textSecondary),
      const SizedBox(width: 7),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: const TextStyle(
                fontSize: 10,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    ],
  );

  Widget _statusChip(BuildContext context, String status) {
    const labels = {
      'pending': 'En attente',
      'awaiting_tenant_confirmation': 'Confirmation attendue',
      'reschedule_pending': 'Changement demandé',
      'confirmed': 'Confirmée',
      'rejected': 'Refusée',
      'cancelled': 'Annulée',
      'completed': 'Terminée',
      'no_show': 'Absence déclarée',
      'expired': 'Expirée',
    };
    final isAlert = status == 'no_show' || status == 'rejected';
    final isPending =
        status == 'pending' ||
        status == 'awaiting_tenant_confirmation' ||
        status == 'reschedule_pending';
    final color = isAlert
        ? AppColors.danger
        : isPending
        ? AppColors.accentPressed
        : AppColors.textSecondary;
    return Container(
      constraints: const BoxConstraints(maxWidth: 132),
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        labels[status] ?? status,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }

  Widget _message(String message, {required VoidCallback onRetry}) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(message, textAlign: TextAlign.center),
          const SizedBox(height: 12),
          OutlinedButton(onPressed: onRetry, child: const Text('Réessayer')),
        ],
      ),
    ),
  );

  String _date(DateTime? value) {
    if (value == null) return 'Créneau non confirmé';
    final d = value.toLocal();
    return '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year} à ${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
  }
}
