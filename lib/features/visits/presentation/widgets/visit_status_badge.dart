import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme_extensions.dart';
import '../../domain/entities/visit.dart';

class VisitStatusBadge extends StatelessWidget {
  const VisitStatusBadge({super.key, required this.visit});

  final Visit visit;

  @override
  Widget build(BuildContext context) {
    final colors = context.semanticColors;
    final color = switch (visit.status) {
      'pending' || 'awaiting_tenant_confirmation' => colors.warning,
      'reschedule_pending' => colors.info,
      'confirmed' => colors.success,
      'rejected' || 'cancelled' => colors.danger,
      'completed' => colors.success,
      _ => Theme.of(context).colorScheme.onSurfaceVariant,
    };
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

}
