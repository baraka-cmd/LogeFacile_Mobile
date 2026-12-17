import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';

class OwnerDashboardSkeleton extends StatelessWidget {
  const OwnerDashboardSkeleton();

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Shimmer.fromColors(
      baseColor: isDark ? const Color(0xFF1D2621) : const Color(0xFFE5E7EB),
      highlightColor: isDark
          ? const Color(0xFF35423A)
          : const Color(0xFFF9FAFB),
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: List.generate(
          6,
          (_) => Container(
            height: 72,
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              color: Theme.of(context).cardTheme.color ?? Theme.of(context).colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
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
