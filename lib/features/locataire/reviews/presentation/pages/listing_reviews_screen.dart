import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../../core/constants/app_colors.dart';
import '../../../../shared/auth/presentation/providers/auth_provider.dart';
import '../providers/listing_reviews_provider.dart';
import '../../../../shared/reviews/presentation/widgets/listing_review_card.dart';

class ListingReviewsScreen extends StatefulWidget {
  const ListingReviewsScreen({
    super.key,
    required this.listingId,
    required this.listingTitle,
  });

  final int listingId;
  final String listingTitle;

  @override
  State<ListingReviewsScreen> createState() => _ListingReviewsScreenState();
}

class _ListingReviewsScreenState extends State<ListingReviewsScreen> {
  final _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_loadMore);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        final auth = context.read<AuthProvider>();
        context.read<ListingReviewsProvider>().loadListing(
          widget.listingId,
          authenticated:
              auth.isAuthenticated && (auth.isTenant || auth.isClient),
        );
      }
    });
  }

  void _loadMore() {
    if (_scrollController.position.extentAfter < 240) {
      context.read<ListingReviewsProvider>().loadMore();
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
    backgroundColor: Theme.of(context).scaffoldBackgroundColor,
    appBar: AppBar(
      title: const Text('Avis du logement'),
      backgroundColor: Theme.of(context).colorScheme.surface,
      foregroundColor: Theme.of(context).colorScheme.onSurface,
      elevation: 0,
    ),
    body: Consumer<ListingReviewsProvider>(
      builder: (context, provider, _) {
        if (provider.loading && provider.reviews.isEmpty) {
          return const Center(child: CircularProgressIndicator());
        }
        if (provider.error != null && provider.reviews.isEmpty) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(provider.error!),
                TextButton(
                  onPressed: () => _loadListing(provider),
                  child: Text('Réessayer'),
                ),
              ],
            ),
          );
        }
        return RefreshIndicator(
          onRefresh: () => _loadListing(provider),
          child: ListView(
            controller: _scrollController,
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
            children: [
              _ListingHeading(title: widget.listingTitle),
              const SizedBox(height: 14),
              _ReviewSummaryPanel(provider: provider),
              const SizedBox(height: 18),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surfaceContainer,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: AppColors.borderColor),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.tune_rounded,
                          size: 19,
                          color: AppColors.textPrimary,
                        ),
                        const SizedBox(width: 7),
                        const Expanded(
                          child: Text(
                            'Affiner les avis',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        Text(
                          '${provider.reviews.length} affiché${provider.reviews.length > 1 ? 's' : ''}',
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        _DropdownFilter(
                          label: 'Trier',
                          child: DropdownButton<String>(
                            value: provider.sortBy,
                            underline: const SizedBox.shrink(),
                            isDense: true,
                            items: const [
                              DropdownMenuItem(
                                value: 'recent',
                                child: Text('Récents'),
                              ),
                              DropdownMenuItem(
                                value: 'rating_desc',
                                child: Text('Mieux notés'),
                              ),
                              DropdownMenuItem(
                                value: 'rating_asc',
                                child: Text('Moins bien notés'),
                              ),
                            ],
                            onChanged: (sort) {
                              if (sort != null) {
                                provider.setFilters(sortBy: sort);
                              }
                            },
                          ),
                        ),
                        _DropdownFilter(
                          label: 'Note',
                          child: DropdownButton<int?>(
                            value: provider.ratingFilter,
                            hint: const Text('Toutes'),
                            underline: const SizedBox.shrink(),
                            isDense: true,
                            items: [
                              const DropdownMenuItem<int?>(
                                value: null,
                                child: Text('Toutes'),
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
                        ),
                        FilterChip(
                          avatar: const Icon(Icons.photo_outlined, size: 16),
                          label: const Text('Avec photos'),
                          selected: provider.withPhotosFilter,
                          onSelected: (selected) =>
                              provider.setFilters(withPhotos: selected),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Expériences des locataires',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  if (provider.loadingMore)
                    const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              if (provider.reviews.isEmpty)
                _NoReviewsState()
              else
                ...provider.reviews.map(
                  (review) => ListingReviewCard(review: review),
                ),
              if (provider.loadingMore)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: Center(child: CircularProgressIndicator()),
                ),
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
          ),
        );
      },
    ),
  );

  Future<void> _loadListing(ListingReviewsProvider provider) {
    final auth = context.read<AuthProvider>();
    return provider.loadListing(
      widget.listingId,
      authenticated: auth.isAuthenticated && (auth.isTenant || auth.isClient),
    );
  }
}

class _ListingHeading extends StatelessWidget {
  const _ListingHeading({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        'AVIS VÉRIFIÉS',
        style: TextStyle(
          color: AppColors.textSecondary,
          fontSize: 10,
          letterSpacing: 1.2,
          fontWeight: FontWeight.w700,
        ),
      ),
      const SizedBox(height: 5),
      Text(
        title,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: Theme.of(context).textTheme.titleLarge?.copyWith(
          fontWeight: FontWeight.w700,
          color: AppColors.textPrimary,
          height: 1.2,
        ),
      ),
      const SizedBox(height: 3),
      const Text(
        'Les retours de locataires ayant visité ce logement.',
        style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
      ),
    ],
  );
}

class _DropdownFilter extends StatelessWidget {
  const _DropdownFilter({required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.only(left: 10, right: 6),
    decoration: BoxDecoration(
      color: AppColors.surfaceMuted,
      borderRadius: BorderRadius.circular(12),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          '$label : ',
          style: const TextStyle(
            fontSize: 11,
            color: AppColors.textSecondary,
            fontWeight: FontWeight.w600,
          ),
        ),
        child,
      ],
    ),
  );
}

class _NoReviewsState extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 30),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: AppColors.borderColor),
    ),
    child: Column(
      children: [
        Container(
          padding: const EdgeInsets.all(13),
          decoration: const BoxDecoration(
            color: AppColors.accentSoft,
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.rate_review_outlined,
            color: AppColors.accent,
            size: 25,
          ),
        ),
        const SizedBox(height: 12),
        const Text(
          'Aucun avis pour ce filtre',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 5),
        const Text(
          'Essayez une autre note ou désactivez le filtre photo pour voir plus de retours.',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: AppColors.textSecondary,
            fontSize: 12,
            height: 1.4,
          ),
        ),
      ],
    ),
  );
}

class _ReviewSummaryPanel extends StatelessWidget {
  const _ReviewSummaryPanel({required this.provider});

  final ListingReviewsProvider provider;

  @override
  Widget build(BuildContext context) {
    final summary = provider.summary;
    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.borderColor),
        boxShadow: AppColors.softShadow,
      ),
      child: Row(
        children: [
          Container(
            width: 94,
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 13),
            decoration: BoxDecoration(
              color: AppColors.accentSoft,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              children: [
                Text(
                  summary.averageRating.toStringAsFixed(1),
                  style: const TextStyle(
                    fontSize: 31,
                    height: 1.1,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 3),
                const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.star_rounded, size: 15, color: AppColors.accent),
                    Text(
                      ' SUR 5',
                      style: TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  '${summary.totalReviews} avis',
                  style: const TextStyle(
                    fontSize: 10,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: List.generate(5, (index) {
                final stars = 5 - index;
                final count = summary.distribution[stars] ?? 0;
                final fraction = summary.totalReviews == 0
                    ? 0.0
                    : count / summary.totalReviews;
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 15,
                        child: Text(
                          '$stars',
                          style: const TextStyle(
                            fontSize: 10,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                      Icon(Icons.star, size: 11, color: AppColors.ratingColor),
                      const SizedBox(width: 6),
                      Expanded(
                        child: LinearProgressIndicator(
                          value: fraction,
                          minHeight: 5,
                          borderRadius: BorderRadius.circular(5),
                          color: AppColors.ratingColor,
                          backgroundColor: AppColors.surfaceMuted,
                        ),
                      ),
                      SizedBox(
                        width: 26,
                        child: Text(
                          '$count',
                          textAlign: TextAlign.end,
                          style: const TextStyle(
                            fontSize: 10,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ),
          ),
        ],
      ),
    );
  }
}
