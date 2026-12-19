import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../routes/app_routes.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../domain/entities/logefacile_admin.dart';
import '../providers/logefacile_admin_provider.dart';

class AdminListingReportsScreen extends StatefulWidget {
  const AdminListingReportsScreen({super.key});

  @override
  State<AdminListingReportsScreen> createState() =>
      _AdminListingReportsScreenState();
}

class _AdminListingReportsScreenState extends State<AdminListingReportsScreen> {
  String _status = 'open';
  String _reasonCode = '';
  String _search = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  bool _can(String permission) {
    final auth = context.read<AuthProvider>();
    return auth.isAdmin ||
        auth.user?.permissions.contains(permission) == true ||
        auth.user?.permissions.contains('admin.listings.manage') == true;
  }

  Future<void> _load() {
    if (!_can('admin.listings.reports.view')) return Future<void>.value();
    return context.read<LogeFacileAdminProvider>().loadListingReportInbox(
      filters: {
        if (_search.isNotEmpty) 'search': _search,
        if (_status.isNotEmpty) 'status': _status,
        if (_reasonCode.isNotEmpty) 'reason_code': _reasonCode,
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    context.watch<AuthProvider>();
    if (!_can('admin.listings.reports.view')) {
      return Scaffold(
        appBar: AppBar(title: const Text('Signalements immobiliers')),
        body: const Center(child: Text('Vous ne disposez pas du droit de consulter les signalements.')),
      );
    }
    return Scaffold(
      appBar: AppBar(
        title: const Text('Signalements immobiliers'),
        actions: [
          IconButton(
            tooltip: 'Actualiser',
            onPressed: _load,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: Consumer<LogeFacileAdminProvider>(
        builder: (context, provider, _) {
          if (provider.loading && provider.listingReportInbox.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }
          if (provider.error != null && provider.listingReportInbox.isEmpty) {
            return _ErrorState(message: provider.error!, onRetry: _load);
          }

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: DropdownButtonFormField<String>(
                  initialValue: _status,
                  decoration: const InputDecoration(
                    labelText: 'État du traitement',
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem(value: '', child: Text('Tous')),
                    DropdownMenuItem(value: 'open', child: Text('En attente')),
                    DropdownMenuItem(value: 'in_review', child: Text('En examen')),
                    DropdownMenuItem(value: 'resolved', child: Text('Résolus')),
                    DropdownMenuItem(value: 'dismissed', child: Text('Classés sans suite')),
                  ],
                  onChanged: (value) {
                    setState(() => _status = value ?? '');
                    _load();
                  },
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: TextField(
                  decoration: const InputDecoration(
                    labelText: 'Rechercher une annonce ou un déclarant',
                    prefixIcon: Icon(Icons.search),
                    border: OutlineInputBorder(),
                  ),
                  onSubmitted: (value) {
                    setState(() => _search = value.trim());
                    _load();
                  },
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: DropdownButtonFormField<String>(
                  initialValue: _reasonCode,
                  decoration: const InputDecoration(
                    labelText: 'Motif du signalement',
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem(value: '', child: Text('Tous les motifs')),
                    DropdownMenuItem(value: 'misleading_information', child: Text('Informations trompeuses')),
                    DropdownMenuItem(value: 'photos_mismatch', child: Text('Photos non conformes')),
                    DropdownMenuItem(value: 'already_rented', child: Text('Logement déjà loué')),
                    DropdownMenuItem(value: 'misleading_price', child: Text('Prix trompeur')),
                    DropdownMenuItem(value: 'incorrect_location', child: Text('Localisation incorrecte')),
                    DropdownMenuItem(value: 'duplicate_listing', child: Text('Annonce dupliquée')),
                    DropdownMenuItem(value: 'suspected_fraud', child: Text('Suspicion de fraude')),
                    DropdownMenuItem(value: 'inappropriate_content', child: Text('Contenu inapproprié')),
                    DropdownMenuItem(value: 'other', child: Text('Autre')),
                  ],
                  onChanged: (value) {
                    setState(() => _reasonCode = value ?? '');
                    _load();
                  },
                ),
              ),
              Expanded(
                child: RefreshIndicator(
                  onRefresh: _load,
                  child: provider.listingReportInbox.isEmpty
                      ? ListView(
                          children: const [
                            SizedBox(height: 120),
                            Center(child: Text('Aucun signalement pour ce filtre.')),
                          ],
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.all(16),
                          itemCount: provider.listingReportInbox.length +
                              (provider.listingReportHasMore ? 1 : 0),
                          itemBuilder: (context, index) {
                            if (index == provider.listingReportInbox.length) {
                              return Padding(
                                padding: const EdgeInsets.symmetric(vertical: 12),
                                child: OutlinedButton(
                                  onPressed: provider.loading
                                      ? null
                                      : () => provider.loadMoreListingReports(
                                            filters: {
                                              if (_search.isNotEmpty) 'search': _search,
                                              if (_status.isNotEmpty) 'status': _status,
                                              if (_reasonCode.isNotEmpty) 'reason_code': _reasonCode,
                                            },
                                          ),
                                  child: const Text('Charger les signalements suivants'),
                                ),
                              );
                            }
                            final report = provider.listingReportInbox[index];
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: _ReportCard(
                                report: report,
                                busy: provider.actionLoading,
                                canManage: _can('admin.listings.reports.manage'),
                                canViewListing: _can('admin.listings.view_details'),
                                onAssign: () async {
                                  final ok = await provider.assignListingReport(report.id);
                                  if (ok && mounted) _showMessage('Signalement attribué.');
                                },
                                onResolve: () => _resolve(provider, report),
                                onDismiss: () => _dismiss(provider, report),
                                onOpenListing: () => Navigator.pushNamed(
                                  context,
                                  AppRoutes.adminListingDetail,
                                  arguments: {'listingId': report.listingId},
                                ),
                              ),
                            );
                          },
                        ),
                ),
              ),
              if (provider.error != null)
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Text(
                    provider.error!,
                    style: TextStyle(color: Theme.of(context).colorScheme.error),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _resolve(
    LogeFacileAdminProvider provider,
    AdminListingReportSummary report,
  ) async {
    final controller = TextEditingController();
    final resolution = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Résoudre le signalement'),
        content: TextField(
          controller: controller,
          minLines: 2,
          maxLines: 4,
          decoration: const InputDecoration(
            labelText: 'Décision et éléments examinés',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: const Text('Résoudre'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (resolution == null) return;
    if (resolution.length < 5) {
      _showMessage('La résolution doit contenir au moins 5 caractères.');
      return;
    }
    final ok = await provider.resolveListingReport(
      report.id,
      resolutionCode: 'issue_confirmed',
      resolution: resolution,
    );
    if (ok && mounted) _showMessage('Signalement résolu.');
  }

  Future<void> _dismiss(
    LogeFacileAdminProvider provider,
    AdminListingReportSummary report,
  ) async {
    final controller = TextEditingController();
    final resolution = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Classer sans suite'),
        content: TextField(
          controller: controller,
          minLines: 2,
          maxLines: 4,
          decoration: const InputDecoration(
            labelText: 'Motif du classement',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: const Text('Classer'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (resolution == null) return;
    if (resolution.length < 5) {
      _showMessage('Le motif doit contenir au moins 5 caractères.');
      return;
    }
    final ok = await provider.dismissListingReport(
      report.id,
      resolution: resolution,
    );
    if (ok && mounted) _showMessage('Signalement classé sans suite.');
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }
}

class _ReportCard extends StatelessWidget {
  const _ReportCard({
    required this.report,
    required this.busy,
    required this.canManage,
    required this.canViewListing,
    required this.onAssign,
    required this.onResolve,
    required this.onDismiss,
    required this.onOpenListing,
  });

  final AdminListingReportSummary report;
  final bool busy;
  final bool canManage;
  final bool canViewListing;
  final VoidCallback onAssign;
  final VoidCallback onResolve;
  final VoidCallback onDismiss;
  final VoidCallback onOpenListing;

  @override
  Widget build(BuildContext context) {
    final statusLabel = switch (report.status) {
      'open' => 'En attente',
      'in_review' => 'En examen',
      'resolved' => 'Résolu',
      'dismissed' => 'Classé sans suite',
      _ => report.status,
    };

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    report.listingTitle ?? 'Annonce #${report.listingId ?? '-'}',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                Chip(label: Text(statusLabel)),
              ],
            ),
            const SizedBox(height: 6),
            Text('Motif : ${report.reasonCode}'),
            if (report.description?.isNotEmpty == true) ...[
              const SizedBox(height: 4),
              Text(report.description!),
            ],
            if (report.reporterName?.isNotEmpty == true) ...[
              const SizedBox(height: 6),
              Text('Signalé par : ${report.reporterName}'),
            ],
            if (report.assigneeName?.isNotEmpty == true)
              Text('Agent : ${report.assigneeName}'),
            if (report.assignedAt?.isNotEmpty == true)
              Text('Attribué le : ${report.assignedAt}'),
            if (report.resolution?.isNotEmpty == true)
              Text('Résolution : ${report.resolution}'),
            if (report.reviewedAt?.isNotEmpty == true)
              Text('Examiné le : ${report.reviewedAt}'),
            if (canViewListing)
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: onOpenListing,
                  icon: const Icon(Icons.open_in_new),
                  label: const Text('Ouvrir l’annonce'),
                ),
              ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                if (canManage && report.status == 'open')
                  OutlinedButton(
                    onPressed: busy ? null : onAssign,
                    child: const Text('M’attribuer'),
                  ),
                if (canManage && (report.status == 'open' || report.status == 'in_review')) ...[
                  FilledButton(
                    onPressed: busy ? null : onResolve,
                    child: const Text('Résoudre'),
                  ),
                  TextButton(
                    onPressed: busy ? null : onDismiss,
                    child: const Text('Classer sans suite'),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.message, required this.onRetry});

  final String message;
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            FilledButton(onPressed: onRetry, child: const Text('Réessayer')),
          ],
        ),
      ),
    );
  }
}
