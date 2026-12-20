import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/participant_visit_dispute_provider.dart';
import '../../../auth/presentation/providers/auth_provider.dart';

class ParticipantVisitDisputeDetailScreen extends StatefulWidget {
  final int disputeId;
  const ParticipantVisitDisputeDetailScreen({super.key, required this.disputeId});

  @override
  State<ParticipantVisitDisputeDetailScreen> createState() => _ParticipantVisitDisputeDetailScreenState();
}

class _ParticipantVisitDisputeDetailScreenState extends State<ParticipantVisitDisputeDetailScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) =>
        context.read<ParticipantVisitDisputeProvider>().loadDetail(widget.disputeId));
  }

  @override
  Widget build(BuildContext context) {
    final currentUserId = context.watch<AuthProvider>().user?.id;
    return Scaffold(
      appBar: AppBar(title: const Text('Détail de la contestation')),
      body: Consumer<ParticipantVisitDisputeProvider>(
        builder: (context, provider, _) {
          if (provider.isLoading) return const Center(child: CircularProgressIndicator());
          final dispute = provider.selected;
          if (provider.errorMessage != null && dispute == null) {
            return Center(child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Text(provider.errorMessage!, textAlign: TextAlign.center),
                const SizedBox(height: 12),
                OutlinedButton(onPressed: () => provider.loadDetail(widget.disputeId), child: const Text('Réessayer')),
              ]),
            ));
          }
          if (dispute == null) return const Center(child: Text('Dossier introuvable.'));
          final closed = ['resolved', 'dismissed'].contains(dispute.status);
          return RefreshIndicator(
            onRefresh: () => provider.loadDetail(widget.disputeId),
            child: ListView(padding: const EdgeInsets.all(16), children: [
              _panel(context, 'État du dossier', [
                _line('Référence', '#${dispute.id}'),
                _line('Statut', dispute.status),
                _line('Catégorie', dispute.category),
                _line('Créé le', _date(dispute.createdAt)),
                Text(dispute.description),
                if (dispute.resolutionReason != null) ...[
                  const Divider(),
                  Text('Décision : ${dispute.resolutionType ?? '—'}', style: const TextStyle(fontWeight: FontWeight.bold)),
                  Text(dispute.resolutionReason!),
                ],
              ]),
              _panel(context, 'Demandes et réponses', [
                if (dispute.messages.isEmpty) const Text('Aucun échange administratif pour le moment.')
                else ...dispute.messages.map((message) {
                  final isRequest = ['request', 'evidence_request'].contains(message['message_type']);
                  final canRespond = isRequest &&
                      message['responded_at'] == null &&
                      (message['recipient_id'] as num?)?.toInt() == currentUserId;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(isRequest ? 'Demande de l’administration' : 'Réponse',
                          style: const TextStyle(fontWeight: FontWeight.bold)),
                      const SizedBox(height: 4),
                      Text(message['body']?.toString() ?? ''),
                      if (message['response_due_at'] != null)
                        Text('Échéance : ${_date(DateTime.tryParse(message['response_due_at'].toString()))}',
                            style: Theme.of(context).textTheme.bodySmall),
                      if (canRespond)
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton.icon(
                            onPressed: provider.isSaving ? null : () => _respond(context, provider, (message['id'] as num).toInt()),
                            icon: const Icon(Icons.reply),
                            label: const Text('Répondre'),
                          ),
                        ),
                      const Divider(),
                    ]),
                  );
                }),
              ]),
              _panel(context, 'Mes pièces justificatives', [
                if (dispute.evidences.isEmpty) const Text('Vous n’avez pas encore transmis de preuve.')
                else ...dispute.evidences.map((evidence) => ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.attach_file),
                  title: Text(evidence['original_name']?.toString() ?? 'Pièce jointe'),
                  subtitle: Text('${evidence['mime_type'] ?? ''} · ${evidence['size'] ?? 0} octets'),
                  trailing: IconButton(
                    icon: const Icon(Icons.download),
                    onPressed: () async {
                      try {
                        await provider.openEvidence(dispute.id, (evidence['id'] as num).toInt(),
                            evidence['original_name']?.toString() ?? 'preuve');
                      } catch (error) {
                        if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.toString())));
                      }
                    },
                  ),
                )),
                if (!closed)
                  OutlinedButton.icon(
                    onPressed: provider.isSaving ? null : () => _uploadEvidence(context, provider),
                    icon: const Icon(Icons.upload_file),
                    label: const Text('Ajouter une preuve'),
                  ),
              ]),
              if (provider.errorMessage != null)
                Text(provider.errorMessage!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
            ]),
          );
        },
      ),
    );
  }

  Future<void> _respond(BuildContext context, ParticipantVisitDisputeProvider provider, int messageId) async {
    final controller = TextEditingController();
    final confirmed = await showDialog<bool>(context: context, builder: (dialogContext) => AlertDialog(
      title: const Text('Répondre à la demande'),
      content: TextField(controller: controller, maxLines: 5,
          decoration: const InputDecoration(labelText: 'Votre réponse', border: OutlineInputBorder())),
      actions: [
        TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Annuler')),
        FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Envoyer')),
      ],
    ));
    if (confirmed != true || controller.text.trim().length < 5) {
      controller.dispose();
      return;
    }
    try {
      await provider.respond(widget.disputeId, messageId, controller.text.trim());
    } catch (error) {
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.toString())));
    } finally {
      controller.dispose();
    }
  }

  Future<void> _uploadEvidence(BuildContext context, ParticipantVisitDisputeProvider provider) async {
    final file = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: const ['png', 'jpg', 'jpeg', 'pdf', 'txt'],
    );
    if (file == null) return;
    try {
      final bytes = await file.readAsBytes();
      if (bytes.lengthInBytes > 10 * 1024 * 1024) {
        throw Exception('Le fichier dépasse la taille maximale de 10 Mo.');
      }
      await provider.uploadEvidence(widget.disputeId, bytes, file.name);
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Preuve transmise de manière sécurisée.')));
    } catch (error) {
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.toString())));
    }
  }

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
      SizedBox(width: 100, child: Text(label, style: const TextStyle(fontWeight: FontWeight.w600))),
      Expanded(child: Text(value)),
    ]),
  );

  String _date(DateTime? value) {
    if (value == null) return '—';
    final d = value.toLocal();
    return '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year} ${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
  }
}
