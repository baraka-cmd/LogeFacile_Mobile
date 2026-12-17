import 'package:flutter/material.dart';

import '../constants/app_colors.dart';

class AppStatusBadge extends StatelessWidget {
  const AppStatusBadge({super.key, required this.availabilityStatus});

  final String availabilityStatus;

  @override
  Widget build(BuildContext context) {
    final isAvailable = availabilityStatus == 'available';
    final color = isAvailable ? AppColors.success : AppColors.textSecondary;
    final background = isAvailable ? AppColors.successLight : AppColors.surface;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        isAvailable ? 'Disponible' : 'Loué',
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
