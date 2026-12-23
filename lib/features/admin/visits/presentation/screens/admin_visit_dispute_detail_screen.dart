import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../shared/auth/presentation/providers/auth_provider.dart';

import '../providers/admin_visit_provider.dart';
import '../../../../../routes/app_routes.dart';
import '../../../presentation/widgets/admin_scaffold.dart';

class AdminVisitDisputeDetailScreen extends StatefulWidget {
  final int disputeId;
  const AdminVisitDisputeDetailScreen({super.key, required this.disputeId});

  @override
  State<AdminVisitDisputeDetailScreen> createState() => _AdminVisitDisputeDetailScreenState();
}

class _AdminVisitDisputeDetailScreenState extends State<AdminVisitDisputeDetailScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) =>
        context.read<AdminVisitProvider>().loadDispute(widget.disputeId));
  }

  @override
  Widget build(BuildContext context) {
    return AdminScaffold(
      title: 'Dossier de contestation',
      currentRoute: AppRoutes.adminVisitDisputeDetail,
      onNavigate: (route) { if (route.isNotEmpty) Navigator.pushNamed(context, route); },
      child: Consumer<AdminVisitProvider>(
        builder: (context, provider, _) {
          if (provider.isLoading) return const Center(child: CircularProgressIndicator());
          final dispute = provider.selectedDispute;
          if (provider.errorMessage != null && dispute == null) {
            return Center(child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Text(provider.errorMessage!, textAlign: TextAlign.center),
                const SizedBox(height: 12),
                OutlinedButton(onPressed: () => provider.loadDispute(widget.disputeId), child: const Text('Réessayer')),
              ]),
            ));
          }
          if (dispute == null) return const Center(child: Text('Dossier introuvable.'));
          final visitData = dispute.visit ?? <String, dynamic>{};
          final visitHistory = visitData['history'] is List
              ? (visitData['history'] as List).whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList()
              : <Map<String, dynamic>>[];
          return RefreshIndicator(
            onRefresh: () => provider.loadDispute(widget.disputeId),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _panel(context, 'Résumé', [
                  _line('Dossier', '#${dispute.id}'),
                  _line('Statut du dossier', _statusLabel(dispute.status)),
                  _line('Statut de la visite', _visitStatusLabel(visitData['status']?.toString() ?? 'unknown')),
                  _line('Catégorie', _categoryLabel(dispute.category)),
                  _line('Visite', dispute.visitReference ?? '#${dispute.visitId}'),
                  _line('Logement', dispute.listingTitle ?? '—'),
                  _line('Locataire', dispute.tenantName ?? '—'),
                  _line('Propriétaire', dispute.ownerName ?? '—'),
                  _line('Agent affecté', dispute.assigneeName ?? 'Aucun'),
                  if (dispute.escalatedToName != null)
                    _line('Transmis à', dispute.escalatedToName!),
                  _line('Créneau demandé', _date(DateTime.tryParse(visitData['requested_for']?.toString() ?? ''))),
                  _line('Créneau proposé', _date(DateTime.tryParse(visitData['proposed_for']?.toString() ?? ''))),
                  _line('Créneau confirmé', _date(DateTime.tryParse(visitData['confirmed_at']?.toString() ?? visitData['scheduled_at']?.toString() ?? ''))),
                  if (dispute.contestedEventIds.isNotEmpty)
                    _line('Événements contestés', dispute.contestedEventIds.join(', ')),
                  _line('Ouvert le', _date(dispute.createdAt)),
                  Text(dispute.description),
                  if (dispute.resolutionType != null) ...[
                    const Divider(),
                    _line('Conclusion', _resolutionLabel(dispute.resolutionType!)),
                    _line('Décidé le', _date(dispute.resolvedAt)),
                    Text(dispute.resolutionReason ?? ''),
                  ],
                ]),
                _panel(context, 'Historique métier de la visite', [
                  if (visitData['history_available'] != true)
                    const Text('La permission de consulter l’historique métier est nécessaire.')
                  else if (visitHistory.isEmpty)
                    const Text('Aucun événement métier enregistré pour cette visite.')
                  else ...visitHistory.map((event) {
                    final eventId = (event['id'] as num?)?.toInt();
                    final contested = eventId != null && dispute.contestedEventIds.contains(eventId);
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(contested ? Icons.flag_outlined : Icons.history,
                          color: contested ? Theme.of(context).colorScheme.error : null),
                      title: Text(
                        '${event['action'] ?? 'Événement'}${contested ? ' · Contesté' : ''}',
                      ),
                      subtitle: Text(
                        '${event['actor_name'] ?? 'Système'} · ${_date(DateTime.tryParse(event['created_at']?.toString() ?? ''))}'
                        '${event['reason'] == null ? '' : '\n${event['reason']}'}'
                        '${event['correlation_id'] == null ? '' : '\nRéférence : ${event['correlation_id']}'}',
                      ),
                    );
                  }),
                ]),
                _panel(context, 'Chronologie administrative', [
                  if (dispute.events.isEmpty) const Text('Aucun événement enregistré.')
                  else ...dispute.events.map((event) => ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.history),
                    title: Text(_eventLabel(event['event_type']?.toString() ?? 'event')),
                    subtitle: Text('${event['actor_name'] ?? 'Système'} · ${_date(DateTime.tryParse(event['created_at']?.toString() ?? ''))}\n${event['reason'] ?? ''}'),
                  )),
                ]),
                _panel(context, 'Demandes et réponses', [
                  if (dispute.messages.isEmpty) const Text('Aucune demande ni réponse.')
                  else ...dispute.messages.map((message) => ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(message['message_type'] == 'response' ? Icons.reply : Icons.mark_email_unread_outlined),
                    title: Text(_messageTypeLabel(message['message_type']?.toString() ?? 'message')),
                    subtitle: Text('${message['body'] ?? ''}\nDestinataire : ${message['recipient_name'] ?? message['recipient_id'] ?? '—'}'),
                    isThreeLine: true,
                  )),
                ]),
                _panel(context, 'Preuves', [
                  if (!dispute.evidenceAccess)
                    const Text('Votre rôle ne dispose pas de la permission de consulter les preuves.')
                  else if (dispute.evidences.isEmpty) const Text('Aucune pièce justificative transmise.')
                  else ...dispute.evidences.map((evidence) => ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.attach_file),
                    title: Text(evidence['original_name']?.toString() ?? 'Pièce jointe'),
                    subtitle: Text('${evidence['mime_type'] ?? ''} · ${evidence['size'] ?? 0} octets'),
                    trailing: IconButton(
                      tooltip: 'Télécharger et ouvrir',
                      icon: const Icon(Icons.download),
                      onPressed: () async {
                        try {
                          await provider.openEvidence(dispute.id,
                              (evidence['id'] as num).toInt(),
                              evidence['original_name']?.toString() ?? 'preuve');
                        } catch (error) {
                          if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.toString())));
                        }
                      },
                    ),
                  )),
                ]),
                if (!['resolved', 'dismissed'].contains(dispute.status))
                  _actions(context, provider, dispute),
                if (provider.errorMessage != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(provider.errorMessage!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _actions(BuildContext context, AdminVisitProvider provider, dynamic dispute) {
    final user = context.watch<AuthProvider>().user;
    bool can(String permission) =>
        user?.isAdmin == true || (user?.permissions.contains(permission) ?? false);
    final actions = <Widget>[
          if (can('admin.visit_disputes.request_information')) ...[
            OutlinedButton.icon(
              onPressed: provider.isActionRunning ? null : () => _request(context, provider, dispute, evidence: false),
              icon: const Icon(Icons.question_answer_outlined), label: const Text('Demander explication'),
            ),
            OutlinedButton.icon(
              onPressed: provider.isActionRunning ? null : () => _request(context, provider, dispute, evidence: true),
              icon: const Icon(Icons.attach_file), label: const Text('Demander une preuve'),
            ),
          ],
          if (can('admin.visit_disputes.assign'))
            OutlinedButton.icon(
              onPressed: provider.isActionRunning ? null : () => _assign(context, provider, dispute),
              icon: const Icon(Icons.assignment_ind_outlined), label: const Text('Affecter'),
            ),
          if (can('admin.visit_disputes.resolve')) ...[
            FilledButton.icon(
              onPressed: provider.isActionRunning ? null : () => _resolve(context, provider, dispute),
              icon: const Icon(Icons.fact_check_outlined), label: const Text('Résoudre'),
            ),
            TextButton.icon(
              onPressed: provider.isActionRunning ? null : () => _dismiss(context, provider, dispute),
              icon: const Icon(Icons.close), label: const Text('Clôturer sans suite'),
            ),
          ],
          if (can('admin.visit_disputes.escalate'))
            TextButton.icon(
              onPressed: provider.isActionRunning ? null : () => _escalate(context, provider, dispute),
              icon: const Icon(Icons.trending_up), label: const Text('Escalader'),
            ),
        ];
    if (actions.isEmpty) return const SizedBox.shrink();
    return _panel(context, 'Actions administratives', [
      Wrap(spacing: 8, runSpacing: 8, children: actions),
      if (provider.isActionRunning)
        const Padding(
          padding: EdgeInsets.only(top: 12),
          child: LinearProgressIndicator(),
        ),
    ]);
  }

  Future<void> _request(BuildContext context, AdminVisitProvider provider, dynamic dispute, {required bool evidence}) async {
    final visit = dispute.visit ?? {};
    final tenant = visit['tenant'] is Map ? Map<String, dynamic>.from(visit['tenant']) : <String, dynamic>{};
    final owner = visit['owner'] is Map ? Map<String, dynamic>.from(visit['owner']) : <String, dynamic>{};
    int? recipientId = (tenant['id'] as num?)?.toInt();
    final body = TextEditingController();
    final selected = await showDialog<int>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(builder: (context, setState) => AlertDialog(
        title: Text(evidence ? 'Demander une preuve' : 'Demander des explications'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          DropdownButtonFormField<int>(
            value: recipientId,
            decoration: const InputDecoration(labelText: 'Participant destinataire'),
            items: [
              if (tenant['id'] != null) DropdownMenuItem(value: (tenant['id'] as num).toInt(), child: Text('Locataire · ${tenant['name'] ?? ''}')),
              if (owner['id'] != null) DropdownMenuItem(value: (owner['id'] as num).toInt(), child: Text('Propriétaire · ${owner['name'] ?? ''}')),
            ],
            onChanged: (value) => setState(() => recipientId = value),
          ),
          const SizedBox(height: 12),
          TextField(controller: body, maxLines: 4, decoration: const InputDecoration(labelText: 'Message', border: OutlineInputBorder())),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Annuler')),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, recipientId), child: const Text('Envoyer')),
        ],
      )),
    );
    if (selected == null || body.text.trim().length < 10) {
      body.dispose();
      return;
    }
    try {
      await provider.runAction(() async {
        if (evidence) {
          await provider.apiRequestEvidence(dispute.id, selected, body.text.trim());
        } else {
          await provider.apiRequestExplanation(dispute.id, selected, body.text.trim());
        }
      }, disputeId: dispute.id);
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Demande enregistrée.')));
    } catch (error) {
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.toString())));
    } finally {
      body.dispose();
    }
  }

  Future<void> _assign(BuildContext context, AdminVisitProvider provider, dynamic dispute) async {
    final controller = TextEditingController();
    final confirmed = await _textDialog(context, 'Affecter le dossier', 'Identifiant numérique du membre du personnel', controller, numeric: true);
    if (confirmed != true) {
      controller.dispose();
      return;
    }
    final id = int.tryParse(controller.text.trim());
    if (id == null || id <= 0) {
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Identifiant du personnel invalide.')));
      controller.dispose();
      return;
    }
    try {
      await provider.runAction(() async => provider.apiAssign(dispute.id, id), disputeId: dispute.id);
    } catch (error) {
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.toString())));
    } finally {
      controller.dispose();
    }
  }

  Future<void> _resolve(BuildContext context, AdminVisitProvider provider, dynamic dispute) async {
    const choices = {
      'substantiated': 'Contestation fondée',
      'unsubstantiated': 'Contestation non fondée',
      'insufficient_evidence': 'Éléments insuffisants',
      'responsibility_undetermined': 'Responsabilité non déterminée',
    };
    String resolution = 'insufficient_evidence';
    bool notifyParticipants = true;
    final reason = TextEditingController();
    final ok = await showDialog<bool>(context: context, builder: (dialogContext) =>
      StatefulBuilder(builder: (context, setState) => AlertDialog(
        title: const Text('Décision administrative'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          DropdownButtonFormField<String>(
            value: resolution,
            items: choices.entries.map((e) => DropdownMenuItem(value: e.key, child: Text(e.value))).toList(),
            onChanged: (value) => setState(() => resolution = value ?? resolution),
          ),
          const SizedBox(height: 12),
          TextField(controller: reason, maxLines: 4, decoration: const InputDecoration(labelText: 'Motif détaillé (obligatoire)', border: OutlineInputBorder())),
          const SizedBox(height: 8),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Notifier les participants'),
            value: notifyParticipants,
            onChanged: (value) => setState(() => notifyParticipants = value),
          ),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Annuler')),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Confirmer la décision')),
        ],
      )));
    if (ok != true || reason.text.trim().length < 20) {
      reason.dispose();
      return;
    }
    try {
      await provider.runAction(() async =>
          provider.apiResolve(dispute.id, resolution, reason.text.trim(), notifyParticipants: notifyParticipants), disputeId: dispute.id);
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Décision enregistrée par le serveur.')));
    } catch (error) {
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.toString())));
    } finally {
      reason.dispose();
    }
  }

  Future<void> _dismiss(BuildContext context, AdminVisitProvider provider, dynamic dispute) async {
    final reason = TextEditingController();
    final ok = await _textDialog(context, 'Clôturer sans suite', 'Justification obligatoire', reason);
    if (ok != true || reason.text.trim().length < 20) {
      reason.dispose();
      return;
    }
    try {
      await provider.runAction(() async => provider.apiDismiss(dispute.id, reason.text.trim()), disputeId: dispute.id);
    } catch (error) {
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.toString())));
    } finally {
      reason.dispose();
    }
  }

  Future<void> _escalate(BuildContext context, AdminVisitProvider provider, dynamic dispute) async {
    try {
      await provider.loadEscalationRecipients();
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Impossible de charger les responsables autorisés : $error')),
        );
      }
      return;
    }

    if (provider.escalationRecipients.isEmpty) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Aucun autre administrateur actif ne peut recevoir cette escalade.')),
        );
      }
      return;
    }

    int? recipientId;
    final reasonController = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Escalader le dossier'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<int>(
                value: recipientId,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Responsable administratif destinataire',
                  border: OutlineInputBorder(),
                ),
                items: provider.escalationRecipients.map((recipient) {
                  final id = (recipient['id'] as num).toInt();
                  return DropdownMenuItem<int>(
                    value: id,
                    child: Text(recipient['name']?.toString() ?? 'Administrateur #$id'),
                  );
                }).toList(),
                onChanged: (value) => setState(() => recipientId = value),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: reasonController,
                onChanged: (_) => setState(() {}),
                minLines: 3,
                maxLines: 5,
                maxLength: 2000,
                decoration: const InputDecoration(
                  labelText: 'Motif de transmission (10 caractères minimum)',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Annuler'),
            ),
            FilledButton(
              onPressed: recipientId == null || reasonController.text.trim().length < 10
                  ? null
                  : () => Navigator.pop(dialogContext, true),
              child: const Text('Transmettre'),
            ),
          ],
        ),
      ),
    );

    final reason = reasonController.text.trim();
    if (confirmed != true || recipientId == null || reason.length < 10) {
      reasonController.dispose();
      return;
    }

    try {
      await provider.runAction(
        () async => provider.apiEscalate(dispute.id, reason, recipientId!),
        disputeId: dispute.id,
      );
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Dossier transmis au responsable désigné.')),
        );
      }
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.toString())));
      }
    } finally {
      reasonController.dispose();
    }
  }

  Future<bool?> _textDialog(BuildContext context, String title, String label, TextEditingController controller, {bool numeric = false}) =>
      showDialog<bool>(context: context, builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: TextField(controller: controller, keyboardType: numeric ? TextInputType.number : TextInputType.multiline, maxLines: numeric ? 1 : 4, decoration: InputDecoration(labelText: label, border: const OutlineInputBorder())),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Annuler')),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Continuer')),
        ],
      ));

  Widget _panel(BuildContext context, String title, List<Widget> children) => Card(
    margin: const EdgeInsets.only(bottom: 12),
    child: Padding(padding: const EdgeInsets.all(16), child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
        const SizedBox(height: 10), ...children,
      ],
    )),
  );

  Widget _line(String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(children: [
      SizedBox(width: 110, child: Text(label, style: const TextStyle(fontWeight: FontWeight.w600))),
      Expanded(child: Text(value)),
    ]),
  );

  String _visitStatusLabel(String value) => const {
    'pending': 'En attente',
    'awaiting_tenant_confirmation': 'Confirmation du locataire attendue',
    'reschedule_pending': 'Changement de créneau en attente',
    'confirmed': 'Confirmée',
    'rejected': 'Refusée',
    'cancelled': 'Annulée',
    'completed': 'Terminée',
    'no_show': 'Absence déclarée',
    'expired': 'Expirée',
  }[value] ?? value;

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

  String _resolutionLabel(String value) => const {
    'substantiated': 'Contestation fondée',
    'unsubstantiated': 'Contestation non fondée',
    'insufficient_evidence': 'Éléments insuffisants',
    'responsibility_undetermined': 'Responsabilité non déterminée',
  }[value] ?? value;

  String _messageTypeLabel(String value) => const {
    'request': 'Demande d’explication',
    'evidence_request': 'Demande de preuve',
    'response': 'Réponse du participant',
  }[value] ?? value;

  String _eventLabel(String value) => const {
    'opened_by_participant': 'Dossier ouvert par un participant',
    'opened_by_administration': 'Dossier ouvert par l’administration',
    'assigned': 'Agent affecté',
    'explanation_requested': 'Explications demandées',
    'evidence_requested': 'Preuve demandée',
    'explanation_received': 'Réponse reçue',
    'evidence_response_received': 'Réponse à la demande de preuve reçue',
    'pending_requests_status_updated': 'Statut d’attente actualisé',
    'evidence_added': 'Preuve ajoutée',
    'evidence_request_fulfilled': 'Demande de preuve satisfaite',
    'resolved': 'Décision enregistrée',
    'dismissed': 'Dossier clôturé sans suite',
    'escalated': 'Dossier escaladé',
  }[value] ?? value;

  String _date(DateTime? value) {
    if (value == null) return '—';
    final d = value.toLocal();
    return '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year} ${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
  }
}
