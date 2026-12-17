import 'package:flutter/material.dart';

import '../constants/app_colors.dart';

class AppPublicationBadge extends StatelessWidget {
  const AppPublicationBadge({super.key, required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final isPublished = status == 'published';
    final label = switch (status) {
      'published' => 'Publié',
      'archived' => 'Archivé',
      _ => 'Brouillon',
    };
    final color = isPublished
        ? AppColors.success
        : status == 'archived'
        ? AppColors.error
        : AppColors.warningDark;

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
