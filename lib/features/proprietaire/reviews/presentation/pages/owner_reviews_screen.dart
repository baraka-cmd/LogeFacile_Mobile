// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../../core/constants/app_colors.dart';
import '../../../../../routes/app_routes.dart';
import '../../../../../shared/widgets/navigation/logefacile_drawer.dart';
import '../../../../../shared/widgets/navigation/logefacile_app_bar.dart';
import '../../../../../shared/widgets/navigation/logefacile_bottom_navigation.dart';
import '../../../../shared/reviews/domain/entities/listing_review.dart';
import '../providers/owner_reviews_provider.dart';
import '../../../../shared/reviews/presentation/widgets/listing_review_card.dart';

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
    backgroundColor: Theme.of(context).scaffoldBackgroundColor,
    appBar: widget.listingId == null
        ? const LogeFacileAppBar(title: 'Avis de mes logements')
        : AppBar(
            title: const Text('Avis du logement'),
            backgroundColor: Theme.of(context).colorScheme.surface,
            foregroundColor: Theme.of(context).colorScheme.onSurface,
            elevation: 0,
            leading: IconButton(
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
                const SizedBox(height: 16),
                _ratingDistribution(
                  provider.summary?.ratingDistribution ?? const {},
                ),
                const SizedBox(height: 24),
                _sectionHeading(
                  context,
                  title: 'Avis par logement',
                  subtitle: 'Suivez la satisfaction logement par logement.',
                ),
                const SizedBox(height: 12),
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
                const SizedBox(height: 16),
                _sectionHeading(
                  context,
                  title: 'Derniers avis reçus',
                  subtitle: 'Recherchez un commentaire et répondez facilement.',
                ),
                const SizedBox(height: 12),
                TextField(
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.search),
                    hintText: 'Rechercher un avis, un logement ou un locataire',
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.all(Radius.circular(14)),
                      borderSide: BorderSide(color: AppColors.borderColor),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.all(Radius.circular(14)),
                      borderSide: BorderSide(color: AppColors.borderColor),
                    ),
                    contentPadding: EdgeInsets.symmetric(vertical: 15),
                  ),
                  onChanged: provider.setSearch,
                ),
                const SizedBox(height: 10),
                _filters(provider),
                const SizedBox(height: 12),
                if (provider.reviews.isEmpty)
                  const _EmptyReviews(
                    message: 'Aucun avis ne correspond à votre recherche.',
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
              ] else ...[
                _selectedListingSummary(provider),
                const SizedBox(height: 16),
                TextField(
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.search),
                    hintText: 'Rechercher un avis, un logement ou un locataire',
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.all(Radius.circular(14)),
                      borderSide: BorderSide(color: AppColors.borderColor),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.all(Radius.circular(14)),
                      borderSide: BorderSide(color: AppColors.borderColor),
                    ),
                    contentPadding: EdgeInsets.symmetric(vertical: 15),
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
        color: Colors.white,
        border: Border.all(color: AppColors.borderColor),
        borderRadius: BorderRadius.circular(22),
        boxShadow: AppColors.softShadow,
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final rating = Container(
            width: 92,
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
            decoration: BoxDecoration(
              color: AppColors.accentSoft,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              children: [
                const Icon(
                  Icons.star_rounded,
                  color: AppColors.accent,
                  size: 25,
                ),
                const SizedBox(height: 5),
                Text(
                  value.publishedReviews == 0
                      ? '—'
                      : value.averageRating.toStringAsFixed(1),
                  style: const TextStyle(
                    fontSize: 27,
                    height: 1.1,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 3),
                const Text(
                  'NOTE MOYENNE',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 9,
                    letterSpacing: .5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          );
          final heading = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Votre réputation',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 3),
              Text(
                '${value.publishedReviews} avis publiés sur ${value.totalReviews} reçus',
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 11,
                ),
              ),
            ],
          );
          Widget metrics(double width) {
            final metricWidth = (width - 8) / 2;
            return Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                SizedBox(
                  width: metricWidth,
                  child: _Metric(
                    label: 'Sans réponse',
                    value: value.unansweredReviews,
                    icon: Icons.reply_outlined,
                  ),
                ),
                SizedBox(
                  width: metricWidth,
                  child: _Metric(
                    label: 'Négatifs',
                    value: value.negativeReviews,
                    icon: Icons.trending_down_rounded,
                  ),
                ),
                SizedBox(
                  width: metricWidth,
                  child: _Metric(
                    label: 'À examiner',
                    value: value.pendingReviews,
                    icon: Icons.pending_outlined,
                  ),
                ),
                SizedBox(
                  width: metricWidth,
                  child: _Metric(
                    label: 'Logements notés',
                    value: value.evaluatedListings,
                    icon: Icons.home_work_outlined,
                  ),
                ),
              ],
            );
          }

          if (constraints.maxWidth < 390) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    rating,
                    const SizedBox(width: 14),
                    Expanded(child: heading),
                  ],
                ),
                const SizedBox(height: 12),
                metrics(constraints.maxWidth),
              ],
            );
          }

          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              rating,
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    heading,
                    const SizedBox(height: 12),
                    metrics(constraints.maxWidth - 106),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _sectionHeading(
    BuildContext context, {
    required String title,
    required String subtitle,
  }) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        title,
        style: Theme.of(context).textTheme.titleLarge?.copyWith(
          fontWeight: FontWeight.w700,
          color: AppColors.textPrimary,
        ),
      ),
      const SizedBox(height: 3),
      Text(
        subtitle,
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
          color: AppColors.textSecondary,
          height: 1.35,
        ),
      ),
    ],
  );

  Widget _ratingDistribution(Map<int, int> distribution) {
    final total = distribution.values.fold<int>(0, (sum, count) => sum + count);
    if (total == 0) {
      return Card(
        elevation: 0,
        color: Colors.white,
        shape: RoundedRectangleBorder(
          side: const BorderSide(color: AppColors.borderColor),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              const Icon(Icons.insights_outlined, color: AppColors.accent),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'La répartition des notes apparaîtra dès réception de vos premiers avis.',
                  style: TextStyle(color: AppColors.textSecondary),
                ),
              ),
            ],
          ),
        ),
      );
    }
    return Card(
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        side: const BorderSide(color: AppColors.borderColor),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Répartition des notes',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            for (var rating = 5; rating >= 1; rating--)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    SizedBox(
                      width: 38,
                      child: Row(
                        children: [
                          Text('$rating'),
                          const SizedBox(width: 3),
                          const Icon(
                            Icons.star_rounded,
                            size: 14,
                            color: AppColors.accent,
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: LinearProgressIndicator(
                        value: (distribution[rating] ?? 0) / total,
                        minHeight: 8,
                        borderRadius: BorderRadius.circular(10),
                        color: AppColors.ratingColor,
                        backgroundColor: AppColors.borderColor.withValues(
                          alpha: .35,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    SizedBox(
                      width: 24,
                      child: Text(
                        '${distribution[rating] ?? 0}',
                        textAlign: TextAlign.end,
                      ),
                    ),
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

  Widget _filters(OwnerReviewsProvider provider) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    child: Row(
      children: [
        FilterChip(
          label: const Text('1–2 étoiles'),
          selected:
              provider.minRatingFilter == 1 && provider.maxRatingFilter == 2,
          onSelected: (selected) => provider.setFilters(
            minRating: selected ? 1 : null,
            maxRating: selected ? 2 : null,
            resetRatingRange: !selected,
          ),
        ),
        FilterChip(
          label: const Text('4–5 étoiles'),
          selected:
              provider.minRatingFilter == 4 && provider.maxRatingFilter == 5,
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
          onChanged: (rating) =>
              provider.setFilters(rating: rating, resetRating: rating == null),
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
          onSelected: (selected) => provider.setFilters(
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
    ),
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
    elevation: 0,
    color: Colors.white,
    shape: RoundedRectangleBorder(
      side: const BorderSide(color: AppColors.borderColor),
      borderRadius: BorderRadius.circular(18),
    ),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(13),
              child: SizedBox(
                width: 76,
                height: 76,
                child: summary.listing.photoUrl?.isNotEmpty == true
                    ? Image.network(
                        summary.listing.photoUrl!,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => _listingPlaceholder(),
                      )
                    : _listingPlaceholder(),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    summary.listing.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Row(
                    children: [
                      const Icon(
                        Icons.location_on_outlined,
                        size: 14,
                        color: AppColors.textSecondary,
                      ),
                      const SizedBox(width: 3),
                      Expanded(
                        child: Text(
                          summary.listing.neighborhood,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 7),
                  Wrap(
                    spacing: 10,
                    runSpacing: 3,
                    children: [
                      _ListingFact(
                        icon: Icons.bed_outlined,
                        text: '${summary.listing.bedrooms} chambres',
                      ),
                      _ListingFact(
                        icon: Icons.reviews_outlined,
                        text: '${summary.reviewsCount} avis',
                      ),
                    ],
                  ),
                  if (summary.unansweredReviewsCount > 0) ...[
                    const SizedBox(height: 5),
                    Text(
                      '${summary.unansweredReviewsCount} sans réponse',
                      style: const TextStyle(
                        color: AppColors.warningDark,
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
              decoration: BoxDecoration(
                color: AppColors.accentSoft,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.star_rounded,
                    color: AppColors.accent,
                    size: 18,
                  ),
                  const SizedBox(height: 1),
                  Text(
                    summary.reviewsCount == 0
                        ? '—'
                        : summary.averageRating.toStringAsFixed(1),
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );

  Widget _listingPlaceholder() => Container(
    color: AppColors.accentSoft,
    child: const Icon(
      Icons.home_work_outlined,
      color: AppColors.accent,
      size: 28,
    ),
  );
}

class _ListingFact extends StatelessWidget {
  const _ListingFact({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, size: 13, color: AppColors.textSecondary),
      const SizedBox(width: 3),
      Text(
        text,
        style: const TextStyle(fontSize: 10, color: AppColors.textSecondary),
      ),
    ],
  );
}

class _Metric extends StatelessWidget {
  const _Metric({required this.label, required this.value, required this.icon});

  final String label;
  final int value;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
    decoration: BoxDecoration(
      color: AppColors.surfaceMuted,
      borderRadius: BorderRadius.circular(11),
    ),
    child: Row(
      children: [
        Icon(icon, size: 15, color: AppColors.textSecondary),
        const SizedBox(width: 5),
        Expanded(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 9, color: AppColors.textSecondary),
          ),
        ),
        const SizedBox(width: 3),
        Text(
          '$value',
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
        ),
      ],
    ),
  );
}

class _EmptyReviews extends StatelessWidget {
  const _EmptyReviews({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 8),
    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
    decoration: BoxDecoration(
      color: Colors.white,
      border: Border.all(color: AppColors.borderColor),
      borderRadius: BorderRadius.circular(18),
    ),
    child: Column(
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: const BoxDecoration(
            color: AppColors.accentSoft,
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.rate_review_outlined,
            color: AppColors.accent,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          message,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: AppColors.textSecondary,
            fontSize: 13,
            height: 1.4,
          ),
        ),
      ],
    ),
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
              color: AppColors.primary,
            ),
          ),
        ),
      InkWell(
        onTap: onTap,
        child: ListingReviewCard(review: review),
      ),
      if (review.status != 'published')
        const Padding(
          padding: EdgeInsets.only(left: 4, bottom: 6),
          child: Text(
            'Cet avis n’est pas visible publiquement et ne peut pas recevoir de réponse.',
            style: TextStyle(fontSize: 11, color: AppColors.warning),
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
