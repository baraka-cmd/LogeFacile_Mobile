// ============================================
// WIDGET : AdminSalesChart
// ============================================
// Graphique de ventes réutilisable pour le dashboard admin.
// Design moderne avec barres animées et tooltips.
//
// Structure :
// - En-tête avec titre et période
// - Graphique à barres
// - Légende
// ============================================

// ============================================
// IMPORTS
// ============================================

// Dart
import 'dart:math' as math;

// Flutter
import 'package:flutter/material.dart';

// Core
import '../../../../core/constants/app_colors.dart';

// ============================================
// WIDGET PRINCIPAL
// ============================================

/// Graphique de ventes à barres.
///
/// Affiche :
/// - Les barres de revenus par période
/// - Les valeurs au survol (tap)
/// - La légende
/// - Le total de la période
class AdminSalesChart extends StatefulWidget {
  // ============================================
  // PROPRIÉTÉS
  // ============================================

  /// Données du graphique
  /// Format : [{'label': 'Lun', 'value': 150000}, ...]
  final List<Map<String, dynamic>> data;

  /// Titre du graphique
  final String title;

  /// Période affichée
  final String? periodLabel;

  /// Couleur des barres
  final Color barColor;

  /// Hauteur du graphique
  final double height;

  /// Vrai si le graphique doit s'animer au chargement
  final bool animate;

  // ============================================
  // CONSTRUCTEUR
  // ============================================

  const AdminSalesChart({
    super.key,
    required this.data,
    this.title = 'Ventes',
    this.periodLabel,
    this.barColor = AppColors.primaryDark,
    this.height = 220,
    this.animate = true,
  });

  @override
  State<AdminSalesChart> createState() => _AdminSalesChartState();
}

// ============================================
// STATE
// ============================================

class _AdminSalesChartState extends State<AdminSalesChart>
    with SingleTickerProviderStateMixin {
  // ============================================
  // ANIMATION
  // ============================================

  late final AnimationController _controller;
  late final Animation<double> _animation;

  // ============================================
  // ÉTAT
  // ============================================

  int? _selectedIndex;

  // ============================================
  // INIT
  // ============================================

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );

    _animation = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
    );

    if (widget.animate) {
      _controller.forward();
    } else {
      _controller.value = 1;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant AdminSalesChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.data != widget.data) {
      _selectedIndex = null;
      if (widget.animate) {
        _controller.forward(from: 0);
      } else {
        _controller.value = 1;
      }
    }
  }

  // ============================================
  // GETTERS
  // ============================================

  /// Valeur maximale des données
  double get _maxValue {
    if (widget.data.isEmpty) return 1;
    return widget.data
        .map((d) => (d['value'] as num?)?.toDouble() ?? 0)
        .fold(0.0, math.max);
  }

  /// Valeur totale
  double get _totalValue {
    return widget.data.fold(
      0.0,
      (sum, d) => sum + ((d['value'] as num?)?.toDouble() ?? 0),
    );
  }

  // ============================================
  // BUILD
  // ============================================

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
        boxShadow: AppColors.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ============================================
          // EN-TÊTE
          // ============================================
          _buildHeader(context),

          const SizedBox(height: 16),

          // ============================================
          // GRAPHIQUE
          // ============================================
          SizedBox(
            height: widget.height,
            child: widget.data.isEmpty
                ? _buildEmptyState(context)
                : Stack(
                    fit: StackFit.expand,
                    children: [
                      CustomPaint(
                        painter: _ChartGridPainter(
                          color: Theme.of(context).colorScheme.outlineVariant.withValues(alpha: 0.65),
                        ),
                      ),
                      _buildChart(),
                    ],
                  ),
          ),

          const SizedBox(height: 12),

          // ============================================
          // LÉGENDE
          // ============================================
          _buildLegend(context),
        ],
      ),
    );
  }

  // ============================================
  // EN-TÊTE
  // ============================================

  Widget _buildHeader(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Text(
            widget.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
        ),
        if (widget.periodLabel != null) ...[
          const SizedBox(width: 8),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 112),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surfaceContainerHigh,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                widget.periodLabel!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }

  // ============================================
  // GRAPHIQUE
  // ============================================

  Widget _buildChart() {
    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        return Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: widget.data.asMap().entries.map((entry) {
            final index = entry.key;
            final item = entry.value;
            final value = (item['value'] as num?)?.toDouble() ?? 0;
            final label = item['label'] as String? ?? '';
            final isSelected = _selectedIndex == index;

            return Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: _buildBar(
                  context: context,
                  value: value,
                  label: label,
                  index: index,
                  isSelected: isSelected,
                ),
              ),
            );
          }).toList(),
        );
      },
    );
  }

  /// Construit une barre.
  Widget _buildBar({
    required BuildContext context,
    required double value,
    required String label,
    required int index,
    required bool isSelected,
  }) {
    final barHeight = _maxValue > 0
        ? (value / _maxValue) * (widget.height - 64)
        : 0.0;
    final animatedHeight = barHeight * _animation.value;

    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedIndex = isSelected ? null : index;
        });
      },
      child: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          // ============================================
          // VALEUR AU-DESSUS (si sélectionnée)
          // ============================================
          if (isSelected) ...[
            _buildValueTooltip(context, value),
            const SizedBox(height: 4),
          ],

          // ============================================
          // BARRE
          // ============================================
          Container(
            height: math.max(animatedHeight, 4),
            decoration: BoxDecoration(
              color: isSelected ? AppColors.warning : widget.barColor,
              borderRadius: BorderRadius.circular(6),
              gradient: isSelected
                  ? AppColors.primaryGradient
                  : LinearGradient(
                      colors: [
                        widget.barColor.withValues(alpha: 0.62),
                        widget.barColor,
                      ],
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                    ),
              boxShadow: isSelected
                  ? [
                      BoxShadow(
                        color: AppColors.warning.withValues(alpha: 0.3),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ]
                  : null,
            ),
          ),

          const SizedBox(height: 6),

          // ============================================
          // LABEL
          // ============================================
          Text(
            label,
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 10,
              fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
              color: isSelected
                  ? Theme.of(context).colorScheme.onSurface
                  : Theme.of(context).colorScheme.onSurfaceVariant,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  /// Tooltip de valeur.
  Widget _buildValueTooltip(BuildContext context, double value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xFF292929),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        _formatValue(value),
        style: const TextStyle(
          fontFamily: 'Poppins',
          fontSize: 10,
          fontWeight: FontWeight.w600,
          color: Colors.white,
        ),
      ),
    );
  }

  // ============================================
  // ÉTAT VIDE
  // ============================================

  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.bar_chart, size: 48, color: Theme.of(context).colorScheme.onSurfaceVariant),
          SizedBox(height: 12),
          Text(
            'Aucune donnée disponible',
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  // ============================================
  // LÉGENDE
  // ============================================

  Widget _buildLegend(BuildContext context) {
    return Row(
      children: [
        // Indicateur de couleur
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                color: widget.barColor,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(width: 6),
            Text(
              'Revenus',
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 11,
                fontWeight: FontWeight.w400,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            'Total : ${_formatValue(_totalValue)}',
            textAlign: TextAlign.end,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontFamily: 'Poppins',
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.primaryDark,
            ),
          ),
        ),
      ],
    );
  }

  // ============================================
  // HELPERS
  // ============================================

  /// Formate une valeur en FCFA compact.
  String _formatValue(double value) {
    if (value >= 1000000) {
      return '${(value / 1000000).toStringAsFixed(1)}M FCFA';
    }
    if (value >= 1000) {
      return '${(value / 1000).toStringAsFixed(0)}k FCFA';
    }
    return '${value.toStringAsFixed(0)} FCFA';
  }
}

class _ChartGridPainter extends CustomPainter {
  const _ChartGridPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1;
    for (var index = 1; index <= 3; index++) {
      final y = size.height * index / 4;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _ChartGridPainter oldDelegate) =>
      oldDelegate.color != color;
}
