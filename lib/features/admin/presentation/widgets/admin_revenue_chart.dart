import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';

class AdminRevenueChart extends StatelessWidget {
  const AdminRevenueChart({
    super.key,
    required this.data,
    required this.labelKey,
    required this.currency,
    this.valueKey = 'revenue',
    this.height = 210,
  });

  final List<Map<String, dynamic>> data;
  final String labelKey;
  final String valueKey;
  final String currency;
  final double height;

  @override
  Widget build(BuildContext context) {
    final points = data.map((entry) {
      final rawValue = entry[valueKey];
      return _RevenuePoint(
        label: _formatLabel(entry[labelKey]),
        value: rawValue is num ? rawValue.toDouble() : 0,
      );
    }).toList();

    if (points.isEmpty) {
      return SizedBox(
        height: height,
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: AppColors.primarySoft,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: const Icon(
                  Icons.show_chart_rounded,
                  color: AppColors.primaryDark,
                  size: 26,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Pas encore de données pour cette période',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 12,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }

    final maxValue = points.fold<double>(
      0,
      (maximum, point) => math.max(maximum, point.value),
    );
    final chartMaxY = maxValue > 0 ? maxValue * 1.15 : 1.0;
    final labelInterval = math.max(1, (points.length / 5).ceil());

    return SizedBox(
      height: height,
      child: LineChart(
        LineChartData(
          minY: 0,
          maxY: chartMaxY,
          minX: 0,
          maxX: math.max(1, points.length - 1).toDouble(),
          clipData: const FlClipData.all(),
          gridData: FlGridData(
            show: true,
            drawVerticalLine: false,
            horizontalInterval: chartMaxY / 4,
            getDrawingHorizontalLine: (_) => FlLine(
              color: Theme.of(context).colorScheme.outlineVariant.withValues(alpha: 0.72),
              strokeWidth: 1,
            ),
          ),
          borderData: FlBorderData(show: false),
          titlesData: FlTitlesData(
            topTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            rightTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 42,
                interval: chartMaxY / 4,
                getTitlesWidget: (value, meta) => SideTitleWidget(
                  meta: meta,
                  space: 8,
                  child: Text(
                    _compactValue(value),
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 9,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 30,
                interval: labelInterval.toDouble(),
                getTitlesWidget: (value, meta) {
                  final index = value.round();
                  if (index < 0 ||
                      index >= points.length ||
                      (index != points.length - 1 &&
                          index % labelInterval != 0)) {
                    return const SizedBox.shrink();
                  }
                  return SideTitleWidget(
                    meta: meta,
                    space: 8,
                    child: Text(
                      points[index].label,
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 9,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          lineTouchData: LineTouchData(
            touchTooltipData: LineTouchTooltipData(
              getTooltipColor: (_) => const Color(0xFF292929),
              getTooltipItems: (touchedSpots) => touchedSpots.map((spot) {
                final index = spot.x.round();
                if (index < 0 || index >= points.length) return null;
                return LineTooltipItem(
                  '${_formatValue(points[index].value)} $currency\n'
                  '${points[index].label}',
                  const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                    height: 1.6,
                  ),
                );
              }).toList(),
            ),
          ),
          lineBarsData: [
            LineChartBarData(
              spots: [
                for (var index = 0; index < points.length; index++)
                  FlSpot(index.toDouble(), points[index].value),
              ],
              isCurved: points.length > 2,
              curveSmoothness: 0.2,
              color: AppColors.primaryDark,
              barWidth: 3,
              isStrokeCapRound: true,
              dotData: FlDotData(
                show: points.length == 1,
                getDotPainter: (_, _, _, _) => FlDotCirclePainter(
                  radius: 4,
                  color: AppColors.primaryDark,
                  strokeWidth: 2,
                  strokeColor: Theme.of(context).colorScheme.surface,
                ),
              ),
              belowBarData: BarAreaData(
                show: true,
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    AppColors.primary.withValues(alpha: 0.2),
                    AppColors.primary.withValues(alpha: 0.01),
                  ],
                ),
              ),
            ),
          ],
        ),
        duration: const Duration(milliseconds: 450),
        curve: Curves.easeOutCubic,
      ),
    );
  }

  String _formatLabel(Object? value) {
    if (value is DateTime) {
      return '${value.day}/${value.month}';
    }
    final label = value?.toString() ?? '';
    final date = DateTime.tryParse(label);
    if (date != null) return '${date.day}/${date.month}';
    return label;
  }

  String _compactValue(double value) {
    if (value >= 1000000) return '${(value / 1000000).toStringAsFixed(1)}M';
    if (value >= 1000) return '${(value / 1000).toStringAsFixed(0)}k';
    return value.toStringAsFixed(0);
  }

  String _formatValue(double value) => value.toStringAsFixed(0);
}

class _RevenuePoint {
  const _RevenuePoint({required this.label, required this.value});

  final String label;
  final double value;
}
