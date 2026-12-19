import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/models/visit_dispute_model.dart';
import '../providers/admin_visit_provider.dart';
import '../../../../../routes/app_routes.dart';
import '../../../presentation/widgets/admin_scaffold.dart';

class AdminVisitDisputesScreen extends StatefulWidget {
  final int? visitId;
  const AdminVisitDisputesScreen({super.key, this.visitId});

  @override
  State<AdminVisitDisputesScreen> createState() => _AdminVisitDisputesScreenState();
}

class _AdminVisitDisputesScreenState extends State<AdminVisitDisputesScreen> {
  final _search = TextEditingController();
  final _agent = TextEditingController();
  DateTime? _dateFrom;
  DateTime? _dateTo;

  @override
  void dispose() {
    _search.dispose();
    _agent.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final provider = context.read<AdminVisitProvider>();
      if (widget.visitId != null) provider.disputeFilters['visit_id'] = '${widget.visitId}';
      provider.loadDisputes();
    });
  }

  @override
  Widget build(BuildContext context) {
    return AdminScaffold(
      title: 'Contestations de visites',
      subtitle: 'Investigation et résolution des incidents',
      currentRoute: AppRoutes.adminVisitDisputes,
      onNavigate: (route) { if (route.isNotEmpty) Navigator.pushNamed(context, route); },
      child: Column(
        children: [
          _filters(context),
          Expanded(
            child: Consumer<AdminVisitProvider>(
              builder: (context, provider, _) {
                if (provider.isLoading && provider.disputes.isEmpty) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (provider.errorMessage != null && provider.disputes.isEmpty) {
                  return Center(child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      Text(provider.errorMessage!, textAlign: TextAlign.center),
                      const SizedBox(height: 12),
                      OutlinedButton(onPressed: provider.loadDisputes, child: const Text('Réessayer')),
                    ]),
                  ));
                }
                if (provider.disputes.isEmpty) return const Center(child: Text('Aucune contestation trouvée.'));
                return RefreshIndicator(
                  onRefresh: provider.loadDisputes,
                  child: ListView.builder(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(16),
                    itemCount: provider.disputes.length + (provider.hasMoreDisputes ? 1 : 0),
                    itemBuilder: (context, index) {
                      if (index == provider.disputes.length) {
                        return Padding(
                          padding: const EdgeInsets.all(12),
                          child: OutlinedButton(
                            onPressed: provider.isLoadingMore ? null : provider.loadMoreDisputes,
                            child: provider.isLoadingMore ? const CircularProgressIndicator() : const Text('Charger plus'),
                          ),
                        );
                      }
                      return _card(context, provider.disputes[index]);
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _filters(BuildContext context) {
    final provider = context.read<AdminVisitProvider>();
    const statuses = ['', 'open', 'under_review', 'awaiting_response', 'awaiting_evidence', 'escalated', 'resolved', 'dismissed'];
    const categories = ['', 'completion_contested', 'no_show_contested', 'cancellation_contested', 'reschedule_contested', 'abusive_behavior', 'other'];
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Column(children: [
        TextField(
          controller: _search,
          textInputAction: TextInputAction.search,
          decoration: const InputDecoration(
            hintText: 'Rechercher référence ou description',
            prefixIcon: Icon(Icons.search),
            border: OutlineInputBorder(),
          ),
          onSubmitted: (value) => _apply(provider, 'search', value),
        ),
        const SizedBox(height: 8),
        Row(children: [
          Expanded(child: DropdownButtonFormField<String>(
            value: provider.disputeFilters['status'] ?? '',
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Statut', border: OutlineInputBorder(), contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8)),
            items: statuses.map((s) => DropdownMenuItem(value: s, child: Text(s.isEmpty ? 'Tous les statuts' : _statusLabel(s), overflow: TextOverflow.ellipsis))).toList(),
            onChanged: (value) => _apply(provider, 'status', value ?? ''),
          )),
          const SizedBox(width: 8),
          Expanded(child: DropdownButtonFormField<String>(
            value: provider.disputeFilters['category'] ?? '',
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Catégorie', border: OutlineInputBorder(), contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8)),
            items: categories.map((s) => DropdownMenuItem(value: s, child: Text(s.isEmpty ? 'Toutes' : _categoryLabel(s), overflow: TextOverflow.ellipsis))).toList(),
            onChanged: (value) => _apply(provider, 'category', value ?? ''),
          )),
        ]),
        const SizedBox(height: 8),
        Row(children: [
          Expanded(child: TextField(
            controller: _agent,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'Agent affecté (ID)', border: OutlineInputBorder(), contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 12)),
            onSubmitted: (value) => _apply(provider, 'assigned_to', value),
          )),
          IconButton(
            tooltip: 'Appliquer les filtres',
            onPressed: () {
              _setFilter(provider, 'search', _search.text);
              _setFilter(provider, 'assigned_to', _agent.text);
              provider.loadDisputes();
            },
            icon: const Icon(Icons.filter_alt),
          ),
          IconButton(
            tooltip: 'Effacer les filtres',
            onPressed: () {
              provider.disputeFilters.removeWhere((key, value) => key != 'per_page' && key != 'visit_id');
              _search.clear();
              _agent.clear();
              setState(() { _dateFrom = null; _dateTo = null; });
              provider.loadDisputes();
            },
            icon: const Icon(Icons.filter_alt_off),
          ),
        ]),
        const SizedBox(height: 8),
        Row(children: [
          Expanded(
            child: OutlinedButton.icon(
              onPressed: () => _pickDate(provider, from: true),
              icon: const Icon(Icons.calendar_today),
              label: Text(_dateFrom == null ? 'Date de début' : 'Depuis ${_shortDate(_dateFrom!)}'),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: OutlinedButton.icon(
              onPressed: () => _pickDate(provider, from: false),
              icon: const Icon(Icons.event),
              label: Text(_dateTo == null ? 'Date de fin' : 'Jusqu’au ${_shortDate(_dateTo!)}'),
            ),
          ),
        ]),
      ]),
    );
  }

  void _setFilter(AdminVisitProvider provider, String key, String value) {
    if (value.trim().isEmpty) {
      provider.disputeFilters.remove(key);
    } else {
      provider.disputeFilters[key] = value.trim();
    }
  }

  void _apply(AdminVisitProvider provider, String key, String value) {
    _setFilter(provider, key, value);
    provider.loadDisputes();
  }

  Widget _card(BuildContext context, VisitDisputeModel dispute) => Card(
    margin: const EdgeInsets.only(bottom: 10),
    child: ListTile(
      contentPadding: const EdgeInsets.all(14),
      leading: CircleAvatar(
        backgroundColor: dispute.isOverdue ? Theme.of(context).colorScheme.errorContainer : null,
        child: Icon(dispute.isOverdue ? Icons.priority_high : Icons.report_problem_outlined),
      ),
      title: Text('Dossier #${dispute.id} · ${_categoryLabel(dispute.category)}'),
      subtitle: Padding(
        padding: const EdgeInsets.only(top: 6),
        child: Text([
          dispute.listingTitle ?? 'Logement non précisé',
          dispute.visitReference ?? 'Visite #${dispute.visitId}',
          if (dispute.tenantName != null) 'Locataire : ${dispute.tenantName}',
          if (dispute.ownerName != null) 'Propriétaire : ${dispute.ownerName}',
          'Statut : ${_statusLabel(dispute.status)}',
      if (dispute.createdAt != null) 'Créé le : ${_date(dispute.createdAt)}',
          if (dispute.assigneeName != null) 'Agent : ${dispute.assigneeName}',
          if (dispute.responseDueAt != null) 'Réponse attendue : ${_date(dispute.responseDueAt)}',
          if (dispute.isOverdue) 'Échéance dépassée',
        ].join('\n')),
      ),
      isThreeLine: true,
      trailing: const Icon(Icons.chevron_right),
      onTap: () => Navigator.pushNamed(context, AppRoutes.adminVisitDisputeDetail,
          arguments: {'dispute_id': dispute.id}),
    ),
  );

  Future<void> _pickDate(AdminVisitProvider provider, {required bool from}) async {
    final today = DateTime.now();
    final initial = from ? (_dateFrom ?? _dateTo ?? today) : (_dateTo ?? _dateFrom ?? today);
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2020),
      lastDate: DateTime(today.year + 5),
    );
    if (!mounted || picked == null) return;

    setState(() {
      if (from) {
        _dateFrom = picked;
        if (_dateTo != null && _dateTo!.isBefore(picked)) _dateTo = null;
      } else {
        _dateTo = picked;
        if (_dateFrom != null && picked.isBefore(_dateFrom!)) _dateFrom = null;
      }
    });
    _setFilter(provider, 'date_from', _dateFrom == null ? '' : _dateKey(_dateFrom!));
    _setFilter(provider, 'date_to', _dateTo == null ? '' : _dateKey(_dateTo!));
    provider.loadDisputes();
  }

  String _dateKey(DateTime value) =>
      '${value.year.toString().padLeft(4, '0')}-${value.month.toString().padLeft(2, '0')}-${value.day.toString().padLeft(2, '0')}';

  String _shortDate(DateTime value) =>
      '${value.day.toString().padLeft(2, '0')}/${value.month.toString().padLeft(2, '0')}/${value.year}';

  String _statusLabel(String value) => const {
    'open': 'Ouverte',
    'under_review': 'En cours d’examen',
    'awaiting_response': 'En attente de réponse',
    'awaiting_evidence': 'En attente de preuve',
    'resolved': 'Résolue',
    'dismissed': 'Clôturée sans suite',
    'escalated': 'Escaladée',
  }[value] ?? value;

  String _categoryLabel(String value) => const {
    'completion_contested': 'Fin de visite contestée',
    'no_show_contested': 'Absence contestée',
    'cancellation_contested': 'Annulation contestée',
    'reschedule_contested': 'Changement de créneau contesté',
    'abusive_behavior': 'Comportement abusif',
    'other': 'Autre incident',
  }[value] ?? value;

  String _date(DateTime? value) {
    if (value == null) return '—';
    final d = value.toLocal();
    return '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year} ${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
  }
}
