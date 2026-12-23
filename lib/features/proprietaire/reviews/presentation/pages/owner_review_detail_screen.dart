// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../../core/constants/app_colors.dart';
import '../../../../shared/reviews/domain/entities/listing_review.dart';
import '../providers/owner_reviews_provider.dart';

class OwnerReviewDetailScreen extends StatefulWidget {
  const OwnerReviewDetailScreen({super.key, required this.reviewId});
  final int reviewId;

  @override
  State<OwnerReviewDetailScreen> createState() =>
      _OwnerReviewDetailScreenState();
}

class _OwnerReviewDetailScreenState extends State<OwnerReviewDetailScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<OwnerReviewsProvider>().loadDetail(widget.reviewId);
      }
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.background,
    appBar: AppBar(
      title: const Text('Détail de l’avis'),
      backgroundColor: AppColors.background,
      foregroundColor: AppColors.textPrimary,
      elevation: 0,
    ),
    body: Consumer<OwnerReviewsProvider>(
      builder: (context, provider, _) {
        if (provider.detailLoading) {
          return const Center(child: CircularProgressIndicator());
        }
        final review = provider.selectedReview;
        if (review == null) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(provider.detailError ?? 'Avis introuvable.'),
                TextButton(
                  onPressed: () => provider.loadDetail(widget.reviewId),
                  child: const Text('Réessayer'),
                ),
              ],
            ),
          );
        }
        return RefreshIndicator(
          onRefresh: () => provider.loadDetail(widget.reviewId),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
            children: [
              _panel([
                Row(
                  children: [
                    Expanded(
                      child: _sectionTitle(
                        'Avis reçu',
                        'Publié${review.createdAt == null ? '' : ' le ${_date(review.createdAt!)}'}',
                      ),
                    ),
                    _statusBadge(review.status),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Text(
                      review.rating.toStringAsFixed(1),
                      style: const TextStyle(
                        fontSize: 34,
                        height: 1,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Icon(
                      Icons.star_rounded,
                      size: 25,
                      color: AppColors.accent,
                    ),
                    const SizedBox(width: 5),
                    Expanded(
                      child: Text(
                        'sur 5 · Avis #${review.id}',
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
              ]),
              const SizedBox(height: 12),
              _panel([
                _sectionTitle('Logement concerné', 'Annonce évaluée'),
                const SizedBox(height: 12),
                if (review.listingPhotoUrl?.isNotEmpty == true)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: Image.network(
                      review.listingPhotoUrl!,
                      height: 170,
                      width: double.infinity,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => _listingImagePlaceholder(),
                    ),
                  )
                else
                  _listingImagePlaceholder(),
                const SizedBox(height: 12),
                Text(
                  review.listingTitle ?? 'Logement',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (review.listingNeighborhood?.isNotEmpty == true) ...[
                  const SizedBox(height: 4),
                  _detailLine(
                    Icons.location_on_outlined,
                    review.listingNeighborhood!,
                  ),
                ],
                if (review.bedrooms != null || review.monthlyRent != null) ...[
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 14,
                    runSpacing: 8,
                    children: [
                      if (review.bedrooms != null)
                        _detailLine(
                          Icons.bed_outlined,
                          '${review.bedrooms} chambre(s)',
                        ),
                      if (review.monthlyRent != null)
                        _detailLine(
                          Icons.payments_outlined,
                          '${review.monthlyRent!.toStringAsFixed(0)} ${review.currency ?? 'USD'} / mois',
                        ),
                    ],
                  ),
                ],
              ]),
              const SizedBox(height: 12),
              _panel([
                Row(
                  children: [
                    const Icon(
                      Icons.verified_outlined,
                      color: AppColors.success,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _sectionTitle(
                        'Visite vérifiée',
                        'Cet avis est lié à une visite terminée.',
                      ),
                    ),
                  ],
                ),
                if (review.visitReference != null) ...[
                  const SizedBox(height: 12),
                  _detailLine(
                    Icons.confirmation_number_outlined,
                    'Référence : ${review.visitReference}',
                  ),
                ],
                if (review.visitScheduledAt != null) ...[
                  const SizedBox(height: 7),
                  _detailLine(
                    Icons.calendar_month_outlined,
                    'Rendez-vous : ${_date(review.visitScheduledAt!)}',
                  ),
                ],
                if (review.visitCompletedAt != null) ...[
                  const SizedBox(height: 7),
                  _detailLine(
                    Icons.task_alt_outlined,
                    'Visite terminée : ${_date(review.visitCompletedAt!)}',
                  ),
                ],
              ]),
              const SizedBox(height: 12),
              _panel([
                _sectionTitle('Locataire', 'Auteur de l’avis'),
                const SizedBox(height: 12),
                Row(
                  children: [
                    CircleAvatar(
                      radius: 23,
                      backgroundColor: AppColors.accentSoft,
                      backgroundImage: review.avatarUrl?.isNotEmpty == true
                          ? NetworkImage(review.avatarUrl!)
                          : null,
                      child: review.avatarUrl?.isNotEmpty == true
                          ? null
                          : Text(
                              _initials(review.tenantName),
                              style: const TextStyle(
                                color: AppColors.textPrimary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                    ),
                    const SizedBox(width: 11),
                    Expanded(
                      child: Text(
                        review.tenantName,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ]),
              const SizedBox(height: 12),
              _panel([
                _sectionTitle(
                  'Commentaire',
                  review.title?.isNotEmpty == true
                      ? 'Retour partagé après la visite'
                      : 'Retour partagé par le locataire',
                ),
                if (review.title?.isNotEmpty == true) ...[
                  const SizedBox(height: 12),
                  Text(
                    review.title!,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
                const SizedBox(height: 8),
                Text(
                  review.content,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 14,
                    height: 1.55,
                  ),
                ),
              ]),
              const SizedBox(height: 12),
              if (_criteria(review).isNotEmpty)
                _panel([
                  _sectionTitle(
                    'Évaluation détaillée',
                    'Notes complémentaires du locataire',
                  ),
                  const SizedBox(height: 8),
                  ..._criteria(review).map(
                    (entry) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 7),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              entry.$1,
                              style: const TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 13,
                              ),
                            ),
                          ),
                          const Icon(
                            Icons.star_rounded,
                            color: AppColors.accent,
                            size: 17,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '${entry.$2}/5',
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ],
                      ),
                    ),
                  ),
                ]),
              if (review.images.isNotEmpty) ...[
                const SizedBox(height: 12),
                _panel([
                  _sectionTitle(
                    'Photos jointes',
                    '${review.images.length} photo(s) partagée(s)',
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 104,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: review.images.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 9),
                      itemBuilder: (context, index) => GestureDetector(
                        onTap: () => showDialog<void>(
                          context: context,
                          builder: (_) => Dialog(
                            backgroundColor: Colors.black,
                            child: InteractiveViewer(
                              child: Image.network(review.images[index]),
                            ),
                          ),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(11),
                          child: Image.network(
                            review.images[index],
                            width: 104,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => Container(
                              width: 104,
                              color: AppColors.surfaceMuted,
                              child: const Icon(Icons.broken_image_outlined),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ]),
              ],
              const SizedBox(height: 12),
              _panel([
                _sectionTitle(
                  'Votre réponse',
                  'La réponse sera visible publiquement.',
                ),
                const SizedBox(height: 10),
                if (review.response != null)
                  Text(
                    review.response!,
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      height: 1.5,
                    ),
                  )
                else
                  const Text(
                    'Vous n’avez pas encore répondu à cet avis.',
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 13,
                    ),
                  ),
                if (review.responseCreatedAt != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    'Publiée le ${_date(review.responseCreatedAt!)}',
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
                if (review.responseUpdatedAt != null &&
                    review.responseUpdatedAt != review.responseCreatedAt) ...[
                  const SizedBox(height: 4),
                  Text(
                    'Modifiée le ${_date(review.responseUpdatedAt!)}',
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed:
                        review.status == 'published' && !provider.responding
                        ? () => _respond(provider, review)
                        : null,
                    icon: const Icon(Icons.reply_rounded),
                    label: Text(
                      review.response == null
                          ? 'Répondre à cet avis'
                          : 'Modifier ma réponse',
                    ),
                  ),
                ),
              ]),
              if (review.status == 'published') ...[
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: provider.reporting
                      ? null
                      : () => _report(provider, review),
                  icon: const Icon(Icons.flag_outlined),
                  label: const Text('Signaler cet avis à la plateforme'),
                ),
              ],
            ],
          ),
        );
      },
    ),
  );

  Widget _panel(List<Widget> children) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: AppColors.borderColor),
      boxShadow: AppColors.softShadow,
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: children,
    ),
  );

  Widget _sectionTitle(String title, String subtitle) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        title,
        style: const TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w700,
          color: AppColors.textPrimary,
        ),
      ),
      const SizedBox(height: 2),
      Text(
        subtitle,
        style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
      ),
    ],
  );

  Widget _statusBadge(String status) {
    final published = status == 'published';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: published ? AppColors.accentSoft : AppColors.surfaceMuted,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        published ? 'Publié' : status,
        style: const TextStyle(
          color: AppColors.textPrimary,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  Widget _detailLine(IconData icon, String text) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, size: 16, color: AppColors.textSecondary),
      const SizedBox(width: 6),
      Flexible(
        child: Text(
          text,
          style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
        ),
      ),
    ],
  );

  Widget _listingImagePlaceholder() => Container(
    height: 150,
    width: double.infinity,
    decoration: BoxDecoration(
      color: AppColors.accentSoft,
      borderRadius: BorderRadius.circular(14),
    ),
    child: const Icon(
      Icons.home_work_outlined,
      size: 36,
      color: AppColors.accent,
    ),
  );

  List<(String, int)> _criteria(ListingReviewEntry review) => [
    if (review.conditionRating != null)
      ('État du logement', review.conditionRating!),
    if (review.listingAccuracyRating != null)
      ('Conformité à l’annonce', review.listingAccuracyRating!),
    if (review.locationRating != null) ('Emplacement', review.locationRating!),
    if (review.ownerBehaviorRating != null)
      ('Accueil du propriétaire', review.ownerBehaviorRating!),
    if (review.valueRating != null)
      ('Rapport qualité-prix', review.valueRating!),
  ];

  Future<void> _respond(
    OwnerReviewsProvider provider,
    ListingReviewEntry review,
  ) async {
    final controller = TextEditingController(text: review.response ?? '');
    final content = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(
          review.response == null
              ? 'Répondre à cet avis'
              : 'Modifier la réponse',
        ),
        content: TextField(
          controller: controller,
          minLines: 3,
          maxLines: 6,
          maxLength: 2000,
          decoration: const InputDecoration(
            border: OutlineInputBorder(),
            hintText: 'Votre réponse sera publique.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.pop(dialogContext, controller.text.trim()),
            child: const Text('Publier'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (content == null || content.length < 3) return;
    final ok = await provider.respond(review.id, content);
    if (ok) await provider.loadDetail(review.id);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? 'Réponse enregistrée.'
              : provider.responseError ?? 'Échec de la réponse.',
        ),
      ),
    );
  }

  Future<void> _report(
    OwnerReviewsProvider provider,
    ListingReviewEntry review,
  ) async {
    const reasons = <String, String>{
      'insulting_content': 'Contenu insultant ou injurieux',
      'personal_information': 'Informations personnelles publiées',
      'unrelated_content': 'Contenu sans rapport avec le logement',
      'harassment': 'Harcèlement',
      'fraudulent_content': 'Contenu manifestement frauduleux',
      'other': 'Autre motif',
    };
    String reason = 'unrelated_content';
    final details = TextEditingController();
    final choice = await showDialog<(String, String?)>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Signaler cet avis'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                initialValue: reason,
                isExpanded: true,
                items: reasons.entries
                    .map(
                      (entry) => DropdownMenuItem(
                        value: entry.key,
                        child: Text(entry.value),
                      ),
                    )
                    .toList(),
                onChanged: (value) {
                  if (value != null) setState(() => reason = value);
                },
                decoration: const InputDecoration(labelText: 'Motif'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: details,
                minLines: 2,
                maxLines: 4,
                maxLength: 1500,
                decoration: const InputDecoration(
                  labelText: 'Précisions facultatives',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Annuler'),
            ),
            FilledButton(
              onPressed: () =>
                  Navigator.pop(dialogContext, (reason, details.text.trim())),
              child: const Text('Envoyer'),
            ),
          ],
        ),
      ),
    );
    details.dispose();
    if (choice == null) return;
    final ok = await provider.reportReview(
      review.id,
      reason: choice.$1,
      details: choice.$2,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? 'Signalement transmis. L’avis reste visible pendant son examen.'
              : provider.detailError ?? 'Échec du signalement.',
        ),
      ),
    );
  }

  String _date(DateTime value) =>
      '${value.day.toString().padLeft(2, '0')}/${value.month.toString().padLeft(2, '0')}/${value.year}';
  String _initials(String value) => value
      .trim()
      .split(RegExp(r'\s+'))
      .take(2)
      .map((part) => part.isEmpty ? '' : part[0])
      .join()
      .toUpperCase();
}
