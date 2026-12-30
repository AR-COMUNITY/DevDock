import 'package:devdock/ui/theme/tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Two stacked white diamonds followed by the product name.
class BrandMark extends StatelessWidget {
  const BrandMark({this.showName = true, super.key});

  final bool showName;

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'DevDock',
    container: true,
    excludeSemantics: true,
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        CustomPaint(
          size: const Size(32, 28),
          painter: _DiamondsPainter(context.colors.primary),
        ),
        if (showName) ...[
          const SizedBox(width: 12),
          Flexible(
            // Shrinks with large text instead of breaking the name.
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                'DevDock',
                style: context.text.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ],
    ),
  );
}

class _DiamondsPainter extends CustomPainter {
  const _DiamondsPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;
    final w = size.width;
    final h = size.height;
    final top = Path()
      ..moveTo(w / 2, 1)
      ..lineTo(w - 1, h * .34)
      ..lineTo(w / 2, h * .67)
      ..lineTo(1, h * .34)
      ..close();
    // Only the part of the lower diamond that the upper one leaves visible.
    final bottom = Path()
      ..moveTo(w * .17, h * .54)
      ..lineTo(1, h * .64)
      ..lineTo(w / 2, h - 1)
      ..lineTo(w - 1, h * .64)
      ..lineTo(w * .83, h * .54);
    canvas
      ..drawPath(top, paint)
      ..drawPath(bottom, paint);
  }

  @override
  bool shouldRepaint(_DiamondsPainter old) => old.color != color;
}
