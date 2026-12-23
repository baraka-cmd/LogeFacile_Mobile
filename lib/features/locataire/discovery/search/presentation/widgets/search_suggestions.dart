import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../../../../../core/constants/app_colors.dart';
import '../../../../../shared/listings/domain/entities/listing.dart';

/// Suggestions immobilières légères. Les annonces restent des Listing,
/// jamais des Product LogeFacile.
class SearchSuggestions extends StatelessWidget {
  const SearchSuggestions({
    super.key,
    required this.listings,
    this.neighborhoods = const [],
    this.propertyTypes = const [],
    this.onSuggestionTap,
    this.onNeighborhoodTap,
    this.onPropertyTypeTap,
    this.onListingTap,
    this.isLoading = false,
  });

  final List<Listing> listings;
  final List<String> neighborhoods;
  final List<String> propertyTypes;
  final ValueChanged<String>? onSuggestionTap;
  final ValueChanged<String>? onNeighborhoodTap;
  final ValueChanged<String>? onPropertyTypeTap;
  final ValueChanged<Listing>? onListingTap;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Padding(
        padding: EdgeInsets.all(20),
        child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
      );
    }
    if (listings.isEmpty && neighborhoods.isEmpty && propertyTypes.isEmpty) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (neighborhoods.isNotEmpty) ...[
          _heading('QUARTIERS'),
          ...neighborhoods
              .take(5)
              .map(
                (name) => ListTile(
                  dense: true,
                  leading: const Icon(
                    Icons.location_on_outlined,
                    color: AppColors.primary,
                  ),
                  title: Text(
                    name,
                    style: const TextStyle(fontFamily: 'Poppins', fontSize: 13),
                  ),
                  onTap: () =>
                      (onNeighborhoodTap ?? onSuggestionTap)?.call(name),
                ),
              ),
        ],
        if (propertyTypes.isNotEmpty) ...[
          _heading('TYPES DE LOGEMENT'),
          ...propertyTypes
              .take(4)
              .map(
                (name) => ListTile(
                  dense: true,
                  leading: const Icon(
                    Icons.home_work_outlined,
                    color: AppColors.primary,
                  ),
                  title: Text(
                    name,
                    style: const TextStyle(fontFamily: 'Poppins', fontSize: 13),
                  ),
                  onTap: () =>
                      (onPropertyTypeTap ?? onSuggestionTap)?.call(name),
                ),
              ),
        ],
        if (listings.isNotEmpty) ...[
          _heading('LOGEMENTS SUGGÉRÉS'),
          ...listings
              .take(5)
              .map(
                (listing) => ListTile(
                  dense: true,
                  leading: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: SizedBox(
                      width: 44,
                      height: 44,
                      child:
                          listing.photoUrl == null || listing.photoUrl!.isEmpty
                          ? const ColoredBox(
                              color: AppColors.primarySoft,
                              child: Icon(
                                Icons.home_work_outlined,
                                color: AppColors.primary,
                              ),
                            )
                          : CachedNetworkImage(
                              imageUrl: listing.photoUrl!,
                              fit: BoxFit.cover,
                              errorWidget: (_, _, _) => const ColoredBox(
                                color: AppColors.primarySoft,
                                child: Icon(
                                  Icons.home_work_outlined,
                                  color: AppColors.primary,
                                ),
                              ),
                            ),
                    ),
                  ),
                  title: Text(
                    listing.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontFamily: 'Poppins', fontSize: 13),
                  ),
                  subtitle: Text(
                    '${listing.neighborhood} · ${listing.monthlyRent.toStringAsFixed(0)} ${listing.currency}/mois',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontFamily: 'Poppins', fontSize: 11),
                  ),
                  onTap: () => onListingTap?.call(listing),
                ),
              ),
        ],
      ],
    );
  }

  Widget _heading(String value) => Padding(
    padding: const EdgeInsets.fromLTRB(20, 10, 20, 4),
    child: Text(
      value,
      style: const TextStyle(
        fontFamily: 'Poppins',
        fontSize: 11,
        fontWeight: FontWeight.bold,
        color: AppColors.textSecondary,
        letterSpacing: 0.7,
      ),
    ),
  );
}
