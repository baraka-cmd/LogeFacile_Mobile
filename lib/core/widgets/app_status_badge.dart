import 'package:flutter/material.dart';

import '../theme/app_theme_extensions.dart';

class AppStatusBadge extends StatelessWidget {
  const AppStatusBadge({super.key, required this.availabilityStatus});

  final String availabilityStatus;

  @override
  Widget build(BuildContext context) {
    final isAvailable = availabilityStatus == 'available';
    final semantic = context.semanticColors;
    final color = isAvailable
        ? semantic.success
        : Theme.of(context).colorScheme.onSurfaceVariant;
    final background = isAvailable
        ? semantic.successContainer
        : Theme.of(context).colorScheme.surfaceContainerHigh;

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
