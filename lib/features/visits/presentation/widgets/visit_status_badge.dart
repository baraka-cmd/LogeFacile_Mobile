import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../domain/entities/visit.dart';

class VisitStatusBadge extends StatelessWidget {
  const VisitStatusBadge({super.key, required this.visit});

  final Visit visit;

  @override
  Widget build(BuildContext context) {
    final color = _colorFor(visit.status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.24)),
      ),
      child: Text(
        visit.statusLabel,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontFamily: 'Poppins',
          fontSize: 10,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }

  Color _colorFor(String status) => switch (status) {
    'pending' || 'awaiting_tenant_confirmation' => AppColors.warning,
    'reschedule_pending' => AppColors.info,
    'confirmed' => AppColors.success,
    'rejected' => AppColors.textSecondary,
    'cancelled' => AppColors.textMuted,
    'completed' => AppColors.primary,
    _ => AppColors.textSecondary,
  };
}
