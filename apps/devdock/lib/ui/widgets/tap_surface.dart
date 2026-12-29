import 'package:devdock/ui/theme/tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Tappable area with the shared border, hover and keyboard focus ring.
class TapSurface extends StatefulWidget {
  const TapSurface({
    required this.onTap,
    required this.child,
    this.color = Colors.transparent,
    this.borderColor,
    this.radius = AppRadius.control,
    this.minHeight = 48,
    super.key,
  });

  final VoidCallback? onTap;
  final Widget child;
  final Color color;
  final Color? borderColor;
  final double radius;
  final double minHeight;

  @override
  State<TapSurface> createState() => _TapSurfaceState();
}

class _TapSurfaceState extends State<TapSurface> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(widget.radius);
    return Material(
      color: widget.color,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: _focused
            ? BorderSide(color: context.colors.primary, width: 2)
            : widget.borderColor == null
            ? BorderSide.none
            : BorderSide(color: widget.borderColor!),
      ),
      child: InkWell(
        borderRadius: radius,
        onTap: widget.onTap,
        // Touch input also moves focus, but should not show the ring.
        onFocusChange: (focused) => setState(
          () => _focused =
              focused &&
              FocusManager.instance.highlightMode ==
                  FocusHighlightMode.traditional,
        ),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: widget.minHeight),
          child: widget.child,
        ),
      ),
    );
  }
}
