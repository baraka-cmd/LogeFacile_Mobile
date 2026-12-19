import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/models/admin_visit_model.dart';
import '../providers/admin_visit_provider.dart';
import '../../../../../routes/app_routes.dart';
import '../../../../auth/presentation/providers/auth_provider.dart';
import '../../../presentation/widgets/admin_scaffold.dart';

class AdminVisitDetailScreen extends StatefulWidget {
  final int visitId;
  const AdminVisitDetailScreen({super.key, required this.visitId});

  @override
  State<AdminVisitDetailScreen> createState() => _AdminVisitDetailScreenState();
}

class _AdminVisitDetailScreenState extends State<AdminVisitDetailScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AdminVisitProvider>().loadVisit(widget.visitId);
    });
  }

  @override
  Widget build(BuildContext context) {
    return AdminScaffold(
      title: 'Détail de la visite',
      currentRoute: AppRoutes.adminVisitDetail,
      onNavigate: (route) { if (route.isNotEmpty) Navigator.pushNamed(context, route); },
      child: Consumer<AdminVisitProvider>(
        builder: (context, provider, _) {
          if (provider.isLoading) return const Center(child: CircularProgressIndicator());
          if (provider.errorMessage != null) {
            return Center(child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Text(provider.errorMessage!, textAlign: TextAlign.center),
                const SizedBox(height: 12),
                OutlinedButton(onPressed: () => provider.loadVisit(widget.visitId), child: const Text('Réessayer')),
              ]),
            ));
          }
          final visit = provider.selectedVisit;
          if (visit == null) return const Center(child: Text('Visite introuvable.'));
          return _content(context, visit);
        },
      ),
    );
  }

  Widget _content(BuildContext context, AdminVisitModel visit) {
    final listing = visit.listing ?? {};
    final auth = context.watch<AuthProvider>();
    final canOpenDispute = auth.isAdmin ||
        auth.user?.permissions.contains('admin.visit_disputes.open') == true;
    final verification = visit.owner?['verification'] is Map
        ? Map<String, dynamic>.from(visit.owner!['verification'] as Map)
        : null;
    return RefreshIndicator(
      onRefresh: () => context.read<AdminVisitProvider>().loadVisit(widget.visitId),
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _section(context, 'Référence et état', [
            _line('Référence', visit.reference),
            _line('Statut métier', _status(visit.status)),
            _line('Créée le', _date(visit.createdAt)),
            _line('Demandée pour', _date(visit.requestedFor)),
            _line('Proposition', _date(visit.proposedFor)),
            _line('Créneau confirmé', _date(visit.scheduledAt)),
            _line('Confirmation enregistrée', _date(visit.confirmedAt)),
            _line('Fin déclarée', _date(visit.completedAt)),
            _line('Annulation enregistrée', _date(visit.cancelledAt)),
            if (visit.rejectionReason != null) _line('Motif de refus', visit.rejectionReason!),
            if (visit.cancellationReason != null) _line('Motif d’annulation', visit.cancellationReason!),
            if (visit.noShowReason != null) _line('Motif d’absence', visit.noShowReason!),
          ]),
          _section(context, 'Logement', [
            _line('Annonce', listing['title']?.toString() ?? 'Non disponible'),
            _line('Type', listing['property_type']?.toString() ?? '—'),
            _line('Quartier', listing['neighborhood']?.toString() ?? '—'),
            _line('Loyer', listing['monthly_rent'] == null ? '—' : '${listing['monthly_rent']} ${listing['currency'] ?? ''}'),
            _line('Chambres', listing['bedrooms']?.toString() ?? '—'),
            _line('Localité', [listing['commune'], listing['territory'], listing['city'], listing['province']].where((v) => v != null && v.toString().isNotEmpty).join(', ')),
            _line('Disponibilité', listing['availability_status']?.toString() ?? '—'),
            _line('Publication', listing['publication_status']?.toString() ?? '—'),
            _line('Modération', listing['moderation_status']?.toString() ?? '—'),
            if (listing['id'] != null)
              OutlinedButton.icon(
                onPressed: () => Navigator.pushNamed(context, AppRoutes.adminListingDetail,
                    arguments: {'listing_id': (listing['id'] as num).toInt()}),
                icon: const Icon(Icons.open_in_new),
                label: const Text('Consulter la fiche administrative du logement'),
              ),
          ]),
          _section(context, 'Locataire', [
            _line('Nom', visit.tenant?['name']?.toString() ?? '—'),
            _line('Identifiant', visit.tenant?['id']?.toString() ?? '—'),
            _line('Téléphone autorisé', visit.tenant?['phone']?.toString() ?? 'Non accessible avec vos permissions'),
            _line('Compte', visit.tenant?['account_status']?.toString() ?? '—'),
          ]),
          _section(context, 'Propriétaire', [
            _line('Nom', visit.owner?['name']?.toString() ?? '—'),
            _line('Identifiant', visit.owner?['id']?.toString() ?? '—'),
            _line('Téléphone autorisé', visit.owner?['phone']?.toString() ?? 'Non accessible avec vos permissions'),
            _line('Compte', visit.owner?['account_status']?.toString() ?? '—'),
            _line(
              'Vérification du propriétaire',
              visit.owner?['verification_access'] != true
                  ? 'Accès non autorisé avec vos permissions'
                  : verification == null
                      ? 'Données de vérification indisponibles dans cette intégration'
                      : _verificationStatus(verification['status']?.toString()),
            ),
            if (verification != null && visit.owner?['verification_access'] == true) ...[
              _line('Identité', _verificationStatus(verification['identity_status']?.toString())),
              _line('Droit de publier', _verificationStatus(verification['authority_status']?.toString())),
            ],
          ]),
          if ((visit.message ?? '').isNotEmpty)
            _section(context, 'Message initial', [Text(visit.message!)]),
          _section(context, 'Chronologie métier', [
            if (!visit.historyAvailable)
              const Text('Votre rôle ne dispose pas de la permission de consulter l’historique.')
            else if (visit.history.isEmpty)
              const Text('Aucun événement historique enregistré.')
            else ...visit.history.map((event) => _historyTile(context, event)),
          ]),
          _section(context, 'Contestations associées', [
            if (!visit.disputesAvailable)
              const Text('Votre rôle ne dispose pas de la permission de consulter les contestations.')
            else if (visit.disputes.isEmpty)
              const Text('Aucune contestation enregistrée.')
            else ...visit.disputes.map((d) => ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.report_problem_outlined),
              title: Text('Dossier #${d['id']} · ${d['category'] ?? 'Incident'}'),
              subtitle: Text('État : ${d['status'] ?? '—'}'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.pushNamed(context, AppRoutes.adminVisitDisputeDetail,
                  arguments: {'dispute_id': (d['id'] as num).toInt()}),
            )),
            if (visit.disputesAvailable)
              OutlinedButton.icon(
                onPressed: () => Navigator.pushNamed(context, AppRoutes.adminVisitDisputes,
                    arguments: {'visit_id': visit.id}),
                icon: const Icon(Icons.folder_open),
                label: const Text('Ouvrir le centre des contestations'),
              ),
            if (canOpenDispute)
              OutlinedButton.icon(
                onPressed: context.watch<AdminVisitProvider>().isActionRunning
                    ? null
                    : () => _openDispute(context, visit),
                icon: const Icon(Icons.add_alert_outlined),
                label: const Text('Ouvrir une contestation administrative'),
              ),
          ]),
        ],
      ),
    );
  }

  Future<void> _openDispute(BuildContext context, AdminVisitModel visit) async {
    final description = TextEditingController();
    const categories = <String, String>{
      'completion_contested': 'Fin de visite contestée',
      'no_show_contested': 'Absence contestée',
      'cancellation_contested': 'Annulation contestée',
      'reschedule_contested': 'Changement de créneau contesté',
      'abusive_behavior': 'Comportement abusif',
      'other': 'Autre incident',
    };
    var category = 'other';
    String? validationError;

    final payload = await showDialog<Map<String, String>>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: const Text('Ouvrir une contestation'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  value: category,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Catégorie'),
                  items: categories.entries
                      .map((entry) => DropdownMenuItem(
                            value: entry.key,
                            child: Text(entry.value),
                          ))
                      .toList(),
                  onChanged: (value) {
                    if (value != null) {
                      setDialogState(() => category = value);
                    }
                  },
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: description,
                  minLines: 3,
                  maxLines: 6,
                  maxLength: 3000,
                  decoration: InputDecoration(
                    labelText: 'Description des faits',
                    hintText: 'Décrivez les faits observés et leur contexte.',
                    border: const OutlineInputBorder(),
                    errorText: validationError,
                  ),
                ),
                const Align(
                  alignment: Alignment.centerLeft,
                  child: Text('La description doit contenir au moins 20 caractères.'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Annuler'),
            ),
            FilledButton(
              onPressed: () {
                final value = description.text.trim();
                if (value.length < 20) {
                  setDialogState(() => validationError = 'Veuillez fournir au moins 20 caractères.');
                  return;
                }
                Navigator.pop(dialogContext, {
                  'category': category,
                  'description': value,
                });
              },
              child: const Text('Créer le dossier'),
            ),
          ],
        ),
      ),
    );

    if (payload == null) {
      description.dispose();
      return;
    }

    try {
      await context.read<AdminVisitProvider>().openDispute(
            visit.id,
            payload['category']!,
            payload['description']!,
          );
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('La contestation a été enregistrée.')),
        );
      }
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(error.toString())),
        );
      }
    } finally {
      description.dispose();
    }
  }

  Widget _historyTile(BuildContext context, Map<String, dynamic> event) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: const Icon(Icons.history),
      title: Text(event['action']?.toString() ?? 'Événement'),
      subtitle: Text([
        'Acteur : ${event['actor_name'] ?? event['source'] ?? 'Système'}',
        if (event['old_status'] != null || event['new_status'] != null)
          '${event['old_status'] ?? '—'} → ${event['new_status'] ?? '—'}',
        if (event['reason'] != null) event['reason'].toString(),
        _date(DateTime.tryParse(event['created_at']?.toString() ?? '')),
      ].join('\n')),
      isThreeLine: true,
    );
  }

  Widget _section(BuildContext context, String title, List<Widget> children) =>
      Card(
        margin: const EdgeInsets.only(bottom: 12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),
            ...children,
          ]),
        ),
      );

  Widget _line(String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      SizedBox(width: 132, child: Text(label, style: const TextStyle(fontWeight: FontWeight.w600))),
      Expanded(child: Text(value)),
    ]),
  );

  String _status(String value) => const {
    'pending': 'En attente', 'awaiting_tenant_confirmation': 'Confirmation du locataire attendue',
    'reschedule_pending': 'Changement de créneau en attente', 'confirmed': 'Confirmée',
    'rejected': 'Refusée', 'cancelled': 'Annulée', 'completed': 'Terminée',
    'no_show': 'Absence déclarée', 'expired': 'Expirée',
  }[value] ?? value;

  String _verificationStatus(String? value) => const {
    'not_submitted': 'Aucun dossier soumis',
    'draft': 'Brouillon',
    'submitted': 'Soumis',
    'under_review': 'En cours d’examen',
    'correction_required': 'Correction demandée',
    'resubmitted': 'Renvoyé après correction',
    'approved': 'Approuvé',
    'rejected': 'Rejeté',
    'withdrawn': 'Retiré',
    'pending': 'En attente',
  }[value] ?? value ?? '—';

  String _date(DateTime? value) {
    if (value == null) return '—';
    final d = value.toLocal();
    return '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year} ${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
  }
}
