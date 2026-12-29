import 'package:devdock/ui/theme/tokens.dart';
import 'package:devdock/ui/widgets/app_card.dart';
import 'package:material_ui/material_ui.dart';

/// Pulses its [SkeletonBox] children and announces loading once.
class Skeleton extends StatefulWidget {
  const Skeleton({required this.child, super.key});

  final Widget child;

  @override
  State<Skeleton> createState() => _SkeletonState();
}

class _SkeletonState extends State<Skeleton>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );
  late final _opacity = Tween<double>(begin: 1, end: .5).animate(_controller);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller
        ..stop()
        ..value = 0;
    } else if (!_controller.isAnimating) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Loading',
    container: true,
    excludeSemantics: true,
    child: FadeTransition(opacity: _opacity, child: widget.child),
  );
}

class SkeletonBox extends StatelessWidget {
  const SkeletonBox({this.width, this.height = 14, this.radius = 4, super.key});

  final double? width;
  final double height;
  final double radius;

  @override
  Widget build(BuildContext context) => Container(
    width: width,
    height: height,
    decoration: BoxDecoration(
      color: context.colors.border,
      borderRadius: BorderRadius.circular(radius),
    ),
  );
}

/// Placeholder with the geometry of a list of rows.
class SkeletonRows extends StatelessWidget {
  const SkeletonRows({this.count = 3, super.key});

  final int count;

  @override
  Widget build(BuildContext context) => Skeleton(
    child: AppCard.rows(
      children: [
        for (var i = 0; i < count; i++)
          const Padding(
            padding: EdgeInsets.all(AppSpacing.lg),
            child: Row(
              children: [
                SkeletonBox(width: 40, height: 40, radius: AppRadius.control),
                SizedBox(width: AppSpacing.lg),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SkeletonBox(width: 120),
                      SizedBox(height: AppSpacing.sm),
                      SkeletonBox(width: 80, height: 12),
                    ],
                  ),
                ),
                SkeletonBox(width: 56, height: 12),
              ],
            ),
          ),
      ],
    ),
  );
}
