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
              itemCount: provider.disputes.length,
              itemBuilder: (context, index) => _card(context, provider.disputes[index]),
            ),
          );
        },
      ),
    );
  }

  Widget _card(BuildContext context, VisitDisputeModel dispute) => Card(
    margin: const EdgeInsets.only(bottom: 10),
    child: ListTile(
      contentPadding: const EdgeInsets.all(14),
      leading: const CircleAvatar(child: Icon(Icons.report_problem_outlined)),
      title: Text('Dossier #${dispute.id} · ${dispute.category}'),
      subtitle: Padding(
        padding: const EdgeInsets.only(top: 6),
        child: Text([
          dispute.listingTitle ?? 'Logement non précisé',
          dispute.visitReference ?? 'Visite #${dispute.visitId}',
          'Statut : ${dispute.status}',
          if (dispute.assigneeName != null) 'Agent : ${dispute.assigneeName}',
        ].join('\n')),
      ),
      isThreeLine: true,
      trailing: const Icon(Icons.chevron_right),
      onTap: () => Navigator.pushNamed(context, AppRoutes.adminVisitDisputeDetail,
          arguments: {'dispute_id': dispute.id}),
    ),
  );
}
