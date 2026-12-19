import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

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
      onNavigate: (route) { if (route.isNotEmpty) Navigator.pushNamed(context, route); },
      child: Consumer<AdminVisitProvider>(
        builder: (context, provider, _) {
          return Column(
            children: [
              _filters(context, provider),
              _summary(provider),
              Expanded(child: _body(context, provider)),
            ],
          );
        },
      ),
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
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Column(
        children: [
          TextField(
            controller: _search,
            textInputAction: TextInputAction.search,
            onSubmitted: (value) {
              if (value.trim().isEmpty) {
                provider.visitFilters.remove('search');
              } else {
                provider.visitFilters['search'] = value.trim();
              }
              provider.loadVisits();
            },
            decoration: InputDecoration(
              hintText: 'Référence, logement, locataire, propriétaire',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: IconButton(
                icon: const Icon(Icons.search),
                onPressed: () {
                  final value = _search.text.trim();
                  if (value.isEmpty) {
                    provider.visitFilters.remove('search');
                  } else {
                    provider.visitFilters['search'] = value;
                  }
                  provider.loadVisits();
                },
              ),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<String>(
                  value: provider.visitFilters['status'] ?? '',
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Statut de la visite',
                    border: OutlineInputBorder(),
                    contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  ),
                  items: statuses.entries.map((e) => DropdownMenuItem(
                    value: e.key, child: Text(e.value, overflow: TextOverflow.ellipsis),
                  )).toList(),
                  onChanged: (value) {
                    if (value == null || value.isEmpty) {
                      provider.visitFilters.remove('status');
                    } else {
                      provider.visitFilters['status'] = value;
                    }
                    provider.loadVisits();
                  },
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filledTonal(
                tooltip: 'Filtrer les visites contestées',
                onPressed: () {
                  final active = provider.visitFilters['has_dispute'] == 'true';
                  if (active) {
                    provider.visitFilters.remove('has_dispute');
                  } else {
                    provider.visitFilters['has_dispute'] = 'true';
                  }
                  provider.loadVisits();
                },
                icon: Icon(
                  Icons.report_problem_outlined,
                  color: provider.visitFilters['has_dispute'] == 'true'
                      ? Theme.of(context).colorScheme.error
                      : null,
                ),
              ),
              IconButton.filledTonal(
                tooltip: 'Filtres avancés',
                onPressed: () => _advancedFilters(context, provider),
                icon: const Icon(Icons.tune),
              ),
              IconButton.filledTonal(
                tooltip: 'Choisir une période',
                onPressed: () async {
                  final range = await showDateRangePicker(
                    context: context,
                    firstDate: DateTime(2020),
                    lastDate: DateTime.now().add(const Duration(days: 365)),
                  );
                  if (range == null) return;
                  provider.visitFilters['date_from'] =
                      '${range.start.year.toString().padLeft(4, '0')}-${range.start.month.toString().padLeft(2, '0')}-${range.start.day.toString().padLeft(2, '0')}';
                  provider.visitFilters['date_to'] =
                      '${range.end.year.toString().padLeft(4, '0')}-${range.end.month.toString().padLeft(2, '0')}-${range.end.day.toString().padLeft(2, '0')}';
                  provider.loadVisits();
                },
                icon: const Icon(Icons.date_range),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _advancedFilters(BuildContext context, AdminVisitProvider provider) async {
    final owner = TextEditingController(text: provider.visitFilters['owner_id'] ?? '');
    final tenant = TextEditingController(text: provider.visitFilters['tenant_id'] ?? '');
    final listing = TextEditingController(text: provider.visitFilters['listing_id'] ?? '');
    final neighborhood = TextEditingController(text: provider.visitFilters['neighborhood'] ?? '');
    final agent = TextEditingController(text: provider.visitFilters['assigned_to'] ?? '');
    final applied = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Filtres avancés'),
        content: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            _filterField(owner, 'Identifiant propriétaire', numeric: true),
            _filterField(tenant, 'Identifiant locataire', numeric: true),
            _filterField(listing, 'Identifiant annonce', numeric: true),
            _filterField(neighborhood, 'Quartier'),
            _filterField(agent, 'Agent affecté (ID)', numeric: true),
          ]),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Annuler')),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Appliquer')),
        ],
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
      await provider.loadVisits();
    }
    owner.dispose(); tenant.dispose(); listing.dispose(); neighborhood.dispose(); agent.dispose();
  }

  Widget _filterField(TextEditingController controller, String label, {bool numeric = false}) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: TextField(
          controller: controller,
          keyboardType: numeric ? TextInputType.number : TextInputType.text,
          decoration: InputDecoration(labelText: label, border: const OutlineInputBorder()),
        ),
      );

  Widget _summary(AdminVisitProvider provider) {
    final items = <(String, String, IconData)>[
      ('Total', 'total', Icons.calendar_month_outlined),
      ('En attente', 'pending', Icons.hourglass_empty),
      ('Confirmées', 'confirmed', Icons.event_available_outlined),
      ('Terminées', 'completed', Icons.task_alt_outlined),
      ('Annulées', 'cancelled', Icons.event_busy_outlined),
      ('Contestations', 'open_disputes', Icons.report_problem_outlined),
      ('Réponse attendue', 'awaiting_response', Icons.mark_email_unread_outlined),
    ];
    return SizedBox(
      height: 92,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        scrollDirection: Axis.horizontal,
        itemCount: items.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final item = items[index];
          return Container(
            width: 118,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Icon(item.$3, size: 18, color: Theme.of(context).colorScheme.primary),
                Text(
                  '${provider.summary[item.$2] ?? 0}',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                ),
                Text(item.$1, maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.labelSmall),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _body(BuildContext context, AdminVisitProvider provider) {
    if (provider.isLoading && provider.visits.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (provider.errorMessage != null && provider.visits.isEmpty) {
      return _message(provider.errorMessage!, onRetry: provider.loadVisits);
    }
    if (provider.visits.isEmpty) {
      return const Center(child: Text('Aucune visite ne correspond aux filtres.'));
    }
    return RefreshIndicator(
      onRefresh: provider.loadVisits,
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        itemCount: provider.visits.length + (provider.hasMoreVisits ? 1 : 0),
        itemBuilder: (context, index) {
          if (index == provider.visits.length) {
            return Padding(
              padding: const EdgeInsets.all(12),
              child: OutlinedButton(
                onPressed: provider.isLoadingMore ? null : provider.loadMoreVisits,
                child: provider.isLoadingMore
                    ? const CircularProgressIndicator()
                    : const Text('Charger plus'),
              ),
            );
          }
          final visit = provider.visits[index];
          return _visitCard(context, visit);
        },
      ),
    );
  }

  Widget _visitCard(BuildContext context, AdminVisitModel visit) {
    final theme = Theme.of(context);
    final disputed = visit.disputes.any((d) =>
        !['resolved', 'dismissed'].contains(d['status']?.toString()));
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => Navigator.pushNamed(
          context, AppRoutes.adminVisitDetail,
          arguments: {'visit_id': visit.id},
        ),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(child: Text(visit.reference,
                      style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold))),
                  _statusChip(context, visit.status),
                ],
              ),
              const SizedBox(height: 8),
              Text(visit.listingTitle, style: theme.textTheme.titleMedium),
              const SizedBox(height: 4),
              Text(visit.neighborhood, style: theme.textTheme.bodySmall),
              const Divider(height: 20),
              Row(children: [
                const Icon(Icons.person_outline, size: 16),
                const SizedBox(width: 6),
                Expanded(child: Text(visit.tenantName, maxLines: 1, overflow: TextOverflow.ellipsis)),
              ]),
              const SizedBox(height: 4),
              Row(children: [
                const Icon(Icons.home_work_outlined, size: 16),
                const SizedBox(width: 6),
                Expanded(child: Text(visit.ownerName, maxLines: 1, overflow: TextOverflow.ellipsis)),
              ]),
              const SizedBox(height: 8),
              Row(children: [
                const Icon(Icons.schedule, size: 16),
                const SizedBox(width: 6),
                Expanded(child: Text(_date(visit.scheduledAt ?? visit.proposedFor ?? visit.requestedFor))),
                if (disputed) const Chip(
                  visualDensity: VisualDensity.compact,
                  avatar: Icon(Icons.report_problem_outlined, size: 15),
                  label: Text('Contestée'),
                ),
              ]),
            ],
          ),
        ),
      ),
    );
  }

  Widget _statusChip(BuildContext context, String status) {
    const labels = {
      'pending': 'En attente',
      'awaiting_tenant_confirmation': 'Confirmation attendue',
      'reschedule_pending': 'Changement en attente',
      'confirmed': 'Confirmée', 'rejected': 'Refusée',
      'cancelled': 'Annulée', 'completed': 'Terminée',
      'no_show': 'Absence', 'expired': 'Expirée',
    };
    return Chip(
      visualDensity: VisualDensity.compact,
      label: Text(labels[status] ?? status, style: const TextStyle(fontSize: 10)),
    );
  }

  Widget _message(String message, {required VoidCallback onRetry}) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Text(message, textAlign: TextAlign.center),
        const SizedBox(height: 12),
        OutlinedButton(onPressed: onRetry, child: const Text('Réessayer')),
      ]),
    ),
  );

  String _date(DateTime? value) {
    if (value == null) return 'Créneau non confirmé';
    final d = value.toLocal();
    return '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year} à ${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
  }
}
