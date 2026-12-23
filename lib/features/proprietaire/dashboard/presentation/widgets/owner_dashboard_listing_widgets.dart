import 'package:flutter/material.dart';
import '../../../../shared/listings/domain/entities/listing.dart';
import '../../../../locataire/listings/presentation/pages/listing_detail_screen.dart';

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

  const OwnerDashboardListingTile({required this.listing, super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final photoUrl = listing.galleryUrls.isEmpty
        ? null
        : listing.galleryUrls.first;
    return Card(
      color: theme.cardTheme.color ?? colors.surface,
      margin: const EdgeInsets.only(bottom: 10),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: colors.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) =>
                ListingDetailScreen(listingId: listing.id, ownerPreview: true),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(13),
                child: SizedBox(
                  width: 88,
                  height: 88,
                  child: photoUrl == null
                      ? _ListingImagePlaceholder(colors: colors)
                      : Image.network(
                          photoUrl,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) =>
                              _ListingImagePlaceholder(colors: colors),
                        ),
                ),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      listing.title.isEmpty
                          ? 'Annonce sans titre'
                          : listing.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Row(
                      children: [
                        Icon(
                          Icons.location_on_outlined,
                          size: 15,
                          color: colors.onSurfaceVariant,
                        ),
                        const SizedBox(width: 3),
                        Expanded(
                          child: Text(
                            listing.neighborhood.isEmpty
                                ? listing.propertyTypeLabel
                                : listing.neighborhood,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 7),
                    Text(
                      listing.monthlyRent > 0
                          ? '${listing.monthlyRent.toStringAsFixed(0)} ${listing.currency} / mois'
                          : 'Loyer à compléter',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: colors.onPrimaryContainer,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 7),
                    _ListingStatusBadge(label: _listingStatusLabel(listing)),
                  ],
                ),
              ),
              const SizedBox(width: 5),
              Icon(Icons.chevron_right_rounded, color: colors.onSurfaceVariant),
            ],
          ),
        ),
      ),
    );
  }
}

class _ListingImagePlaceholder extends StatelessWidget {
  const _ListingImagePlaceholder({required this.colors});

  final ColorScheme colors;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: colors.primaryContainer,
    child: Icon(
      Icons.home_work_outlined,
      color: colors.onPrimaryContainer,
      size: 30,
    ),
  );
}

class OwnerDashboardListingsEmpty extends StatelessWidget {
  final VoidCallback onAction;

  const OwnerDashboardListingsEmpty({required this.onAction, super.key});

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
  if (listing.moderationStatus == 'removed') return 'Retiré';
  if (listing.moderationStatus == 'flagged') return 'À corriger';
  if (listing.isRented) return 'Loué';
  if (listing.status == 'draft') return 'Brouillon';
  if (listing.status == 'published' && listing.isAvailable) return 'Disponible';
  if (listing.status == 'published') return 'Publié';
  return listing.status;
}
