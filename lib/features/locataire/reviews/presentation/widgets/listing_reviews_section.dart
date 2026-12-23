import 'package:flutter/material.dart';

import '../../../../../core/constants/app_colors.dart';
import '../../../../shared/reviews/domain/entities/listing_review.dart';
import '../providers/listing_reviews_provider.dart';
import 'package:logefacile/features/shared/reviews/presentation/widgets/listing_review_card.dart';

class ListingReviewsSection extends StatelessWidget {
  const ListingReviewsSection({
    super.key,
    required this.provider,
    required this.onWriteReview,
    required this.onSeeAll,
    required this.onLogin,
    required this.isAuthenticated,
    required this.canReviewRole,
  });

  final ListingReviewsProvider provider;
  final VoidCallback onWriteReview;
  final VoidCallback onSeeAll;
  final VoidCallback onLogin;
  final bool isAuthenticated;
  final bool canReviewRole;

  @override
  Widget build(BuildContext context) {
    final summary = provider.summary;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'AVIS SUR CE LOGEMENT',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                  letterSpacing: 1.2,
                ),
              ),
            ),
            if (isAuthenticated && canReviewRole && provider.eligibility?.canReview == true)
              TextButton.icon(
                onPressed: onWriteReview,
                icon: Icon(Icons.edit_outlined, size: 15),
                label: Text('Donner un avis'),
              )
            else if (!isAuthenticated)
              TextButton(
                onPressed: onLogin,
                child: Text('Se connecter pour donner un avis'),
              ),
          ],
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: Theme.of(context).colorScheme.outlineVariant,
            ),
            boxShadow: Theme.of(context).brightness == Brightness.dark
                ? const []
                : AppColors.softShadow,
          ),
          child: Row(
            children: [
              Column(
                children: [
                  Text(
                    summary.averageRating.toStringAsFixed(1),
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                  Text(
                    '/5',
                    style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant),
                  ),
                  Text(
                    '${summary.totalReviews} avis',
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 11,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 20),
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
                          Text(
                            '$stars',
                            style: TextStyle(
                              fontSize: 11,
                              color: Theme.of(context).colorScheme.onSurfaceVariant,
                            ),
                          ),
                          Icon(
                            Icons.star,
                            size: 12,
                            color: AppColors.primaryDark,
                          ),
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
                            width: 24,
                            child: Text(
                              '$count',
                              textAlign: TextAlign.end,
                              style: TextStyle(
                                fontSize: 10,
                                color: Theme.of(context).colorScheme.onSurfaceVariant,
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
        ),
        const SizedBox(height: 12),
        if (provider.loading && provider.reviews.isEmpty)
          const Center(child: CircularProgressIndicator())
        else if (provider.error != null && provider.reviews.isEmpty)
          Text(
            provider.error!,
            style: TextStyle(color: AppColors.error, fontSize: 12),
          )
        else if (provider.reviews.isEmpty)
          _emptyState(context)
        else ...[
          ...provider.reviews
              .take(3)
              .map((review) => ListingReviewCard(review: review)),
          if (summary.totalReviews > 3)
            Center(
              child: TextButton(
                onPressed: onSeeAll,
                child: Text('Voir tous les avis (${summary.totalReviews})'),
              ),
            ),
        ],
        if (isAuthenticated && canReviewRole && provider.eligibility != null) ...[
          const SizedBox(height: 8),
          _eligibilityMessage(context, provider.eligibility!),
        ] else if (!isAuthenticated) ...[
          const SizedBox(height: 8),
          Text(
            'Connectez-vous après une visite vérifiée pour donner votre avis.',
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 11,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ] else if (!canReviewRole) ...[
          const SizedBox(height: 8),
          Text(
            'La publication des avis est réservée aux locataires ayant effectué une visite.',
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 11,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ] else if (provider.eligibilityError != null) ...[
          const SizedBox(height: 8),
          Text(
            'Impossible de vérifier votre éligibilité : ${provider.eligibilityError}',
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 11,
              color: AppColors.error,
            ),
          ),
        ],
      ],
    );
  }

  Widget _emptyState(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.surfaceContainerHigh,
      borderRadius: BorderRadius.circular(14),
    ),
    child: Column(
      children: [
        Icon(Icons.rate_review_outlined, color: Theme.of(context).colorScheme.onSurfaceVariant),
        SizedBox(height: 8),
        Text(
          'Aucun avis pour le moment',
          style: TextStyle(
            fontFamily: 'Poppins',
            fontWeight: FontWeight.w600,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
        Text(
          'Les avis sont réservés aux personnes ayant terminé une visite vérifiée.',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: 'Poppins',
            fontSize: 11,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    ),
  );

  Widget _eligibilityMessage(BuildContext context, ReviewEligibility eligibility) {
    if (eligibility.status == 'already_reviewed') {
      return Text(
        'Vous avez déjà donné votre avis sur ce logement.',
        style: TextStyle(
          fontFamily: 'Poppins',
          fontSize: 11,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
      );
    }
    if (!eligibility.canReview) {
      return Text(
        'Vous pourrez donner votre avis après une visite marquée comme terminée par le propriétaire.',
        style: TextStyle(
          fontFamily: 'Poppins',
          fontSize: 11,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
      );
    }
    return Text(
      'Votre visite est vérifiée : partagez votre expérience.',
      style: TextStyle(
        fontFamily: 'Poppins',
        fontSize: 11,
        color: AppColors.success,
      ),
    );
  }
}
