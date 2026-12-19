import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../../routes/app_routes.dart';
import '../../../../auth/presentation/providers/auth_provider.dart';
import '../../../presentation/widgets/admin_scaffold.dart';
import '../providers/admin_listing_review_provider.dart';
import '../../data/models/admin_listing_review_model.dart';

class AdminListingReviewDetailScreen extends StatefulWidget {
  const AdminListingReviewDetailScreen({super.key, required this.reviewId});
  final int reviewId;

  @override
  State<AdminListingReviewDetailScreen> createState() => _AdminListingReviewDetailScreenState();
}

class _AdminListingReviewDetailScreenState extends State<AdminListingReviewDetailScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AdminListingReviewProvider>().loadDetail(widget.reviewId);
    });
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    return AdminScaffold(
      title: 'Détail de l’avis',
      subtitle: 'Examen du contenu et contexte immobilier',
      currentRoute: AppRoutes.adminListingReviews,
      adminName: user?.name ?? 'Administration',
      adminEmail: user?.email ?? '',
      adminAvatar: user?.avatar,
      onNavigate: (route) => Navigator.of(context).pushNamed(route),
      child: Consumer<AdminListingReviewProvider>(builder: (context, provider, _) {
        if (provider.loading && provider.selectedReview == null) {
          return const Center(child: CircularProgressIndicator());
        }
        if (provider.error != null && provider.selectedReview == null) {
          return Center(child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Text(provider.error!, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              OutlinedButton(onPressed: () => provider.loadDetail(widget.reviewId), child: const Text('Réessayer')),
            ]),
          ));
        }
        final review = provider.selectedReview;
        if (review == null) return const Center(child: Text('Avis introuvable.'));
        return RefreshIndicator(
          onRefresh: () async => provider.loadDetail(widget.reviewId),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _reviewHeader(review),
              const SizedBox(height: 12),
              _section('Locataire auteur', [
                _line('Nom', review.tenantName ?? 'Non disponible'),
                _line('Identifiant du compte', review.tenantId?.toString() ?? '—'),
              ]),
              const SizedBox(height: 12),
              _section('Logement évalué', [
                _line('Annonce', review.listingTitle ?? 'Logement #' + review.listingId.toString()),
                _line('Identifiant', review.listingId.toString()),
                _line('Quartier', review.neighborhood ?? '—'),
                _line('Type', _propertyType(review.propertyType)),
                _line('Loyer mensuel', review.monthlyRent == null ? '—' : review.monthlyRent!.toStringAsFixed(2) + ' ' + (review.currency ?? '')),
                _line('Chambres', review.bedrooms?.toString() ?? '—'),
                _line('Publication', review.listingStatus ?? '—'),
                _line('Disponibilité', review.availabilityStatus ?? '—'),
                _line('Propriétaire', review.ownerName ?? '—'),
                _line('Identifiant propriétaire', review.ownerId?.toString() ?? '—'),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: () => Navigator.of(context).pushNamed(
                      AppRoutes.adminListingDetail,
                      arguments: {'listingId': review.listingId},
                    ),
                    icon: const Icon(Icons.open_in_new),
                    label: const Text('Ouvrir la fiche administrative du logement'),
                  ),
                ),
              ]),
              const SizedBox(height: 12),
              _images(review.images),
              const SizedBox(height: 12),
              _response(review.ownerResponse),
              const SizedBox(height: 12),
              _reports(review.reports),
              const SizedBox(height: 12),
              _history(provider.history),
              const SizedBox(height: 18),
              _moderationActions(review, provider),
            ],
          ),
        );
      }),
    );
  }

  Widget _reviewHeader(AdminListingReviewModel review) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(child: Text('Avis #' + review.id.toString(), style: Theme.of(context).textTheme.titleLarge)),
            _status(review.publicationStatus),
          ]),
          const SizedBox(height: 8),
          Text('Note globale : ' + review.rating.toString() + '/5', style: const TextStyle(fontWeight: FontWeight.w700)),
          if ((review.title ?? '').isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(review.title!, style: Theme.of(context).textTheme.titleMedium),
          ],
          const SizedBox(height: 8),
          Text(review.content, style: Theme.of(context).textTheme.bodyLarge),
          const SizedBox(height: 8),
          Text('Publié le ' + _date(review.createdAt)),
          const SizedBox(height: 8),
          Text('Signalements : ' + review.reportsCount.toString() + ' • En cours : ' + review.openReportsCount.toString()),
          if (review.publicationStatus == 'hidden')
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Text('Cet avis est conservé en base mais n’est plus visible publiquement.'),
            ),
        ]),
      ),
    );
  }

  Widget _section(String title, List<Widget> children) => Card(
    child: Padding(
      padding: const EdgeInsets.all(14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title, style: Theme.of(context).textTheme.titleMedium),
        const Divider(),
        ...children,
      ]),
    ),
  );

  Widget _line(String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      SizedBox(width: 145, child: Text(label, style: const TextStyle(fontWeight: FontWeight.w600))),
      Expanded(child: Text(value)),
    ]),
  );

  Widget _images(List<AdminReviewImage> images) => _section('Photos jointes', [
    if (images.isEmpty) const Text('Aucune photo jointe à cet avis.'),
    if (images.isNotEmpty)
      SizedBox(
        height: 124,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          itemCount: images.length,
          separatorBuilder: (_, __) => const SizedBox(width: 10),
          itemBuilder: (context, index) {
            final image = images[index];
            return GestureDetector(
              onTap: image.available && image.url != null ? () => _showImage(image) : null,
              child: Container(
                width: 150,
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(12),
                ),
                clipBehavior: Clip.antiAlias,
                child: image.available && image.url != null
                    ? Image.network(image.url!, fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => const Center(child: Text('Image inaccessible')))
                    : const Center(child: Text('Média indisponible')),
              ),
            );
          },
        ),
      ),
  ]);

  void _showImage(AdminReviewImage image) {
    showDialog<void>(
      context: context,
      builder: (context) => Dialog(
        child: InteractiveViewer(
          child: Image.network(image.url!, fit: BoxFit.contain,
            errorBuilder: (_, __, ___) => const Padding(
              padding: EdgeInsets.all(24), child: Text('Cette image ne peut pas être chargée.'),
            ),
          ),
        ),
      ),
    );
  }

  Widget _response(AdminOwnerReply? response) => _section('Réponse du propriétaire', [
    if (response == null) const Text('Aucune réponse du propriétaire pour cet avis.'),
    if (response != null) ...[
      Text(response.content),
      const SizedBox(height: 6),
      Text('Réponse de ' + (response.ownerName ?? 'Propriétaire')),
      Text('Créée le ' + _date(response.createdAt)),
      if (response.updatedAt != null && response.updatedAt != response.createdAt)
        Text('Modifiée le ' + _date(response.updatedAt)),
      if (response.revisions.isNotEmpty)
        ExpansionTile(
          tilePadding: EdgeInsets.zero,
          title: Text('Versions précédentes (${response.revisions.length})'),
          children: response.revisions.map((revision) => ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(revision.ownerName ?? 'Propriétaire'),
            subtitle: Text(revision.content),
            trailing: Text(_date(revision.createdAt), style: Theme.of(context).textTheme.labelSmall),
          )).toList(),
        ),
    ],
  ]);

  Widget _reports(List<AdminListingReviewReportModel> reports) => _section('Signalements associés', [
    if (reports.isEmpty) const Text('Aucun signalement enregistré pour cet avis.'),
    ...reports.map((report) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text(_reasonLabel(report.reason), style: const TextStyle(fontWeight: FontWeight.w600))),
          _status(report.status),
        ]),
        if ((report.details ?? '').isNotEmpty) Text(report.details!),
        Text('Signalé par ' + (report.reporterName ?? 'Utilisateur') + ' • ' + _date(report.createdAt)),
        if ((report.adminNote ?? '').isNotEmpty) Text('Note de résolution : ' + report.adminNote!),
        const Divider(),
      ]),
    )),
  ]);

  Widget _history(List<AdminListingReviewHistoryModel> events) => _section('Historique de modération', [
    if (events.isEmpty) const Text('Aucun événement de modération enregistré.'),
    ...events.map((event) => ListTile(
      contentPadding: EdgeInsets.zero,
      leading: const Icon(Icons.history),
      title: Text(_actionLabel(event.action)),
      subtitle: Text(
        (event.oldStatus ?? '—') + ' → ' + (event.newStatus ?? '—') +
        '\n' + (event.adminNote ?? event.reasonCode ?? 'Événement enregistré'),
      ),
      trailing: Text(_date(event.createdAt), style: Theme.of(context).textTheme.labelSmall),
    )),
  ]);

  Widget _moderationActions(AdminListingReviewModel review, AdminListingReviewProvider provider) {
    final canModerate = _can('admin.listing_reviews.moderate') || _can('moderate-review');
    final canHide = canModerate && (_can('admin.listing_reviews.hide') || _can('moderate-review'));
    final canRestore = canModerate && (_can('admin.listing_reviews.restore') || _can('moderate-review'));
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Décision administrative', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 10),
          Wrap(spacing: 8, runSpacing: 8, children: [
            if (review.publicationStatus == 'published' && canHide)
              FilledButton.tonal(
                onPressed: provider.actionLoading ? null : () => _moderate(review, 'hide'),
                child: const Text('Masquer l’avis'),
              ),
            if (review.publicationStatus == 'hidden' && canRestore)
              FilledButton(
                onPressed: provider.actionLoading ? null : () => _moderate(review, 'restore'),
                child: const Text('Rétablir l’avis'),
              ),
            if (review.publicationStatus == 'published' && review.openReportsCount > 0 && canModerate)
              OutlinedButton(
                onPressed: provider.actionLoading ? null : () => _moderate(review, 'keep_published'),
                child: const Text('Maintenir la publication'),
              ),
          ]),
          if (!canModerate && !canHide && !canRestore)
            const Text('Votre profil ne possède pas les permissions de modération nécessaires.'),
        ]),
      ),
    );
  }

  Future<void> _moderate(AdminListingReviewModel review, String action) async {
    final result = await _moderationDialog(action);
    if (result == null || !mounted) return;
    final ok = await context.read<AdminListingReviewProvider>().moderate(
      review.id, action: action, reasonCode: result['reason_code']!,
      adminNote: result['admin_note']!,
    );
    if (ok) {
      await context.read<AdminListingReviewProvider>().loadReviews();
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(ok ? 'Décision enregistrée et historique actualisé.' :
        context.read<AdminListingReviewProvider>().error ?? 'La décision a échoué.'),
    ));
  }

  Future<Map<String, String>?> _moderationDialog(String action) async {
    String reason = action == 'keep_published' ? 'no_policy_violation' :
      action == 'restore' ? 'previous_decision_reversed' : 'insulting_content';
    final note = TextEditingController();
    final labels = {
      'fake_review': 'Avis inventé', 'insulting_content': 'Propos insultants',
      'harassment': 'Harcèlement ou menaces', 'personal_information': 'Données personnelles',
      'irrelevant_content': 'Contenu hors sujet', 'misleading_information': 'Informations trompeuses',
      'spam': 'Spam', 'discriminatory_content': 'Propos discriminatoires',
      'no_policy_violation': 'Aucune violation constatée',
      'previous_decision_reversed': 'Décision précédente annulée', 'other': 'Autre motif',
    };
    final result = await showDialog<Map<String, String>>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(builder: (context, setStateDialog) => AlertDialog(
        title: Text(action == 'hide' ? 'Confirmer le masquage' :
          action == 'restore' ? 'Confirmer le rétablissement' : 'Maintenir la publication'),
        content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
          DropdownButtonFormField<String>(
            initialValue: reason,
            decoration: const InputDecoration(labelText: 'Motif'),
            items: labels.entries.map((e) => DropdownMenuItem(value: e.key, child: Text(e.value))).toList(),
            onChanged: (value) => setStateDialog(() => reason = value ?? reason),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: note, minLines: 3, maxLines: 5,
            decoration: const InputDecoration(
              labelText: 'Justification administrative obligatoire',
              hintText: 'Expliquez les éléments vérifiés et la règle appliquée.',
              border: OutlineInputBorder(),
            ),
          ),
        ])),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Annuler')),
          FilledButton(
            onPressed: () {
              if (note.text.trim().length < 5) return;
              Navigator.pop(dialogContext, {'reason_code': reason, 'admin_note': note.text.trim()});
            },
            child: const Text('Confirmer la décision'),
          ),
        ],
      )),
    );
    note.dispose();
    return result;
  }

  bool _can(String permission) {
    final user = context.read<AuthProvider>().user;
    return user?.isAdmin == true || (user?.permissions.contains(permission) ?? false);
  }

  Widget _status(String status) {
    final label = switch (status) {
      'published' => 'Publié', 'hidden' => 'Masqué', 'pending' => 'En attente',
      'open' => 'Nouveau', 'under_review' => 'En examen', 'resolved' => 'Résolu',
      'dismissed' => 'Rejeté', 'escalated' => 'Escaladé', _ => status,
    };
    return Chip(label: Text(label, style: const TextStyle(fontSize: 10)), visualDensity: VisualDensity.compact);
  }

  String _date(DateTime? value) => value == null ? 'Date inconnue' : value.toLocal().toString().substring(0, 16);
  String _propertyType(String? value) => switch (value) {
    'apartment' => 'Appartement', 'house' => 'Maison', 'studio' => 'Studio',
    'villa' => 'Villa', _ => value ?? 'Non précisé',
  };
  String _reasonLabel(String value) => switch (value) {
    'fake_review' => 'Avis inventé', 'insulting_content' => 'Propos insultants',
    'harassment' => 'Harcèlement ou menaces', 'personal_information' => 'Données personnelles',
    'irrelevant_content' || 'unrelated_content' => 'Contenu hors sujet',
    'misleading_information' || 'fraudulent_content' => 'Informations trompeuses',
    'spam' => 'Spam', 'discriminatory_content' => 'Propos discriminatoires', _ => value,
  };
  String _actionLabel(String action) => switch (action) {
    'published' => 'Avis publié', 'report_submitted' => 'Signalement reçu',
    'hide' => 'Avis masqué', 'restore' => 'Avis rétabli',
    'keep_published' => 'Publication maintenue',
    'dismiss_report' => 'Signalement rejeté',
    'start_report_review' => 'Examen commencé',
    'escalate_report' => 'Signalement escaladé',
    'report_closed_by_review_decision' => 'Signalement clôturé après décision',
    _ => action,
  };
}
