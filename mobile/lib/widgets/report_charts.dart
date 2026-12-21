import 'dart:math' as math;
import 'package:flutter/material.dart';

class MacroDonutChart extends StatelessWidget {
  final double protein;
  final double carbs;
  final double fat;
  final double totalCalories;
  final String centerSubtitle;

  const MacroDonutChart({
    super.key,
    required this.protein,
    required this.carbs,
    required this.fat,
    required this.totalCalories,
    this.centerSubtitle = 'kcal',
  });

  @override
  Widget build(BuildContext context) {
    final proteinKcal = protein * 4;
    final carbsKcal = carbs * 4;
    final fatKcal = fat * 9;
    final sumKcal = proteinKcal + carbsKcal + fatKcal;

    final pPct = sumKcal > 0 ? (proteinKcal / sumKcal) * 100 : 0.0;
    final cPct = sumKcal > 0 ? (carbsKcal / sumKcal) * 100 : 0.0;
    final fPct = sumKcal > 0 ? (fatKcal / sumKcal) * 100 : 0.0;

    return Row(
      children: [
        SizedBox(
          width: 132,
          height: 132,
          child: Stack(
            alignment: Alignment.center,
            children: [
              CustomPaint(
                size: const Size(132, 132),
                painter: _DonutPainter(
                  slices: sumKcal > 0
                      ? [
                          _DonutSlice(proteinKcal / sumKcal, Colors.blue),
                          _DonutSlice(carbsKcal / sumKcal, Colors.orange),
                          _DonutSlice(fatKcal / sumKcal, Colors.purple),
                        ]
                      : [_DonutSlice(1.0, Colors.grey.shade200)],
                ),
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '${totalCalories.round()}',
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    centerSubtitle,
                    style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(width: 18),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _LegendRow(
                color: Colors.blue,
                label: 'Protein',
                grams: protein,
                percent: pPct,
              ),
              const SizedBox(height: 10),
              _LegendRow(
                color: Colors.orange,
                label: 'Karbonhidrat',
                grams: carbs,
                percent: cPct,
              ),
              const SizedBox(height: 10),
              _LegendRow(
                color: Colors.purple,
                label: 'Yağ',
                grams: fat,
                percent: fPct,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _LegendRow extends StatelessWidget {
  final Color color;
  final String label;
  final double grams;
  final double percent;

  const _LegendRow({
    required this.color,
    required this.label,
    required this.grams,
    required this.percent,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 11,
          height: 11,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            label,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
          ),
        ),
        Text(
          '${grams.toStringAsFixed(1)}g',
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
        ),
        const SizedBox(width: 6),
        SizedBox(
          width: 38,
          child: Text(
            '%${percent.round()}',
            textAlign: TextAlign.right,
            style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
          ),
        ),
      ],
    );
  }
}

class _DonutSlice {
  final double fraction;
  final Color color;

  const _DonutSlice(this.fraction, this.color);
}

class _DonutPainter extends CustomPainter {
  final List<_DonutSlice> slices;

  const _DonutPainter({required this.slices});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) / 2) - 10;
    const strokeWidth = 16.0;
    final rect = Rect.fromCircle(center: center, radius: radius);

    double startAngle = -math.pi / 2;
    for (final slice in slices) {
      if (slice.fraction <= 0) continue;
      final sweep = slice.fraction * 2 * math.pi;
      final paint = Paint()
        ..color = slice.color
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.butt;
      canvas.drawArc(rect, startAngle, sweep, false, paint);
      startAngle += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutPainter oldDelegate) => true;
}

class DailyBarPoint {
  final String label;
  final double calories;
  final bool isSelected;

  const DailyBarPoint({
    required this.label,
    required this.calories,
    this.isSelected = false,
  });
}

class WeeklyCaloriesBarChart extends StatelessWidget {
  final List<DailyBarPoint> points;
  final double targetCalories;

  const WeeklyCaloriesBarChart({
    super.key,
    required this.points,
    required this.targetCalories,
  });

  @override
  Widget build(BuildContext context) {
    final maxBar = points.fold<double>(
      targetCalories > 0 ? targetCalories : 500,
      (prev, p) => math.max(prev, p.calories),
    );
    final chartMax = maxBar <= 0 ? 100.0 : maxBar * 1.15;
    final targetRatio =
        targetCalories > 0 ? (targetCalories / chartMax).clamp(0.0, 1.0) : 0.0;

    return SizedBox(
      height: 170,
      child: Stack(
        children: [
          if (targetCalories > 0)
            Positioned(
              left: 0,
              right: 0,
              bottom: 26 + (116 * targetRatio),
              child: Row(
                children: [
                  Expanded(
                    child: Container(
                      height: 1,
                      color: Colors.green.shade300,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    'Hedef ${targetCalories.round()}',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: Colors.green.shade800,
                    ),
                  ),
                ],
              ),
            ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: points.map((p) {
              final ratio = (p.calories / chartMax).clamp(0.0, 1.0);
              final isOver = targetCalories > 0 && p.calories > targetCalories;
              final barColor = p.calories <= 0
                  ? Colors.grey.shade200
                  : isOver
                      ? Colors.deepOrange
                      : (p.isSelected
                          ? Colors.green.shade700
                          : Colors.green.shade400);

              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Text(
                        p.calories > 0 ? '${p.calories.round()}' : '-',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: p.isSelected
                              ? FontWeight.bold
                              : FontWeight.w500,
                          color: Colors.grey.shade700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Container(
                        height: 116,
                        alignment: Alignment.bottomCenter,
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 350),
                          width: 24,
                          height: p.calories > 0
                              ? math.max(8.0, 116 * ratio)
                              : 6,
                          decoration: BoxDecoration(
                            color: barColor,
                            borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(8),
                              bottom: Radius.circular(4),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        p.label,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: p.isSelected
                              ? FontWeight.bold
                              : FontWeight.normal,
                          color: p.isSelected
                              ? Colors.green.shade800
                              : Colors.grey.shade700,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}
