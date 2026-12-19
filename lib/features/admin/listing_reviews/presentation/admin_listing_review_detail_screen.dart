import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../routes/app_routes.dart';
import '../domain/admin_listing_review.dart';
import 'admin_listing_review_provider.dart';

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
      if (mounted) {
        context.read<AdminListingReviewProvider>().loadDetail(widget.reviewId);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Avis #${widget.reviewId}')),
      body: Consumer<AdminListingReviewProvider>(
        builder: (context, provider, _) {
          if (provider.loading && provider.selectedReview == null) {
            return const Center(child: CircularProgressIndicator());
          }
          final review = provider.selectedReview;
          if (provider.error != null && review == null) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(provider.error!, textAlign: TextAlign.center),
                  TextButton(
                    onPressed: () => provider.loadDetail(widget.reviewId),
                    child: const Text('Réessayer'),
                  ),
                ],
              ),
            );
          }
          if (review == null) return const Center(child: Text('Avis introuvable.'));
          return RefreshIndicator(
            onRefresh: () => provider.loadDetail(widget.reviewId),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _reviewCard(review),
                const SizedBox(height: 12),
                _personCard('Locataire auteur', review.tenant),
                _personCard('Propriétaire au moment de l’avis', review.owner),
                _listingCard(review),
                _imagesCard(review),
                _responseCard(review),
                _reportsCard(review),
                _historyCard(provider.history),
                if (provider.error != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Text(provider.error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _reviewCard(AdminListingReview review) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text('Avis #${review.id}', style: Theme.of(context).textTheme.titleLarge),
                const Spacer(),
                Chip(label: Text(review.status)),
              ],
            ),
            Text('Note : ${review.rating}/5'),
            if (review.createdAt != null)
              Text('Publié le ${review.createdAt!.toLocal()}'),
            const SizedBox(height: 12),
            Text(review.content),
            const SizedBox(height: 12),
            Text('${review.reportsCount} signalement(s), dont ${review.openReportsCount} actif(s)'),
            const Divider(height: 24),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (review.status == 'published')
                  FilledButton.tonal(
                    onPressed: () => _moderate(review, 'hide'),
                    child: const Text('Masquer'),
                  ),
                if (review.status == 'hidden')
                  FilledButton.tonal(
                    onPressed: () => _moderate(review, 'restore'),
                    child: const Text('Rétablir'),
                  ),
                if (review.status == 'published')
                  OutlinedButton(
                    onPressed: () => _moderate(review, 'keep_published'),
                    child: const Text('Maintenir publié'),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _personCard(String title, Map<String, dynamic>? person) {
    if (person == null) return const SizedBox.shrink();
    return Card(
      child: ListTile(
        title: Text(title),
        subtitle: Text(
          '${person['name'] ?? 'Non disponible'} • compte #${person['id'] ?? '—'}'
          '${person['account_status'] == null ? '' : ' • ${person['account_status']}'}',
        ),
      ),
    );
  }

  Widget _listingCard(AdminListingReview review) {
    final listing = review.listing;
    if (listing == null) return const SizedBox.shrink();
    return Card(
      child: ListTile(
        title: const Text('Logement concerné'),
        subtitle: Text(
          '${listing['title'] ?? 'Logement #${review.listingId}'}\n'
          '${listing['neighborhood'] ?? 'Quartier non précisé'} • '
          '${listing['property_type'] ?? 'Type non précisé'}\n'
          '${listing['monthly_rent'] ?? '—'} ${listing['currency'] ?? ''} • '
          '${listing['bedrooms'] ?? '—'} chambre(s)',
        ),
        isThreeLine: true,
        trailing: const Icon(Icons.open_in_new),
        onTap: () {
          Navigator.pushNamed(
            context,
            AppRoutes.adminListingDetail,
            arguments: {'listingId': review.listingId},
          );
        },
      ),
    );
  }

  Widget _imagesCard(AdminListingReview review) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Photos jointes (${review.images.length})', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 10),
            if (review.images.isEmpty)
              const Text('Aucune photo jointe à cet avis.')
            else
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: review.images.map((image) {
                  final url = image['url']?.toString();
                  return SizedBox(
                    width: 112,
                    height: 112,
                    child: url == null || image['available'] != true
                        ? const ColoredBox(
                            color: Color(0xFFE5E7EB),
                            child: Center(child: Icon(Icons.broken_image_outlined)),
                          )
                        : GestureDetector(
                            onTap: () => showDialog<void>(
                              context: context,
                              builder: (_) => Dialog(
                                child: InteractiveViewer(
                                  child: Image.network(
                                    url,
                                    fit: BoxFit.contain,
                                    errorBuilder: (_, __, ___) => const Padding(
                                      padding: EdgeInsets.all(32),
                                      child: Text('Image indisponible'),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            child: Image.network(
                              url,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => const ColoredBox(
                                color: Color(0xFFE5E7EB),
                                child: Center(child: Icon(Icons.broken_image_outlined)),
                              ),
                            ),
                          ),
                  );
                }).toList(),
              ),
          ],
        ),
      ),
    );
  }

  Widget _responseCard(AdminListingReview review) {
    final response = review.ownerResponse;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Réponse du propriétaire', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            if (response == null)
              const Text('Aucune réponse enregistrée.')
            else ...[
              Text(response['owner_name']?.toString() ?? 'Propriétaire'),
              const SizedBox(height: 6),
              Text(response['content']?.toString() ?? ''),
              Text('Modifiée le : ${response['updated_at'] ?? response['created_at'] ?? '—'}'),
              if (response['revisions'] is List)
                Text('${(response['revisions'] as List).length} ancienne(s) version(s) conservée(s)'),
            ],
          ],
        ),
      ),
    );
  }

  Widget _reportsCard(AdminListingReview review) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Signalements associés (${review.reports.length})', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            if (review.reports.isEmpty)
              const Text('Aucun signalement. Cet avis reste consultable dans la supervision générale.')
            else
              ...review.reports.map((report) => ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text('${report['reason'] ?? 'Autre'} • ${report['status'] ?? '—'}'),
                    subtitle: Text(report['details']?.toString() ?? 'Aucune description'),
                  )),
          ],
        ),
      ),
    );
  }

  Widget _historyCard(List<Map<String, dynamic>> history) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Historique de modération', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            if (history.isEmpty)
              const Text('Aucune décision administrative enregistrée.')
            else
              ...history.map((event) => ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.history),
                    title: Text(event['action']?.toString() ?? 'Événement'),
                    subtitle: Text(
                      '${event['old_status'] ?? '—'} → ${event['new_status'] ?? '—'}\n'
                      '${event['actor']?['name'] ?? 'Agent'} • ${event['created_at'] ?? ''}\n'
                      '${event['reason_code'] ?? ''} • ${event['admin_note'] ?? ''}',
                    ),
                    isThreeLine: true,
                  )),
          ],
        ),
      ),
    );
  }

  Future<void> _moderate(AdminListingReview review, String action) async {
    final note = TextEditingController();
    var reason = action == 'keep_published'
        ? 'no_policy_violation'
        : action == 'restore'
            ? 'previous_decision_reversed'
            : 'other';
    final confirmed = await showDialog<(String, String)>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setStateDialog) => AlertDialog(
          title: Text(action == 'hide'
              ? 'Masquer cet avis ?'
              : action == 'restore'
                  ? 'Rétablir cet avis ?'
                  : 'Maintenir cet avis publié ?'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                value: reason,
                decoration: const InputDecoration(labelText: 'Motif'),
                items: const [
                  DropdownMenuItem(value: 'fake_review', child: Text('Avis inventé')),
                  DropdownMenuItem(value: 'insulting_content', child: Text('Propos insultants')),
                  DropdownMenuItem(value: 'harassment', child: Text('Harcèlement')),
                  DropdownMenuItem(value: 'personal_information', child: Text('Données personnelles')),
                  DropdownMenuItem(value: 'irrelevant_content', child: Text('Hors sujet')),
                  DropdownMenuItem(value: 'misleading_information', child: Text('Information trompeuse')),
                  DropdownMenuItem(value: 'spam', child: Text('Spam')),
                  DropdownMenuItem(value: 'discriminatory_content', child: Text('Discrimination')),
                  DropdownMenuItem(value: 'no_policy_violation', child: Text('Aucune violation')),
                  DropdownMenuItem(value: 'previous_decision_reversed', child: Text('Décision précédente annulée')),
                  DropdownMenuItem(value: 'other', child: Text('Autre')),
                ],
                onChanged: (value) => setStateDialog(() => reason = value ?? 'other'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: note,
                minLines: 3,
                maxLines: 5,
                decoration: const InputDecoration(
                  labelText: 'Justification administrative obligatoire',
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
              onPressed: () {
                if (note.text.trim().length >= 5) {
                  Navigator.pop(dialogContext, (reason, note.text.trim()));
                }
              },
              child: const Text('Confirmer la décision'),
            ),
          ],
        ),
      ),
    );
    note.dispose();
    if (confirmed == null || !mounted) return;
    final provider = context.read<AdminListingReviewProvider>();
    final ok = await provider.moderate(
      reviewId: review.id,
      action: action,
      reasonCode: confirmed.$1,
      adminNote: confirmed.$2,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(ok ? 'Décision enregistrée.' : provider.error ?? 'Décision refusée.')),
    );
  }
}
