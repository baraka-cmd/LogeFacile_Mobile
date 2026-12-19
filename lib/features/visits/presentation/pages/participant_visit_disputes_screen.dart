import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/participant_visit_dispute_provider.dart';
import '../../../../routes/app_routes.dart';

class ParticipantVisitDisputesScreen extends StatefulWidget {
  final int visitId;
  final bool ownerMode;
  const ParticipantVisitDisputesScreen({super.key, required this.visitId, required this.ownerMode});

  @override
  State<ParticipantVisitDisputesScreen> createState() => _ParticipantVisitDisputesScreenState();
}

class _ParticipantVisitDisputesScreenState extends State<ParticipantVisitDisputesScreen> {
  static const categories = <String, String>{
    'completion_contested': 'Fin de visite contestée',
    'no_show_contested': 'Absence contestée',
    'cancellation_contested': 'Annulation contestée',
    'reschedule_contested': 'Changement de créneau contesté',
    'abusive_behavior': 'Comportement abusif',
    'other': 'Autre incident',
  };

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) =>
        context.read<ParticipantVisitDisputeProvider>().loadForVisit(widget.visitId));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Mes contestations')),
      body: Consumer<ParticipantVisitDisputeProvider>(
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
                OutlinedButton(onPressed: () => provider.loadForVisit(widget.visitId), child: const Text('Réessayer')),
              ]),
            ));
          }
          return Column(children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Les contestations sont suivies séparément du statut de votre visite.',
                    style: Theme.of(context).textTheme.bodyMedium),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: provider.isSaving ? null : () => _openDispute(context, provider),
                    icon: const Icon(Icons.add),
                    label: const Text('Signaler un incident ou contester un événement'),
                  ),
                ),
              ]),
            ),
            Expanded(
              child: provider.disputes.isEmpty
                  ? const Center(child: Text('Aucun dossier de contestation pour cette visite.'))
                  : RefreshIndicator(
                      onRefresh: () => provider.loadForVisit(widget.visitId),
                      child: ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: provider.disputes.length,
                        itemBuilder: (context, index) {
                          final dispute = provider.disputes[index];
                          return Card(
                            child: ListTile(
                              leading: const Icon(Icons.report_problem_outlined),
                              title: Text(categories[dispute.category] ?? dispute.category),
                              subtitle: Text('Dossier #${dispute.id} · ${dispute.status}\n${dispute.description}'),
                              isThreeLine: true,
                              trailing: const Icon(Icons.chevron_right),
                              onTap: () => Navigator.pushNamed(
                                context, AppRoutes.visitDisputeDetail,
                                arguments: {'dispute_id': dispute.id, 'owner_mode': widget.ownerMode},
                              ),
                            ),
                          );
                        },
                      ),
                    ),
            ),
          ]);
        },
      ),
    );
  }

  Future<void> _openDispute(BuildContext context, ParticipantVisitDisputeProvider provider) async {
    String category = 'completion_contested';
    final description = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(builder: (context, setState) => AlertDialog(
        title: const Text('Ouvrir une contestation'),
        content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
          DropdownButtonFormField<String>(
            value: category,
            decoration: const InputDecoration(labelText: 'Type d’incident'),
            items: categories.entries.map((e) => DropdownMenuItem(value: e.key, child: Text(e.value))).toList(),
            onChanged: (value) => setState(() => category = value ?? category),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: description,
            maxLines: 5,
            decoration: const InputDecoration(
              labelText: 'Décrivez les faits (20 caractères minimum)',
              border: OutlineInputBorder(),
            ),
          ),
        ])),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Annuler')),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Envoyer')),
        ],
      )),
    );
    if (confirmed != true) return;
    if (description.text.trim().length < 20) {
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('La description doit contenir au moins 20 caractères.')),
      );
      return;
    }
    try {
      final id = await provider.create(widget.visitId, category, description.text.trim());
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Votre contestation a été enregistrée.')));
        Navigator.pushNamed(context, AppRoutes.visitDisputeDetail,
            arguments: {'dispute_id': id, 'owner_mode': widget.ownerMode});
      }
    } catch (error) {
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.toString())));
    } finally {
      description.dispose();
    }
  }
}
