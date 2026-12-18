import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../models/telemetry_models.dart';
import '../utils/formatters.dart';

class TelemetryChart extends StatelessWidget {
  const TelemetryChart({
    super.key,
    required this.readings,
    required this.title,
    required this.unit,
    required this.lineColor,
    required this.fillColor,
    required this.valueSelector,
  });

  /// Chronologically sorted readings (oldest -> newest).
  final List<TelemetryRecord> readings;
  final String title;
  final String unit;
  final Color lineColor;
  final Color fillColor;
  final double Function(TelemetryRecord record) valueSelector;

  @override
  Widget build(BuildContext context) {
    final values = readings.map(valueSelector).toList();
    final minVal = values.isEmpty ? 0.0 : values.reduce(math.min);
    final maxVal = values.isEmpty ? 0.0 : values.reduce(math.max);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF111827),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF1F2937)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  color: lineColor,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                title,
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
              ),
              const Spacer(),
              if (values.isNotEmpty)
                Text(
                  'Min ${minVal.toStringAsFixed(1)}$unit  •  Max ${maxVal.toStringAsFixed(1)}$unit',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Colors.grey.shade400,
                      ),
                ),
            ],
          ),
          const SizedBox(height: 14),
          if (values.isEmpty)
            SizedBox(
              height: 120,
              child: Center(
                child: Text(
                  'No readings recorded yet',
                  style: TextStyle(color: Colors.grey.shade500),
                ),
              ),
            )
          else ...[
            SizedBox(
              height: 130,
              width: double.infinity,
              child: CustomPaint(
                painter: _LineChartPainter(
                  values: values,
                  lineColor: lineColor,
                  fillColor: fillColor,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  formatTimestamp(readings.first.recordedAt),
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Colors.grey.shade500,
                      ),
                ),
                Text(
                  '${readings.length} pts',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Colors.grey.shade500,
                      ),
                ),
                Text(
                  formatTimestamp(readings.last.recordedAt),
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Colors.grey.shade500,
                      ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _LineChartPainter extends CustomPainter {
  _LineChartPainter({
    required this.values,
    required this.lineColor,
    required this.fillColor,
  });

  final List<double> values;
  final Color lineColor;
  final Color fillColor;

  @override
  void paint(Canvas canvas, Size size) {
    final gridPaint = Paint()
      ..color = const Color(0xFF1F2937)
      ..strokeWidth = 1;

    for (var i = 0; i <= 3; i++) {
      final y = size.height * (i / 3);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    if (values.isEmpty) return;

    final rawMin = values.reduce(math.min);
    final rawMax = values.reduce(math.max);
    final range = (rawMax - rawMin).abs();
    final pad = range < 0.5 ? 1.0 : range * 0.15;
    final minY = rawMin - pad;
    final maxY = rawMax + pad;
    final spanY = math.max(maxY - minY, 0.001);

    final points = <Offset>[];
    for (var i = 0; i < values.length; i++) {
      final x = values.length == 1
          ? size.width / 2
          : (i / (values.length - 1)) * size.width;
      final normalized = (values[i] - minY) / spanY;
      final y = size.height - (normalized * size.height);
      points.add(Offset(x, y));
    }

    if (points.length >= 2) {
      final linePath = Path()..moveTo(points.first.dx, points.first.dy);
      for (var i = 1; i < points.length; i++) {
        linePath.lineTo(points[i].dx, points[i].dy);
      }

      final fillPath = Path.from(linePath)
        ..lineTo(points.last.dx, size.height)
        ..lineTo(points.first.dx, size.height)
        ..close();

      final fillPaint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [fillColor, Colors.transparent],
        ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));

      canvas.drawPath(fillPath, fillPaint);

      final strokePaint = Paint()
        ..color = lineColor
        ..strokeWidth = 2.4
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;

      canvas.drawPath(linePath, strokePaint);
    }

    // Highlight latest point
    final last = points.last;
    canvas.drawCircle(last, 5, Paint()..color = lineColor);
    canvas.drawCircle(last, 2.5, Paint()..color = const Color(0xFF0B1220));
  }

  @override
  bool shouldRepaint(covariant _LineChartPainter oldDelegate) {
    return oldDelegate.values != values ||
        oldDelegate.lineColor != lineColor ||
        oldDelegate.fillColor != fillColor;
  }
}
