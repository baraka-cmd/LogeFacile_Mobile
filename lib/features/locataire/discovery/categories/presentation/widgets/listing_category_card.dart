import 'package:flutter/material.dart';

import '../../../../../../core/constants/app_colors.dart';
import '../../../../../shared/listings/domain/entities/listing_category.dart';

class ListingCategoryCard extends StatelessWidget {
  const ListingCategoryCard({
    super.key,
    required this.category,
    this.onTap,
    this.countLabel = 'annonces',
  });

  final ListingCategory category;
  final VoidCallback? onTap;
  final String countLabel;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            gradient: LinearGradient(
              colors: [
                AppColors.primary.withValues(alpha: 0.72),
                AppColors.primaryDark.withValues(alpha: 0.94),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            boxShadow: AppColors.softShadow,
          ),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Icon(_iconFor(category.icon), color: Colors.white, size: 28),
                const SizedBox(height: 8),
                Text(
                  category.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                if (category.listingsCount > 0) ...[
                  const SizedBox(height: 2),
                  Text(
                    '${category.listingsCount} $countLabel',
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 10,
                      fontWeight: FontWeight.w500,
                      color: Colors.white.withValues(alpha: 0.82),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  IconData _iconFor(String icon) => switch (icon) {
    'apartment' => Icons.apartment,
    'home' => Icons.home,
    'studio' => Icons.single_bed,
    'villa' => Icons.villa,
    _ => Icons.home_work,
  };
}
