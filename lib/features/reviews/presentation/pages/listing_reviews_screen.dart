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
    backgroundColor: AppColors.background,
    appBar: AppBar(
      title: const Text('Tous les avis'),
      backgroundColor: AppColors.background,
      foregroundColor: AppColors.textPrimary,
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
                  child: const Text('Réessayer'),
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
              Text(
                '${provider.summary.averageRating.toStringAsFixed(1)}/5 · ${provider.summary.totalReviews} avis',
                style: const TextStyle(color: AppColors.textSecondary),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  const Text('Note :'),
                  const SizedBox(width: 8),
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
                  const SizedBox(width: 8),
                  DropdownButton<int?>(
                    value: provider.ratingFilter,
                    hint: const Text('Toutes'),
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
                    onChanged: (rating) => provider.setFilters(rating: rating),
                  ),
                  const Spacer(),
                  FilterChip(
                    label: const Text('Avec photos'),
                    selected: provider.withPhotosFilter,
                    onSelected: (selected) =>
                        provider.setFilters(withPhotos: selected),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              if (provider.reviews.isEmpty)
                const Padding(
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
