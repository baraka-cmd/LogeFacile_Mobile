import 'package:flutter/material.dart';
import '../../../listings/domain/entities/listing.dart';
import '../../../listings/presentation/pages/listing_detail_screen.dart';

class _ListingStatusBadge extends StatelessWidget {
  final String label;

  const _ListingStatusBadge({required this.label});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: colors.secondaryContainer,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: colors.onSecondaryContainer,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class OwnerDashboardListingTile extends StatelessWidget {
  final Listing listing;

  const OwnerDashboardListingTile({required this.listing});

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Theme.of(context).cardTheme.color,
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        leading: ClipRRect(
          borderRadius: BorderRadius.circular(9),
          child: listing.galleryUrls.isNotEmpty
              ? Image.network(
                  listing.galleryUrls.first,
                  width: 54,
                  height: 54,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => const SizedBox(
                    width: 54,
                    height: 54,
                    child: Icon(Icons.home_work_outlined),
                  ),
                )
              : const SizedBox(
                  width: 54,
                  height: 54,
                  child: Icon(Icons.home_work_outlined),
                ),
        ),
        title: Text(listing.title, maxLines: 1, overflow: TextOverflow.ellipsis),
        subtitle: Text(
          '${listing.neighborhood} • ${listing.monthlyRent.toStringAsFixed(0)} ${listing.currency}',
        ),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _ListingStatusBadge(
              label: _listingStatusLabel(listing),
            ),
            const Icon(Icons.chevron_right),
          ],
        ),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => ListingDetailScreen(
              listingId: listing.id,
              ownerPreview: true,
            ),
          ),
        ),
      ),
    );
  }
}

class OwnerDashboardListingsEmpty extends StatelessWidget {
  final VoidCallback onAction;

  const OwnerDashboardListingsEmpty({required this.onAction});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: theme.cardTheme.color ?? colors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Column(
        children: [
          Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              color: colors.primaryContainer,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Icon(
              Icons.home_work_outlined,
              size: 30,
              color: colors.onPrimaryContainer,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Aucune annonce pour le moment',
            textAlign: TextAlign.center,
            style: theme.textTheme.titleMedium?.copyWith(
              color: colors.onSurface,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            'Publiez votre premier logement pour commencer à recevoir des demandes de visite.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(
              color: colors.onSurfaceVariant,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: onAction,
            icon: const Icon(Icons.add_home_outlined),
            label: const Text('Ajouter un logement'),
          ),
        ],
      ),
    );
  }
}

String _listingStatusLabel(Listing listing) {
  switch (listing.moderationStatus) {
    case 'pending':
      return 'En attente de modération';
    case 'flagged':
      return 'À vérifier';
    case 'under_review':
      return 'En examen';
    case 'removed':
      return 'Retiré par modération';
  }
  if (listing.isRented) return 'Loué';
  if (listing.isDraft && listing.canPublish) return 'Prêt à publier';
  if (listing.isDraft) return 'Brouillon';
  if (listing.isPublished && listing.isAvailable) return 'Disponible';
  if (listing.isPublished) return 'Publié';
  return listing.status;
}
