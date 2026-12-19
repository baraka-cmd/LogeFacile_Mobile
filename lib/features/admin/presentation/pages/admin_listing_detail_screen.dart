import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../auth/presentation/providers/auth_provider.dart';
import '../../domain/entities/logefacile_admin.dart';
import '../providers/logefacile_admin_provider.dart';

class AdminListingDetailScreen extends StatefulWidget {
  final int listingId;

  const AdminListingDetailScreen({super.key, required this.listingId});

  @override
  State<AdminListingDetailScreen> createState() =>
      _AdminListingDetailScreenState();
}

class _AdminListingDetailScreenState extends State<AdminListingDetailScreen> {
  AdminListingSummary? _listing;
  String? _error;
  bool _loading = true;
  final Set<int> _selectedReportIds = {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final provider = context.read<LogeFacileAdminProvider>();
    final listing = await provider.getListingDetail(widget.listingId);
    final detailError = provider.error;
    if (listing != null) {
      await provider.loadListingHistory(widget.listingId);
      final historyError = provider.error;
      await provider.loadListingReports(widget.listingId);
      final reportsError = provider.error;
      if (!mounted) return;
      setState(() {
        _listing = listing;
        _error = detailError ?? historyError ?? reportsError;
        _loading = false;
      });
      return;
    }
    if (!mounted) return;
    setState(() {
      _listing = null;
      _error = detailError ?? 'Impossible de charger cette annonce.';
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    context.watch<AuthProvider>();
    final listing = _listing;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Fiche administrative'),
        actions: [
          IconButton(
            tooltip: 'Actualiser',
            onPressed: _load,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? _ErrorState(message: _error!, onRetry: _load)
              : listing == null
                  ? const Center(child: Text('Annonce introuvable.'))
                  : RefreshIndicator(
                      onRefresh: _load,
                      child: ListView(
                        padding: const EdgeInsets.all(16),
                        children: [
                          _buildHeader(listing),
                          const SizedBox(height: 16),
                          _buildPhotos(listing),
                          const SizedBox(height: 18),
                          _buildStatusSection(listing),
                          const SizedBox(height: 18),
                          _buildPropertySection(listing),
                          const SizedBox(height: 18),
                          _buildOwnerSection(listing),
                          const SizedBox(height: 18),
                          _buildActivitySection(listing),
                          const SizedBox(height: 18),
                          _buildModerationActions(listing),
                          const SizedBox(height: 18),
                          if (_can('admin.listings.reports.view')) ...[
                            _buildReportsSection(context),
                            const SizedBox(height: 18),
                          ],
                          if (_can('admin.listings.history.view'))
                            _buildHistorySection(context),
                        ],
                      ),
                    ),
    );
  }

  Widget _buildHeader(AdminListingSummary listing) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(listing.title, style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 5),
        Text(
          'Annonce #${listing.id} • ${listing.neighborhood}',
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        const SizedBox(height: 10),
        Text(
          listing.monthlyRent > 0
              ? '${listing.monthlyRent.toStringAsFixed(0)} ${listing.currency} / mois'
              : 'Loyer non renseigné',
          style: Theme.of(context).textTheme.titleLarge,
        ),
      ],
    );
  }

  Widget _buildPhotos(AdminListingSummary listing) {
    final photos = listing.photos.isNotEmpty
        ? listing.photos.map((photo) => photo.url).where((url) => url.isNotEmpty).toList()
        : (listing.photoUrl?.isNotEmpty == true ? [listing.photoUrl!] : <String>[]);
    return _section(
      title: 'Photos du logement',
      child: photos.isEmpty
          ? const Text('Aucune photo disponible.')
          : SizedBox(
              height: 190,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: photos.length,
                separatorBuilder: (_, __) => const SizedBox(width: 10),
                itemBuilder: (context, index) => ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: AspectRatio(
                    aspectRatio: 4 / 3,
                    child: Image.network(
                      photos[index],
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Container(
                        color: Theme.of(context).colorScheme.surfaceContainerHighest,
                        alignment: Alignment.center,
                        child: const Icon(Icons.broken_image_outlined, size: 36),
                      ),
                    ),
                  ),
                ),
              ),
            ),
    );
  }

  Widget _buildStatusSection(AdminListingSummary listing) {
    return _section(
      title: 'États indépendants',
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          _statusChip('Publication', _publicationLabel(listing.status)),
          _statusChip('Disponibilité', _availabilityLabel(listing.availabilityStatus)),
          _statusChip('Modération', _moderationLabel(listing.moderationStatus)),
          _statusChip('Cycle de vie', _lifecycleLabel(listing.lifecycleStatus)),
        ],
      ),
    );
  }

  Widget _buildPropertySection(AdminListingSummary listing) {
    return _section(
      title: 'Informations immobilières',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _detailRow('Type', listing.propertyType),
          _detailRow('Quartier', listing.neighborhood),
          _detailRow('Ville', listing.city),
          _detailRow('Province', listing.province),
          _detailRow('Chambres', '${listing.bedrooms}'),
          _detailRow('Description', listing.description),
          _detailRow('Créée le', _date(listing.createdAt)),
          _detailRow('Publiée le', _date(listing.publishedAt)),
          _detailRow('Archivée le', _date(listing.archivedAt)),
        ],
      ),
    );
  }

  Widget _buildOwnerSection(AdminListingSummary listing) {
    return _section(
      title: 'Propriétaire',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _detailRow('Nom', listing.ownerName ?? 'Non disponible'),
          _detailRow('Identifiant', listing.ownerId?.toString() ?? '—'),
          _detailRow('Téléphone', listing.ownerPhone ?? 'Non autorisé / indisponible'),
          _detailRow('Compte', listing.ownerAccountStatus ?? 'Inconnu'),
          _detailRow('Compte actif', listing.ownerIsActive == null
              ? 'Inconnu'
              : (listing.ownerIsActive! ? 'Oui' : 'Non')),
          _detailRow('Vérification', listing.ownerVerificationStatus ?? 'Aucun dossier'),
          _detailRow('Identité', listing.ownerIdentityStatus ?? 'Inconnue'),
          _detailRow('Droit de proposer', listing.ownerAuthorityStatus ?? 'Inconnu'),
          const SizedBox(height: 6),
          Text(
            'Les justificatifs d’identité ne sont pas exposés dans ce module. Leur consultation reste réservée au module de vérification.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }

  Widget _buildActivitySection(AdminListingSummary listing) {
    return _section(
      title: 'Activité liée au logement',
      child: Wrap(
        spacing: 10,
        runSpacing: 10,
        children: [
          _metric('Visites', listing.visitsTotal),
          _metric('En attente', listing.visitsPending),
          _metric('Confirmées', listing.visitsConfirmed),
          _metric('Terminées', listing.visitsCompleted),
          _metric('Annulées', listing.visitsCancelled),
          _metric('Avis', listing.reviewsCount),
          _metric('Signalements', listing.reportsCount),
          _metric('À traiter', listing.openReportsCount),
          if (listing.reviewsAverage != null)
            _metric('Note moyenne', listing.reviewsAverage!.toStringAsFixed(1)),
        ],
      ),
    );
  }

  Widget _buildModerationActions(AdminListingSummary listing) {
    final status = listing.moderationStatus;
    final isActiveLifecycle = listing.lifecycleStatus == 'active';
    final canReview = isActiveLifecycle &&
        ['pending', 'normal', 'flagged', 'under_review', 'reinstated'].contains(status);
    final canRemove = isActiveLifecycle && status != 'removed';
    final canReinstate = isActiveLifecycle && status == 'removed';

    return _section(
      title: 'Décision de modération',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (listing.moderationReason?.isNotEmpty == true)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Text('Dernier motif : ${listing.moderationReason}'),
            ),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (canReview && _can('admin.listings.review'))
                OutlinedButton.icon(
                  onPressed: _busy ? null : () => _performAction(
                    listing,
                    action: 'mark_compliant',
                    reasonCode: 'review_compliant',
                    title: 'Déclarer conforme',
                  ),
                  icon: const Icon(Icons.verified_outlined),
                  label: const Text('Conforme'),
                ),
              if (canReview && _can('admin.listings.flag'))
                OutlinedButton.icon(
                  onPressed: _busy ? null : () => _performAction(
                    listing,
                    action: 'flag',
                    reasonCode: 'requires_attention',
                    title: 'Signaler pour examen',
                  ),
                  icon: const Icon(Icons.flag_outlined),
                  label: const Text('Signaler'),
                ),
              if (canReview && _can('admin.listings.review'))
                OutlinedButton.icon(
                  onPressed: _busy ? null : () => _performAction(
                    listing,
                    action: 'start_review',
                    reasonCode: 'manual_review',
                    title: 'Mettre en examen',
                  ),
                  icon: const Icon(Icons.manage_search),
                  label: const Text('En examen'),
                ),
              if (canRemove && _can('admin.listings.remove'))
                FilledButton.icon(
                  onPressed: _busy ? null : () => _performAction(
                    listing,
                    action: 'remove',
                    reasonCode: 'policy_violation',
                    title: 'Retirer l’annonce',
                    requiresRemovalScope: true,
                  ),
                  icon: const Icon(Icons.visibility_off_outlined),
                  label: const Text('Retirer'),
                ),
              if (canReinstate && _can('admin.listings.reinstate'))
                FilledButton.icon(
                  onPressed: _busy ? null : () => _performAction(
                    listing,
                    action: 'reinstate',
                    reasonCode: 'issue_corrected',
                    title: 'Rétablir l’annonce',
                  ),
                  icon: const Icon(Icons.restore),
                  label: const Text('Rétablir'),
                ),
            ],
          ),
          if (listing.lifecycleStatus == 'archived')
            const Padding(
              padding: EdgeInsets.only(top: 10),
              child: Text('Cette annonce est archivée. Elle doit être restaurée avant toute nouvelle décision de modération.'),
            ),
          if (_busy)
            const Padding(
              padding: EdgeInsets.only(top: 12),
              child: LinearProgressIndicator(),
            ),
          const SizedBox(height: 8),
          Text(
            'Le rétablissement administratif ne republie pas une annonce que le propriétaire avait dépubliée.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }

  Widget _buildReportsSection(BuildContext context) {
    final reports = context.watch<LogeFacileAdminProvider>().listingReports;
    return _section(
      title: 'Signalements associés',
      child: reports.isEmpty
          ? const Text('Aucun signalement associé à cette annonce.')
          : Column(
              children: reports.map((report) {
                final canAssociate = report.status == 'open' || report.status == 'in_review';
                return Column(
                  children: [
                    if (canAssociate)
                      CheckboxListTile(
                        contentPadding: EdgeInsets.zero,
                        value: _selectedReportIds.contains(report.id),
                        onChanged: (selected) => setState(() {
                          if (selected == true) {
                            _selectedReportIds.add(report.id);
                          } else {
                            _selectedReportIds.remove(report.id);
                          }
                        }),
                        title: Text(report.reasonCode),
                        subtitle: Text(
                          '${report.status} • ${report.description ?? 'Aucune description'}',
                        ),
                        controlAffinity: ListTileControlAffinity.leading,
                      )
                    else
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(report.reasonCode),
                        subtitle: Text(
                          '${report.status} • ${report.description ?? 'Aucune description'}',
                        ),
                      ),
                  ],
                );
              }).toList(),
            ),
    );
  }

  Widget _buildHistorySection(BuildContext context) {
    final events = context.watch<LogeFacileAdminProvider>().listingHistory;
    return _section(
      title: 'Historique des décisions',
      child: events.isEmpty
          ? const Text('Aucune décision de modération enregistrée.')
          : Column(
              children: events.map((event) => ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.history),
                title: Text(_actionLabel(event.action)),
                subtitle: Text(
                  '${event.reason}\nAvant : ${_formatValues(event.oldValues)}\nAprès : ${_formatValues(event.newValues)}\nAgent : ${event.actorName ?? 'Système'}\n${_date(event.createdAt)}',
                ),
                isThreeLine: true,
              )).toList(),
            ),
    );
  }

  bool _can(String permission) {
    final auth = context.read<AuthProvider>();
    return auth.isAdmin ||
        auth.user?.permissions.contains(permission) == true ||
        auth.user?.permissions.contains('admin.listings.manage') == true;
  }

  bool get _busy => context.watch<LogeFacileAdminProvider>().actionLoading;

  Future<void> _performAction(
    AdminListingSummary listing, {
    required String action,
    required String reasonCode,
    required String title,
    bool requiresRemovalScope = false,
  }) async {
    final reasonController = TextEditingController();
    String removalScope = 'temporary';
    final result = await showDialog<Map<String, String>>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(title),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (requiresRemovalScope) ...[
                  DropdownButtonFormField<String>(
                    initialValue: removalScope,
                    decoration: const InputDecoration(labelText: 'Portée du retrait'),
                    items: const [
                      DropdownMenuItem(value: 'temporary', child: Text('Temporaire')),
                      DropdownMenuItem(value: 'permanent', child: Text('Définitif')),
                    ],
                    onChanged: (value) => setDialogState(
                      () => removalScope = value ?? 'temporary',
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                TextField(
                  controller: reasonController,
                  minLines: 3,
                  maxLines: 5,
                  decoration: const InputDecoration(
                    labelText: 'Motif détaillé (obligatoire)',
                    border: OutlineInputBorder(),
                  ),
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
                final reason = reasonController.text.trim();
                if (reason.length < 5) return;
                Navigator.pop(dialogContext, {
                  'reason': reason,
                  'removal_scope': removalScope,
                });
              },
              child: const Text('Confirmer'),
            ),
          ],
        ),
      ),
    );
    reasonController.dispose();
    if (result == null) return;

    final provider = context.read<LogeFacileAdminProvider>();
    final ok = await provider.moderateListing(
      listing,
      action: action,
      reasonCode: reasonCode,
      reason: result['reason']!,
      removalScope: requiresRemovalScope ? result['removal_scope'] : null,
      reportIds: _selectedReportIds.toList(),
    );
    if (!mounted) return;
    if (!ok) {
      _showMessage(provider.error ?? 'La décision n’a pas été enregistrée.');
      return;
    }
    _selectedReportIds.clear();
    _showMessage('Décision enregistrée.');
    await _load();
  }

  Widget _section({required String title, required Widget child}) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 12),
            child,
          ],
        ),
      ),
    );
  }

  Widget _statusChip(String label, String value) {
    return Chip(label: Text('$label : $value'));
  }

  Widget _metric(String label, Object value) {
    return Chip(
      avatar: const Icon(Icons.insights_outlined, size: 16),
      label: Text('$label : $value'),
    );
  }

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 125,
            child: Text(
              label,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
          Expanded(child: Text(value.isEmpty ? '—' : value)),
        ],
      ),
    );
  }

  String _publicationLabel(String value) => switch (value) {
        'draft' => 'Brouillon / dépubliée',
        'published' => 'Publiée',
        _ => value,
      };

  String _availabilityLabel(String value) => switch (value) {
        'available' => 'Disponible',
        'rented' => 'Loué',
        _ => value,
      };

  String _lifecycleLabel(String value) => switch (value) {
        'active' => 'Active',
        'archived' => 'Archivée',
        _ => value,
      };

  String _moderationLabel(String value) => switch (value) {
        'normal' => 'Ancien état — non réexaminé',
        'pending' => 'En attente',
        'compliant' => 'Conforme',
        'flagged' => 'Signalé',
        'under_review' => 'En examen',
        'removed' => 'Retiré',
        'reinstated' => 'Rétabli',
        _ => value,
      };

  String _actionLabel(String value) => switch (value) {
        'mark_compliant' => 'Annonce déclarée conforme',
        'flag' => 'Annonce signalée',
        'start_review' => 'Examen commencé',
        'remove' => 'Annonce retirée',
        'reinstate' => 'Annonce rétablie',
        'report_assigned' => 'Signalement attribué à un agent',
        'report_resolved' => 'Signalement résolu',
        'report_dismissed' => 'Signalement classé sans suite',
        'owner_created' => 'Annonce créée par le propriétaire',
        'owner_content_updated' => 'Informations modifiées par le propriétaire',
        'owner_photo_added' => 'Photo ajoutée par le propriétaire',
        'owner_photo_replaced' => 'Photo remplacée par le propriétaire',
        'owner_photo_removed' => 'Photo supprimée par le propriétaire',
        'owner_photos_reordered' => 'Photos réorganisées par le propriétaire',
        'owner_photos_cleared' => 'Photos supprimées par le propriétaire',
        'owner_published' => 'Annonce publiée par le propriétaire',
        'owner_unpublished' => 'Annonce dépubliée par le propriétaire',
        'owner_archived' => 'Annonce archivée par le propriétaire',
        'owner_restored' => 'Annonce restaurée par le propriétaire',
        'owner_availability_changed' => 'Disponibilité modifiée par le propriétaire',
        _ => value,
      };

  String _formatValues(Map<String, dynamic> values) {
    if (values.isEmpty) return '—';
    return values.entries
        .map((entry) => '${entry.key}: ${entry.value}')
        .join(' • ');
  }

  String _date(String? value) {
    if (value == null || value.isEmpty) return '—';
    final date = DateTime.tryParse(value)?.toLocal();
    if (date == null) return value;
    return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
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
