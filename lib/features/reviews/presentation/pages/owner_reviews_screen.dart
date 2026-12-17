// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../routes/app_routes.dart';
import '../../../../shared/widgets/navigation/logefacile_drawer.dart';
import '../../../../shared/widgets/navigation/logefacile_bottom_navigation.dart';
import '../../domain/entities/listing_review.dart';
import '../providers/owner_reviews_provider.dart';
import '../widgets/listing_review_card.dart';

class OwnerReviewsScreen extends StatefulWidget {
  const OwnerReviewsScreen({super.key, this.listingId});

  final int? listingId;

  @override
  State<OwnerReviewsScreen> createState() => _OwnerReviewsScreenState();
}

class _OwnerReviewsScreenState extends State<OwnerReviewsScreen> {
  final _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_loadMore);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<OwnerReviewsProvider>().load(listingId: widget.listingId);
      }
    });
  }

  void _loadMore() {
    if (_scrollController.hasClients &&
        _scrollController.position.extentAfter < 250) {
      final provider = context.read<OwnerReviewsProvider>();
      provider.loadMore();
      if (widget.listingId == null) provider.loadMoreListings();
    }
  }

  @override
  void dispose() {
    _scrollController
      ..removeListener(_loadMore)
      ..dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    drawer: widget.listingId == null ? const LogeFacileDrawer() : null,
    bottomNavigationBar: widget.listingId == null
        ? const LogeFacileBottomNavigation()
        : null,
    backgroundColor: Theme.of(context).colorScheme.surface,
    appBar: AppBar(
      title: Text(
        widget.listingId == null ? 'Avis de mes logements' : 'Avis du logement',
      ),
      backgroundColor: Theme.of(context).colorScheme.surface,
      foregroundColor: Theme.of(context).colorScheme.onSurface,
      elevation: 0,
      leading: widget.listingId == null
          ? null
          : IconButton(
              icon: const Icon(Icons.arrow_back),
              onPressed: () => Navigator.of(context).pop(),
            ),
    ),
    body: Consumer<OwnerReviewsProvider>(
      builder: (context, provider, _) {
        if (provider.loading &&
            provider.summary == null &&
            provider.listings.isEmpty) {
          return const Center(child: CircularProgressIndicator());
        }
        if (provider.error != null &&
            provider.summary == null &&
            provider.listings.isEmpty) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(provider.error!),
                TextButton(
                  onPressed: () => provider.load(listingId: widget.listingId),
                  child: const Text('Réessayer'),
                ),
              ],
            ),
          );
        }
        return RefreshIndicator(
          onRefresh: () => provider.load(listingId: widget.listingId),
          child: ListView(
            controller: _scrollController,
            padding: const EdgeInsets.all(16),
            children: [
              if (widget.listingId == null) ...[
                _overview(provider.summary),
                const SizedBox(height: 10),
                _ratingDistribution(provider.summary?.ratingDistribution ?? const {}),
                const SizedBox(height: 22),
                Text(
                  'Avis par logement',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 10),
                if (provider.listings.isEmpty)
                  const _EmptyReviews(
                    message: 'Vos logements et leurs avis apparaîtront ici.',
                  )
                else
                  ...provider.listings.map(
                    (item) => _ListingReviewTile(
                      summary: item,
                      onTap: () => Navigator.of(context).pushNamed(
                        AppRoutes.ownerReviews,
                        arguments: {'listing_id': item.listing.id},
                      ),
                    ),
                  ),
                if (provider.loadingMoreListings)
                  const Center(child: CircularProgressIndicator()),
                const SizedBox(height: 18),
                Text('Derniers avis reçus', style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 10),
                TextField(
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.search),
                    hintText: 'Rechercher un avis, un logement ou un locataire',
                    border: OutlineInputBorder(),
                  ),
                  onChanged: provider.setSearch,
                ),
                const SizedBox(height: 8),
                _filters(provider),
                const SizedBox(height: 8),
                if (provider.reviews.isEmpty)
                  const _EmptyReviews(message: 'Aucun avis ne correspond à votre recherche.')
                else
                  ...provider.reviews.map((review) => _OwnerReviewCard(
                    review: review,
                    responding: provider.responding,
                    onRespond: () => _respond(context, provider, review),
                    onTap: () => Navigator.of(context).pushNamed(
                      AppRoutes.ownerReviewDetail,
                      arguments: {'review_id': review.id},
                    ),
                  )),
                if (provider.loadingMore)
                  const Center(child: CircularProgressIndicator()),
              ] else ...[
                _selectedListingSummary(provider),
                const SizedBox(height: 16),
                TextField(
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.search),
                    hintText: 'Rechercher un avis, un logement ou un locataire',
                    border: OutlineInputBorder(),
                  ),
                  onChanged: (value) => provider.setFilters(search: value),
                ),
                const SizedBox(height: 10),
                _filters(provider),
                const SizedBox(height: 8),
                if (provider.reviews.isEmpty)
                  const _EmptyReviews(
                    message:
                        'Aucun avis n’a encore été publié pour ce logement.',
                  )
                else
                  ...provider.reviews.map(
                    (review) => _OwnerReviewCard(
                      review: review,
                      responding: provider.responding,
                      onRespond: () => _respond(context, provider, review),
                      onTap: () => Navigator.of(context).pushNamed(
                        AppRoutes.ownerReviewDetail,
                        arguments: {'review_id': review.id},
                      ),
                    ),
                  ),
                if (provider.loadingMore)
                  const Center(child: CircularProgressIndicator()),
                if (!provider.loadingMore &&
                    provider.error != null &&
                    provider.reviews.isNotEmpty)
                  Center(
                    child: TextButton.icon(
                      onPressed: provider.loadMore,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Réessayer le chargement'),
                    ),
                  ),
              ],
            ],
          ),
        );
      },
    ),
  );

  Widget _overview(OwnerReviewSummary? summary) {
    final value = summary ?? const OwnerReviewSummary();
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.primary.withValues(alpha: .08),
        border: Border.all(color: Theme.of(context).colorScheme.primary.withValues(alpha: .25)),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Column(
            children: [
              Text(
                value.publishedReviews == 0 ? '—' : value.averageRating.toStringAsFixed(1),
                style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const Text('/5 · moyenne'),
            ],
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _Metric(label: 'Avis reçus', value: value.totalReviews),
                _Metric(label: 'Publiés', value: value.publishedReviews),
                _Metric(label: 'Sans réponse', value: value.unansweredReviews),
                _Metric(label: 'Négatifs', value: value.negativeReviews),
                _Metric(label: 'À examiner', value: value.pendingReviews),
                _Metric(label: 'Logements évalués', value: value.evaluatedListings),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _ratingDistribution(Map<int, int> distribution) {
    final total = distribution.values.fold<int>(0, (sum, count) => sum + count);
    if (total == 0) {
      return const Card(
        child: Padding(
          padding: EdgeInsets.all(14),
          child: Text('Aucune note disponible pour le moment.'),
        ),
      );
    }
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Répartition des notes', style: TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            for (var rating = 5; rating >= 1; rating--)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Row(
                  children: [
                    SizedBox(width: 34, child: Text('$rating ★')),
                    Expanded(
                      child: LinearProgressIndicator(
                        value: (distribution[rating] ?? 0) / total,
                        minHeight: 7,
                        borderRadius: BorderRadius.circular(8),
                        color: Theme.of(context).colorScheme.primary,
                        backgroundColor: Theme.of(context).colorScheme.outlineVariant.withValues(alpha: .35),
                      ),
                    ),
                    const SizedBox(width: 8),
                    SizedBox(width: 24, child: Text('${distribution[rating] ?? 0}', textAlign: TextAlign.end)),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _selectedListingSummary(OwnerReviewsProvider provider) {
    final selected = provider.listings
        .where((entry) => entry.listing.id == widget.listingId)
        .firstOrNull;
    if (selected == null) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _ListingReviewTile(summary: selected, onTap: () {}),
        _ratingDistribution(selected.ratingDistribution),
      ],
    );
  }

  Widget _filters(OwnerReviewsProvider provider) => Wrap(
    spacing: 8,
    children: [
      FilterChip(
        label: const Text('1–2 étoiles'),
        selected: provider.minRatingFilter == 1 && provider.maxRatingFilter == 2,
        onSelected: (selected) => provider.setFilters(
          minRating: selected ? 1 : null,
          maxRating: selected ? 2 : null,
          resetRatingRange: !selected,
        ),
      ),
      FilterChip(
        label: const Text('4–5 étoiles'),
        selected: provider.minRatingFilter == 4 && provider.maxRatingFilter == 5,
        onSelected: (selected) => provider.setFilters(
          minRating: selected ? 4 : null,
          maxRating: selected ? 5 : null,
          resetRatingRange: !selected,
        ),
      ),
      DropdownButton<int?>(
        value: provider.ratingFilter,
        hint: const Text('Toutes les notes'),
        items: [
          const DropdownMenuItem<int?>(
            value: null,
            child: Text('Toutes les notes'),
          ),
          ...List.generate(
            5,
            (index) => DropdownMenuItem<int?>(
              value: 5 - index,
              child: Text('${5 - index} étoiles'),
            ),
          ),
        ],
        onChanged: (rating) => provider.setFilters(
          rating: rating,
          resetRating: rating == null,
        ),
      ),
      FilterChip(
        label: const Text('Avec réponse'),
        selected: provider.hasResponseFilter == true,
        onSelected: (selected) => provider.setFilters(
          hasResponse: selected ? true : null,
          resetHasResponse: !selected,
        ),
      ),
      FilterChip(
        label: const Text('Sans réponse'),
        selected: provider.hasResponseFilter == false,
        onSelected: (selected) =>
            provider.setFilters(
              hasResponse: selected ? false : null,
              resetHasResponse: !selected,
            ),
      ),
      FilterChip(
        label: const Text('Avec photos'),
        selected: provider.withPhotosFilter,
        onSelected: (selected) => provider.setFilters(withPhotos: selected),
      ),
    ],
  );

  Future<void> _respond(
    BuildContext context,
    OwnerReviewsProvider provider,
    ListingReviewEntry review,
  ) async {
    final controller = TextEditingController(text: review.response ?? '');
    final content = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(
          review.response == null ? 'Répondre à l’avis' : 'Modifier la réponse',
        ),
        content: TextField(
          controller: controller,
          minLines: 3,
          maxLines: 6,
          maxLength: 2000,
          decoration: const InputDecoration(
            hintText: 'Votre réponse sera visible publiquement.',
            border: OutlineInputBorder(),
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
    final success = await provider.respond(review.id, content);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          success
              ? 'Réponse publiée.'
              : provider.responseError ?? 'Impossible de publier la réponse.',
        ),
      ),
    );
  }
}

class _ListingReviewTile extends StatelessWidget {
  const _ListingReviewTile({required this.summary, required this.onTap});

  final OwnerListingReviewSummary summary;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Card(
    margin: const EdgeInsets.only(bottom: 10),
    child: ListTile(
      onTap: onTap,
      leading: CircleAvatar(
        backgroundColor: Theme.of(context).colorScheme.surfaceContainerHigh,
        backgroundImage: summary.listing.photoUrl?.isNotEmpty == true
            ? NetworkImage(summary.listing.photoUrl!)
            : null,
        child: summary.listing.photoUrl?.isNotEmpty == true
            ? null
            : const Icon(Icons.home_work_outlined, color: Theme.of(context).colorScheme.primary),
      ),
      title: Text(
        summary.listing.title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),
      subtitle: Text(
        '${summary.listing.neighborhood} · ${summary.listing.bedrooms} chambres · ${summary.listing.monthlyRent.toStringAsFixed(0)} ${summary.listing.currency}/mois\n${summary.reviewsCount} avis · ${summary.unansweredReviewsCount} sans réponse',
      ),
      trailing: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.star, color: Theme.of(context).colorScheme.primary, size: 18),
          Text(summary.reviewsCount == 0 ? '—' : summary.averageRating.toStringAsFixed(1)),
        ],
      ),
    ),
  );
}

class _Metric extends StatelessWidget {
  const _Metric({required this.label, required this.value});

  final String label;
  final int value;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(10),
    ),
    child: Column(
      children: [
        Text('$value', style: const TextStyle(fontWeight: FontWeight.bold)),
        Text(label, style: const TextStyle(fontSize: 10)),
      ],
    ),
  );
}

class _EmptyReviews extends StatelessWidget {
  const _EmptyReviews({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(32),
    child: Center(child: Text(message, textAlign: TextAlign.center)),
  );
}

class _OwnerReviewCard extends StatelessWidget {
  const _OwnerReviewCard({
    required this.review,
    required this.responding,
    required this.onRespond,
    required this.onTap,
  });

  final ListingReviewEntry review;
  final bool responding;
  final VoidCallback onRespond;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (review.listingTitle != null)
        Padding(
          padding: const EdgeInsets.only(bottom: 6, left: 4),
          child: Text(
            '${review.listingTitle} · ${review.listingNeighborhood ?? ''}',
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              color: Theme.of(context).colorScheme.primary,
            ),
          ),
        ),
      InkWell(onTap: onTap, child: ListingReviewCard(review: review)),
      if (review.status != 'published')
        const Padding(
          padding: EdgeInsets.only(left: 4, bottom: 6),
          child: Text(
            'Cet avis n’est pas visible publiquement et ne peut pas recevoir de réponse.',
            style: TextStyle(
              fontSize: 11,
              color: Theme.of(context).colorScheme.primary,
            ),
          ),
        ),
      Align(
        alignment: Alignment.centerRight,
        child: OutlinedButton.icon(
          onPressed: responding || review.status != 'published'
              ? null
              : onRespond,
          icon: const Icon(Icons.reply_outlined, size: 18),
          label: Text(
            review.status != 'published'
                ? 'Réponse indisponible'
                : review.response == null
                    ? 'Répondre'
                    : 'Modifier la réponse',
          ),
        ),
      ),
      const SizedBox(height: 8),
    ],
  );
}
