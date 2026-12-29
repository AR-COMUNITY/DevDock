import 'dart:math' as math;

import 'package:devdock/ui/theme/tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Small trend line. The tooltip and label give the unit and range.
class Sparkline extends StatelessWidget {
  const Sparkline({
    required this.values,
    required this.color,
    required this.metric,
    required this.unit,
    this.height = 32,
    super.key,
  });

  final List<double> values;
  final Color color;

  /// What is measured, for example "Build duration".
  final String metric;
  final String unit;
  final double height;

  @override
  Widget build(BuildContext context) {
    if (values.length < 2) {
      return ConstrainedBox(
        constraints: BoxConstraints(minHeight: height),
        child: Align(
          alignment: Alignment.centerLeft,
          heightFactor: 1,
          child: Text(
            'No history',
            style: context.text.bodySmall?.copyWith(
              color: context.colors.secondary,
            ),
          ),
        ),
      );
    }
    final low = values.reduce(math.min).round();
    final high = values.reduce(math.max).round();
    final text = '$metric, last ${values.length}: $low–$high $unit';
    return Tooltip(
      message: text,
      excludeFromSemantics: true,
      child: Semantics(
        label: text,
        child: CustomPaint(
          size: Size(double.infinity, height),
          painter: _SparklinePainter(values, color),
        ),
      ),
    );
  }
}

class _SparklinePainter extends CustomPainter {
  const _SparklinePainter(this.values, this.color);

  final List<double> values;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final low = values.reduce(math.min);
    final range = values.reduce(math.max) - low;
    final path = Path();
    for (final (i, value) in values.indexed) {
      final x = size.width * i / (values.length - 1);
      final y =
          2 + (size.height - 4) * (range == 0 ? .5 : 1 - (value - low) / range);
      i == 0 ? path.moveTo(x, y) : path.lineTo(x, y);
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_SparklinePainter old) =>
      old.color != color || old.values != values;
}
