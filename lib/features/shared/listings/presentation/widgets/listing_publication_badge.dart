import 'package:flutter/material.dart';

import '../../../../../core/constants/app_colors.dart';

class ListingPublicationBadge extends StatelessWidget {
  const ListingPublicationBadge({super.key, required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final label = switch (status) {
      'published' => 'Publié',
      'archived' => 'Archivé',
      _ => 'Brouillon',
    };
    final color = switch (status) {
      'published' => AppColors.success,
      'archived' => AppColors.textSecondary,
      _ => AppColors.warning,
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontFamily: 'Poppins',
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }
}
