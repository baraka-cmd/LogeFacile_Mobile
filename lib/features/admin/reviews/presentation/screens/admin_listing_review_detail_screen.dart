import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../../core/constants/app_colors.dart';
import '../../../../../routes/app_routes.dart';
import '../../../../shared/auth/presentation/providers/auth_provider.dart';
import '../../../presentation/widgets/admin_scaffold.dart';
import '../providers/admin_listing_review_provider.dart';
import '../../data/models/admin_listing_review_model.dart';

class AdminListingReviewDetailScreen extends StatefulWidget {
  const AdminListingReviewDetailScreen({super.key, required this.reviewId});
  final int reviewId;

  @override
  State<AdminListingReviewDetailScreen> createState() =>
      _AdminListingReviewDetailScreenState();
}

class _AdminListingReviewDetailScreenState
    extends State<AdminListingReviewDetailScreen> {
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
      child: Consumer<AdminListingReviewProvider>(
        builder: (context, provider, _) {
          if (provider.loading && provider.selectedReview == null) {
            return const Center(child: CircularProgressIndicator());
          }
          if (provider.error != null && provider.selectedReview == null) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(provider.error!, textAlign: TextAlign.center),
                    const SizedBox(height: 12),
                    OutlinedButton(
                      onPressed: () => provider.loadDetail(widget.reviewId),
                      child: const Text('Réessayer'),
                    ),
                  ],
                ),
              ),
            );
          }
          final review = provider.selectedReview;
          if (review == null) {
            return const Center(child: Text('Avis introuvable.'));
          }
          return RefreshIndicator(
            onRefresh: () async => provider.loadDetail(widget.reviewId),
            child: ListView(
              key: const ValueKey('admin-review-detail-scroll'),
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              children: [
                _reviewHeader(review),
                const SizedBox(height: 12),
                _section('Locataire auteur', [
                  _line('Nom', review.tenantName ?? 'Non disponible'),
                  _line(
                    'Identifiant du compte',
                    review.tenantId?.toString() ?? '—',
                  ),
                  _line('État du compte', review.tenantAccountStatus ?? '—'),
                  _line(
                    'Compte créé le',
                    review.tenantCreatedAt == null
                        ? '—'
                        : _date(review.tenantCreatedAt!),
                  ),
                ]),
                const SizedBox(height: 12),
                _section('Logement évalué', [
                  _line(
                    'Annonce',
                    review.listingTitle ??
                        'Logement #' + review.listingId.toString(),
                  ),
                  _line('Identifiant', review.listingId.toString()),
                  _line('Quartier', review.neighborhood ?? '—'),
                  _line('Type', _propertyType(review.propertyType)),
                  _line(
                    'Loyer mensuel',
                    review.monthlyRent == null
                        ? '—'
                        : review.monthlyRent!.toStringAsFixed(2) +
                              ' ' +
                              (review.currency ?? ''),
                  ),
                  _line('Chambres', review.bedrooms?.toString() ?? '—'),
                  _line('Publication', review.listingStatus ?? '—'),
                  _line('Disponibilité', review.availabilityStatus ?? '—'),
                  _line('Propriétaire', review.ownerName ?? '—'),
                  _line(
                    'Identifiant propriétaire',
                    review.ownerId?.toString() ?? '—',
                  ),
                  _line(
                    'État du compte propriétaire',
                    review.ownerAccountStatus ?? '—',
                  ),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      onPressed: () => Navigator.of(context).pushNamed(
                        AppRoutes.adminListingDetail,
                        arguments: {'listingId': review.listingId},
                      ),
                      icon: const Icon(Icons.open_in_new),
                      label: const Text(
                        'Ouvrir la fiche administrative du logement',
                      ),
                    ),
                  ),
                ]),
                const SizedBox(height: 12),
                _images(review.images, review.mediaAccessAllowed),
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
        },
      ),
    );
  }

  Widget _reviewHeader(AdminListingReviewModel review) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
        boxShadow: AppColors.softShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: AppColors.accentSoft,
                  borderRadius: BorderRadius.circular(13),
                ),
                child: const Icon(
                  Icons.rate_review_outlined,
                  color: AppColors.black,
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Avis #${review.id}',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Publié le ${_date(review.createdAt)}',
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              _status(review.publicationStatus),
            ],
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: AppColors.accentSoft,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.star_rounded,
                      size: 18,
                      color: AppColors.accentPressed,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      '${review.rating}/5',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
              _metricPill(
                Icons.flag_outlined,
                '${review.reportsCount} signalement${review.reportsCount == 1 ? '' : 's'}',
                review.reportsCount > 0
                    ? AppColors.danger
                    : AppColors.textMuted,
              ),
              _metricPill(
                Icons.pending_actions_outlined,
                '${review.openReportsCount} en cours',
                review.openReportsCount > 0
                    ? AppColors.accentPressed
                    : AppColors.textMuted,
              ),
            ],
          ),
          if ((review.title ?? '').isNotEmpty) ...[
            const SizedBox(height: 16),
            Text(
              review.title!,
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
          ],
          const SizedBox(height: 12),
          Text(
            review.content,
            style: Theme.of(
              context,
            ).textTheme.bodyLarge?.copyWith(height: 1.55),
          ),
          if (review.publicationStatus == 'hidden') ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(11),
              decoration: BoxDecoration(
                color: AppColors.surfaceMuted,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.visibility_off_outlined, size: 17),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Cet avis est conservé en base mais n’est plus visible publiquement.',
                      style: TextStyle(fontSize: 12, height: 1.4),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _section(String title, List<Widget> children) => Container(
    padding: const EdgeInsets.all(15),
    decoration: BoxDecoration(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: AppColors.border),
      boxShadow: AppColors.softShadow,
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: AppColors.accentSoft,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(_sectionIcon(title), size: 17),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: Text(
                title,
                style: Theme.of(
                  context,
                ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        const Divider(height: 1),
        const SizedBox(height: 7),
        ...children,
      ],
    ),
  );

  IconData _sectionIcon(String title) => switch (title) {
    'Locataire auteur' => Icons.person_outline_rounded,
    'Logement évalué' => Icons.apartment_outlined,
    'Photos jointes' => Icons.photo_library_outlined,
    'Réponse du propriétaire' => Icons.reply_rounded,
    'Signalements associés' => Icons.flag_outlined,
    'Historique de modération' => Icons.history_rounded,
    _ => Icons.info_outline_rounded,
  };

  Widget _metricPill(IconData icon, String label, Color color) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.1),
      borderRadius: BorderRadius.circular(12),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: color),
        const SizedBox(width: 5),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: color,
            fontSize: 10,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    ),
  );

  Widget _line(String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 7),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 138,
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
          ),
        ),
      ],
    ),
  );

  Widget _images(
    List<AdminReviewImage> images,
    bool mediaAccessAllowed,
  ) => _section('Photos jointes', [
    if (!mediaAccessAllowed)
      const Text(
        'Accès aux photos réservé aux agents disposant de la permission dédiée.',
      ),
    if (mediaAccessAllowed && images.isEmpty)
      const Text('Aucune photo jointe à cet avis.'),
    if (mediaAccessAllowed && images.isNotEmpty)
      SizedBox(
        height: 124,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          itemCount: images.length,
          separatorBuilder: (_, __) => const SizedBox(width: 10),
          itemBuilder: (context, index) {
            final image = images[index];
            return Material(
              color: AppColors.surfaceMuted,
              borderRadius: BorderRadius.circular(14),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: image.available && image.url != null
                    ? () => _showImage(image)
                    : null,
                child: Container(
                  width: 150,
                  decoration: BoxDecoration(
                    border: Border.all(color: AppColors.border),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: image.available && image.url != null
                      ? Image.network(
                          image.url!,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => const Center(
                            child: Text(
                              'Image inaccessible',
                              style: TextStyle(fontSize: 11),
                            ),
                          ),
                        )
                      : const Center(
                          child: Text(
                            'Média indisponible',
                            style: TextStyle(fontSize: 11),
                          ),
                        ),
                ),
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
          child: Image.network(
            image.url!,
            fit: BoxFit.contain,
            errorBuilder: (_, __, ___) => const Padding(
              padding: EdgeInsets.all(24),
              child: Text('Cette image ne peut pas être chargée.'),
            ),
          ),
        ),
      ),
    );
  }

  Widget _response(AdminOwnerReply? response) =>
      _section('Réponse du propriétaire', [
        if (response == null)
          const Text('Aucune réponse du propriétaire pour cet avis.'),
        if (response != null) ...[
          Text(response.content),
          const SizedBox(height: 6),
          Text('Réponse de ' + (response.ownerName ?? 'Propriétaire')),
          Text('Créée le ' + _date(response.createdAt)),
          if (response.updatedAt != null &&
              response.updatedAt != response.createdAt)
            Text('Modifiée le ' + _date(response.updatedAt)),
        ],
      ]);

  Widget _reports(List<AdminListingReviewReportModel> reports) =>
      _section('Signalements associés', [
        if (reports.isEmpty)
          const Text('Aucun signalement enregistré pour cet avis.'),
        ...reports.map(
          (report) => Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        _reasonLabel(report.reason),
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                    _status(report.status),
                  ],
                ),
                if ((report.details ?? '').isNotEmpty) Text(report.details!),
                Text(
                  'Signalé par ' +
                      (report.reporterName ?? 'Utilisateur') +
                      ' • ' +
                      _date(report.createdAt),
                ),
                if ((report.adminNote ?? '').isNotEmpty)
                  Text('Note de résolution : ' + report.adminNote!),
                const Divider(),
              ],
            ),
          ),
        ),
      ]);

  Widget _history(
    List<AdminListingReviewHistoryModel> events,
  ) => _section('Historique de modération', [
    if (context.read<AdminListingReviewProvider>().historyError != null)
      Text(
        'Historique indisponible : ${context.read<AdminListingReviewProvider>().historyError}',
      ),
    if (events.isEmpty &&
        context.read<AdminListingReviewProvider>().historyError == null)
      const Text('Aucun événement de modération enregistré.'),
    ...events.map(
      (event) => Container(
        margin: const EdgeInsets.only(bottom: 9),
        padding: const EdgeInsets.all(11),
        decoration: BoxDecoration(
          color: AppColors.surfaceMuted,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 30,
              height: 30,
              decoration: const BoxDecoration(
                color: AppColors.white,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.history_rounded, size: 16),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _actionLabel(event.action),
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${event.oldStatus ?? '—'} → ${event.newStatus ?? '—'}',
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    event.adminNote ??
                        event.reasonCode ??
                        'Événement enregistré',
                    style: const TextStyle(fontSize: 11, height: 1.35),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    '${event.actorName ?? 'Agent administratif'} • ${_date(event.createdAt)}',
                    style: const TextStyle(
                      fontSize: 10,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  ]);

  Widget _moderationActions(
    AdminListingReviewModel review,
    AdminListingReviewProvider provider,
  ) {
    final canModerate =
        _can('admin.listing_reviews.moderate') || _can('moderate-review');
    final canHide =
        canModerate &&
        (_can('admin.listing_reviews.hide') || _can('moderate-review'));
    final canRestore =
        canModerate &&
        (_can('admin.listing_reviews.restore') || _can('moderate-review'));
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
        boxShadow: AppColors.softShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.gavel_rounded, size: 19),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Décision administrative',
                  style: Theme.of(
                    context,
                  ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          const Text(
            'Toute décision nécessite un motif et une justification.',
            style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 13),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (review.publicationStatus == 'published' && canHide)
                FilledButton.tonalIcon(
                  onPressed: provider.actionLoading
                      ? null
                      : () => _moderate(review, 'hide'),
                  icon: const Icon(Icons.visibility_off_outlined, size: 17),
                  label: const Text('Masquer l’avis'),
                ),
              if (review.publicationStatus == 'hidden' && canRestore)
                FilledButton.icon(
                  onPressed: provider.actionLoading
                      ? null
                      : () => _moderate(review, 'restore'),
                  icon: const Icon(Icons.visibility_outlined, size: 17),
                  label: const Text('Rétablir l’avis'),
                ),
              if (review.publicationStatus == 'published' && canModerate)
                OutlinedButton.icon(
                  onPressed: provider.actionLoading
                      ? null
                      : () => _moderate(review, 'keep_published'),
                  icon: const Icon(Icons.verified_outlined, size: 17),
                  label: const Text('Maintenir la publication'),
                ),
            ],
          ),
          if (!canModerate && !canHide && !canRestore)
            const Padding(
              padding: EdgeInsets.only(top: 10),
              child: Text(
                'Votre profil ne possède pas les permissions de modération nécessaires.',
                style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _moderate(AdminListingReviewModel review, String action) async {
    final result = await _moderationDialog(action);
    if (result == null || !mounted) return;
    final ok = await context.read<AdminListingReviewProvider>().moderate(
      review.id,
      action: action,
      reasonCode: result['reason_code']!,
      adminNote: result['admin_note']!,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? 'Décision enregistrée et historique actualisé.'
              : context.read<AdminListingReviewProvider>().error ??
                    'La décision a échoué.',
        ),
      ),
    );
  }

  Future<Map<String, String>?> _moderationDialog(String action) async {
    String reason = action == 'keep_published'
        ? 'no_policy_violation'
        : action == 'restore'
        ? 'previous_decision_reversed'
        : 'insulting_content';
    final note = TextEditingController();
    final labels = {
      'fake_review': 'Avis inventé',
      'insulting_content': 'Propos insultants',
      'harassment': 'Harcèlement ou menaces',
      'personal_information': 'Données personnelles',
      'irrelevant_content': 'Contenu hors sujet',
      'misleading_information': 'Informations trompeuses',
      'spam': 'Spam',
      'discriminatory_content': 'Propos discriminatoires',
      'no_policy_violation': 'Aucune violation constatée',
      'previous_decision_reversed': 'Décision précédente annulée',
      'other': 'Autre motif',
    };
    final result = await showDialog<Map<String, String>>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setStateDialog) => AlertDialog(
          title: Text(
            action == 'hide'
                ? 'Confirmer le masquage'
                : action == 'restore'
                ? 'Confirmer le rétablissement'
                : 'Maintenir la publication',
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: reason,
                  decoration: const InputDecoration(labelText: 'Motif'),
                  items: labels.entries
                      .map(
                        (e) => DropdownMenuItem(
                          value: e.key,
                          child: Text(e.value),
                        ),
                      )
                      .toList(),
                  onChanged: (value) =>
                      setStateDialog(() => reason = value ?? reason),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: note,
                  minLines: 3,
                  maxLines: 5,
                  decoration: const InputDecoration(
                    labelText: 'Justification administrative obligatoire',
                    hintText:
                        'Expliquez les éléments vérifiés et la règle appliquée.',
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
                if (note.text.trim().length < 5) return;
                Navigator.pop(dialogContext, {
                  'reason_code': reason,
                  'admin_note': note.text.trim(),
                });
              },
              child: const Text('Confirmer la décision'),
            ),
          ],
        ),
      ),
    );
    note.dispose();
    return result;
  }

  bool _can(String permission) {
    final user = context.read<AuthProvider>().user;
    return user?.isAdmin == true ||
        (user?.permissions.contains(permission) ?? false);
  }

  Widget _status(String status) {
    final label = switch (status) {
      'published' => 'Publié',
      'hidden' => 'Masqué',
      'pending' => 'En attente',
      'open' => 'Nouveau',
      'under_review' => 'En examen',
      'resolved' => 'Résolu',
      'dismissed' => 'Rejeté',
      'escalated' => 'Escaladé',
      _ => status,
    };
    final color = switch (status) {
      'published' || 'resolved' => const Color(0xFF167D54),
      'open' || 'pending' || 'under_review' => AppColors.accentPressed,
      'hidden' || 'dismissed' => AppColors.textSecondary,
      'escalated' => AppColors.danger,
      _ => AppColors.textMuted,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.11),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  String _date(DateTime? value) => value == null
      ? 'Date inconnue'
      : value.toLocal().toString().substring(0, 16);
  String _propertyType(String? value) => switch (value) {
    'apartment' => 'Appartement',
    'house' => 'Maison',
    'studio' => 'Studio',
    'villa' => 'Villa',
    _ => value ?? 'Non précisé',
  };
  String _reasonLabel(String value) => switch (value) {
    'fake_review' => 'Avis inventé',
    'insulting_content' => 'Propos insultants',
    'harassment' => 'Harcèlement ou menaces',
    'personal_information' => 'Données personnelles',
    'irrelevant_content' || 'unrelated_content' => 'Contenu hors sujet',
    'misleading_information' ||
    'fraudulent_content' => 'Informations trompeuses',
    'spam' => 'Spam',
    'discriminatory_content' => 'Propos discriminatoires',
    _ => value,
  };
  String _actionLabel(String action) => switch (action) {
    'published' => 'Avis publié',
    'report_submitted' => 'Signalement reçu',
    'hide' => 'Avis masqué',
    'restore' => 'Avis rétabli',
    'keep_published' => 'Publication maintenue',
    'dismiss_report' => 'Signalement rejeté',
    'start_report_review' => 'Examen commencé',
    'escalate_report' => 'Signalement escaladé',
    'report_closed_by_review_decision' => 'Signalement clôturé après décision',
    _ => action,
  };
}
