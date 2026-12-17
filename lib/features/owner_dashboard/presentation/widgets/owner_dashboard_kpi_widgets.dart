import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';

class OwnerDashboardCountChip extends StatelessWidget {
  final String label;
  final int value;

  const OwnerDashboardCountChip({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Chip(
      label: Text('$label · $value'),
      visualDensity: VisualDensity.compact,
      side: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
      backgroundColor: Theme.of(context).colorScheme.surfaceContainerLow,
    );
  }
}

class OwnerDashboardStatCard extends StatelessWidget {
  final String label;
  final num value;
  final IconData icon;
  final Color color;
  final String? suffix;
  final String? emptyValueLabel;

  const OwnerDashboardStatCard({
    required this.label,
    required this.value,
    required this.icon,
    this.color = AppColors.primary,
    this.suffix,
    this.emptyValueLabel,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isAccent = color == AppColors.primary || color == AppColors.warning;
    final iconColor = isAccent ? colors.onPrimaryContainer : colors.onSurfaceVariant;
    final iconBackground = isAccent ? colors.primaryContainer : colors.surfaceContainerLow;
    final displayValue = emptyValueLabel ?? (value is double
        ? value.toStringAsFixed(value == 0 ? 0 : 1)
        : value.toString());
    return Container(
      constraints: const BoxConstraints(minHeight: 118),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: theme.cardTheme.color ?? colors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.outlineVariant),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.035),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: iconBackground,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: iconColor, size: 20),
          ),
          const SizedBox(height: 8),
          Text(
            '$displayValue${suffix ?? ''}',
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w800,
              height: 1,
              color: colors.onSurface,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(
              color: colors.onSurfaceVariant,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class OwnerDashboardKpiGrid extends StatelessWidget {
  final List<Widget> cards;

  const OwnerDashboardKpiGrid({required this.cards});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = (constraints.maxWidth - 12) / 2;
        return Wrap(
          spacing: 12,
          runSpacing: 12,
          children: cards
              .map((card) => SizedBox(width: width, child: card))
              .toList(),
        );
      },
    );
  }
}
