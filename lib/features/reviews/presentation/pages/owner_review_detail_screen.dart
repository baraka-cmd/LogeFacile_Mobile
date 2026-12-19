// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/constants/app_colors.dart';
import '../../domain/entities/listing_review.dart';
import '../providers/owner_reviews_provider.dart';

class OwnerReviewDetailScreen extends StatefulWidget {
  const OwnerReviewDetailScreen({super.key, required this.reviewId});
  final int reviewId;

  @override
  State<OwnerReviewDetailScreen> createState() => _OwnerReviewDetailScreenState();
}

class _OwnerReviewDetailScreenState extends State<OwnerReviewDetailScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<OwnerReviewsProvider>().loadDetail(widget.reviewId);
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.background,
    appBar: AppBar(title: const Text('Détail de l’avis')),
    body: Consumer<OwnerReviewsProvider>(
      builder: (context, provider, _) {
        if (provider.detailLoading) return const Center(child: CircularProgressIndicator());
        final review = provider.selectedReview;
        if (review == null) {
          return Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(provider.detailError ?? 'Avis introuvable.'),
            TextButton(onPressed: () => provider.loadDetail(widget.reviewId), child: const Text('Réessayer')),
          ]));
        }
        return RefreshIndicator(
          onRefresh: () => provider.loadDetail(widget.reviewId),
          child: ListView(padding: const EdgeInsets.all(16), children: [
            _panel([
              Text('Avis #${review.id} · ${review.status}', style: const TextStyle(fontWeight: FontWeight.bold)),
              Text('${review.rating}/5 ★', style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
            ]),
            const SizedBox(height: 12),
            _panel([
              const Text('Logement concerné', style: TextStyle(fontWeight: FontWeight.bold)),
              if (review.listingPhotoUrl?.isNotEmpty == true)
                ClipRRect(borderRadius: BorderRadius.circular(10), child: Image.network(review.listingPhotoUrl!, height: 150, width: double.infinity, fit: BoxFit.cover)),
              Text(review.listingTitle ?? 'Logement'),
              Text(review.listingNeighborhood ?? ''),
              if (review.bedrooms != null) Text('${review.bedrooms} chambre(s)'),
              if (review.monthlyRent != null) Text('${review.monthlyRent!.toStringAsFixed(0)} ${review.currency ?? 'USD'} / mois'),
            ]),
            const SizedBox(height: 12),
            _panel([
              const Text('Vérification de la visite', style: TextStyle(fontWeight: FontWeight.bold)),
              const Text('✓ Visite vérifiée', style: TextStyle(color: AppColors.success)),
              if (review.visitReference != null) Text('Référence : ${review.visitReference}'),
              if (review.visitScheduledAt != null) Text('Rendez-vous : ${_date(review.visitScheduledAt!)}'),
              if (review.visitCompletedAt != null) Text('Visite terminée : ${_date(review.visitCompletedAt!)}'),
              if (review.createdAt != null) Text('Avis publié : ${_date(review.createdAt!)}'),
            ]),
            const SizedBox(height: 12),
            _panel([
              const Text('Locataire', style: TextStyle(fontWeight: FontWeight.bold)),
              Row(children: [
                CircleAvatar(backgroundImage: review.avatarUrl?.isNotEmpty == true ? NetworkImage(review.avatarUrl!) : null, child: review.avatarUrl?.isNotEmpty == true ? null : Text(_initials(review.tenantName))),
                const SizedBox(width: 10),
                Text(review.tenantName),
              ]),
            ]),
            const SizedBox(height: 12),
            _panel([
              const Text('Commentaire complet', style: TextStyle(fontWeight: FontWeight.bold)),
              if (review.title?.isNotEmpty == true) Text(review.title!, style: const TextStyle(fontWeight: FontWeight.w600)),
              Text(review.content),
            ]),
            const SizedBox(height: 12),
            if (_criteria(review).isNotEmpty) _panel([
              const Text('Évaluation détaillée du logement', style: TextStyle(fontWeight: FontWeight.bold)),
              ..._criteria(review).map((entry) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: Row(children: [Expanded(child: Text(entry.$1)), Text('${entry.$2}/5 ★')]),
              )),
            ]),
            if (review.images.isNotEmpty) ...[
              const SizedBox(height: 12),
              _panel([
                Text('Photos jointes · ${review.images.length}', style: const TextStyle(fontWeight: FontWeight.bold)),
                SizedBox(height: 110, child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: review.images.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (context, index) => GestureDetector(
                    onTap: () => showDialog<void>(context: context, builder: (_) => Dialog(child: InteractiveViewer(child: Image.network(review.images[index])))),
                    child: ClipRRect(borderRadius: BorderRadius.circular(8), child: Image.network(review.images[index], width: 110, fit: BoxFit.cover)),
                  ),
                )),
              ]),
            ],
            const SizedBox(height: 12),
            _panel([
              const Text('Réponse publique du propriétaire', style: TextStyle(fontWeight: FontWeight.bold)),
              Text(review.response ?? 'Vous n’avez pas encore répondu à cet avis.'),
              if (review.responseCreatedAt != null) Text('Publiée le ${_date(review.responseCreatedAt!)}'),
              if (review.responseUpdatedAt != null && review.responseUpdatedAt != review.responseCreatedAt) Text('Modifiée le ${_date(review.responseUpdatedAt!)}'),
              FilledButton.icon(
                onPressed: review.status == 'published' && !provider.responding ? () => _respond(provider, review) : null,
                icon: const Icon(Icons.reply),
                label: Text(review.response == null ? 'Répondre' : 'Modifier ma réponse'),
              ),
            ]),
            if (review.status == 'published') ...[
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: provider.reporting ? null : () => _report(provider, review),
                icon: const Icon(Icons.flag_outlined),
                label: const Text('Signaler cet avis à la plateforme'),
              ),
            ],
          ]),
        );
      },
    ),
  );

  Widget _panel(List<Widget> children) => Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        for (var i = 0; i < children.length; i++) ...[
          if (i > 0) const SizedBox(height: 8),
          children[i],
        ],
      ]),
    ),
  );

  List<(String, int)> _criteria(ListingReviewEntry review) => [
    if (review.conditionRating != null) ('État du logement', review.conditionRating!),
    if (review.listingAccuracyRating != null) ('Conformité à l’annonce', review.listingAccuracyRating!),
    if (review.locationRating != null) ('Emplacement', review.locationRating!),
    if (review.ownerBehaviorRating != null) ('Accueil du propriétaire', review.ownerBehaviorRating!),
    if (review.valueRating != null) ('Rapport qualité-prix', review.valueRating!),
  ];

  Future<void> _respond(OwnerReviewsProvider provider, ListingReviewEntry review) async {
    final controller = TextEditingController(text: review.response ?? '');
    final content = await showDialog<String>(context: context, builder: (dialogContext) => AlertDialog(
      title: Text(review.response == null ? 'Répondre à cet avis' : 'Modifier la réponse'),
      content: TextField(controller: controller, minLines: 3, maxLines: 6, maxLength: 2000, decoration: const InputDecoration(border: OutlineInputBorder(), hintText: 'Votre réponse sera publique.')),
      actions: [
        TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Annuler')),
        FilledButton(onPressed: () => Navigator.pop(dialogContext, controller.text.trim()), child: const Text('Publier')),
      ],
    ));
    controller.dispose();
    if (content == null || content.length < 3) return;
    final ok = await provider.respond(review.id, content);
    if (ok) await provider.loadDetail(review.id);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(ok ? 'Réponse enregistrée.' : provider.responseError ?? 'Échec de la réponse.')));
  }

  Future<void> _report(OwnerReviewsProvider provider, ListingReviewEntry review) async {
    const reasons = <String, String>{
      'fake_review': 'Avis inventé ou expérience inexistante',
      'insulting_content': 'Propos insultants ou humiliants',
      'harassment': 'Harcèlement ou menaces',
      'personal_information': 'Données personnelles publiées',
      'irrelevant_content': 'Contenu sans rapport avec le logement',
      'misleading_information': 'Informations manifestement trompeuses',
      'spam': 'Publicité ou contenu répétitif',
      'discriminatory_content': 'Propos discriminatoires',
      'other': 'Autre motif',
    };
    String reason = 'other';
    final details = TextEditingController();
    final choice = await showDialog<(String, String?)>(context: context, builder: (dialogContext) => StatefulBuilder(
      builder: (context, setState) => AlertDialog(
        title: const Text('Signaler cet avis'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          DropdownButtonFormField<String>(
            initialValue: reason,
            isExpanded: true,
            items: reasons.entries.map((entry) => DropdownMenuItem(value: entry.key, child: Text(entry.value))).toList(),
            onChanged: (value) { if (value != null) setState(() => reason = value); },
            decoration: const InputDecoration(labelText: 'Motif'),
          ),
          const SizedBox(height: 12),
          TextField(controller: details, minLines: 2, maxLines: 4, maxLength: 1500, decoration: const InputDecoration(labelText: 'Précisions facultatives', border: OutlineInputBorder())),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Annuler')),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, (reason, details.text.trim())), child: const Text('Envoyer')),
        ],
      ),
    ));
    details.dispose();
    if (choice == null) return;
    final ok = await provider.reportReview(review.id, reason: choice.$1, details: choice.$2);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(ok ? 'Signalement transmis. L’avis reste visible pendant son examen.' : provider.detailError ?? 'Échec du signalement.')));
  }

  String _date(DateTime value) => '${value.day.toString().padLeft(2, '0')}/${value.month.toString().padLeft(2, '0')}/${value.year}';
  String _initials(String value) => value.trim().split(RegExp(r'\s+')).take(2).map((part) => part.isEmpty ? '' : part[0]).join().toUpperCase();
}
