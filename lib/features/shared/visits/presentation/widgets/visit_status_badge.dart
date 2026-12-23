import 'package:flutter/material.dart';

import '../../domain/entities/visit.dart';

class VisitStatusBadge extends StatelessWidget {
  const VisitStatusBadge({super.key, required this.visit, required this.ownerMode});

  final Visit visit;
  final bool ownerMode;

  @override
  Widget build(BuildContext context) {
    final color = _colorFor(context, visit.status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.24)),
      ),
      child: Text(
        visit.statusLabelFor(ownerMode: ownerMode),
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

  Color _colorFor(BuildContext context, String status) => switch (status) {
    'pending' || 'awaiting_tenant_confirmation' => Theme.of(context).colorScheme.primaryContainer,
    'reschedule_pending' => Theme.of(context).colorScheme.onSurfaceVariant,
    'confirmed' => Theme.of(context).colorScheme.secondary,
    'rejected' || 'cancelled' => Theme.of(context).colorScheme.error,
    'completed' => Theme.of(context).colorScheme.primary,
    _ => Theme.of(context).colorScheme.onSurfaceVariant,
  };
}
