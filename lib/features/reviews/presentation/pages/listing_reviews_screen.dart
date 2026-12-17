import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../presentation/providers/listing_reviews_provider.dart';
import '../widgets/listing_review_card.dart';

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
    backgroundColor: Theme.of(context).colorScheme.surface,
    appBar: AppBar(
      title: Text('Tous les avis'),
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
            padding: const EdgeInsets.all(16),
            children: [
              Text(
                widget.listingTitle,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 4),
              _ReviewSummaryPanel(provider: provider),
              const SizedBox(height: 12),
              Wrap(
                spacing: 10,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text('Trier :'),
                  DropdownButton<String>(
                    value: provider.sortBy,
                    underline: const SizedBox.shrink(),
                    items: const [
                      DropdownMenuItem(value: 'recent', child: Text('Récents')),
                      DropdownMenuItem(value: 'rating_desc', child: Text('Mieux notés')),
                      DropdownMenuItem(value: 'rating_asc', child: Text('Moins bien notés')),
                    ],
                    onChanged: (sort) {
                      if (sort != null) provider.setFilters(sortBy: sort);
                    },
                  ),
                  DropdownButton<int?>(
                    value: provider.ratingFilter,
                    hint: Text('Toutes les notes'),
                    underline: const SizedBox.shrink(),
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
                    label: Text('Avec photos'),
                    selected: provider.withPhotosFilter,
                    onSelected: (selected) =>
                        provider.setFilters(withPhotos: selected),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              if (provider.reviews.isEmpty)
                Padding(
                  padding: EdgeInsets.all(32),
                  child: Center(child: Text('Aucun avis pour ce filtre.')),
                )
              else
                ...provider.reviews.map(
                  (review) => ListingReviewCard(review: review),
                ),
              if (provider.loadingMore)
                const Center(child: CircularProgressIndicator()),
              if (!provider.loadingMore && provider.error != null && provider.reviews.isNotEmpty)
                Center(
                  child: TextButton.icon(
                    onPressed: provider.loadMore,
                    icon: Icon(Icons.refresh),
                    label: Text('Réessayer le chargement'),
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


class _ReviewSummaryPanel extends StatelessWidget {
  const _ReviewSummaryPanel({required this.provider});

  final ListingReviewsProvider provider;

  @override
  Widget build(BuildContext context) {
    final summary = provider.summary;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
      ),
      child: Row(
        children: [
          Column(
            children: [
              Text(
                summary.averageRating.toStringAsFixed(1),
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 30,
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
              Text('/5', style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant)),
              Text(
                '${summary.totalReviews} avis',
                style: TextStyle(fontSize: 11, color: Theme.of(context).colorScheme.onSurfaceVariant),
              ),
            ],
          ),
          const SizedBox(width: 18),
          Expanded(
            child: Column(
              children: List.generate(5, (index) {
                final stars = 5 - index;
                final count = summary.distribution[stars] ?? 0;
                final fraction = summary.totalReviews == 0
                    ? 0.0
                    : count / summary.totalReviews;
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 12,
                        child: Text('$stars', style: TextStyle(fontSize: 10)),
                      ),
                      Icon(Icons.star, size: 11, color: AppColors.ratingColor),
                      const SizedBox(width: 6),
                      Expanded(
                        child: LinearProgressIndicator(
                          value: fraction,
                          minHeight: 5,
                          borderRadius: BorderRadius.circular(5),
                          color: AppColors.ratingColor,
                          backgroundColor: Theme.of(context).colorScheme.surfaceContainerHigh,
                        ),
                      ),
                      SizedBox(
                        width: 26,
                        child: Text(
                          '$count',
                          textAlign: TextAlign.end,
                          style: TextStyle(fontSize: 10, color: AppColors.textTertiary),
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
