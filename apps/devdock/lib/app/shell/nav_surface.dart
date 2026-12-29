import 'package:devdock/app/theme.dart';
import 'package:material_ui/material_ui.dart';

/// Tappable navigation target: 48 dp minimum, white focus ring, one label
/// with a selected state for screen readers.
class NavSurface extends StatefulWidget {
  const NavSurface({
    required this.label,
    required this.selected,
    required this.onTap,
    required this.child,
    this.color = Colors.transparent,
    super.key,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final Color color;
  final Widget child;

  @override
  State<NavSurface> createState() => _NavSurfaceState();
}

class _NavSurfaceState extends State<NavSurface> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(8);
    return MergeSemantics(
      child: Semantics(
        button: true,
        selected: widget.selected,
        label: widget.label,
        child: Material(
          color: widget.color,
          shape: RoundedRectangleBorder(
            borderRadius: radius,
            side: _focused
                ? const BorderSide(color: ShellColors.primary, width: 2)
                : BorderSide.none,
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
              constraints: const BoxConstraints(minHeight: 48),
              child: ExcludeSemantics(child: widget.child),
            ),
          ),
        ),
      ),
    );
  }
}
