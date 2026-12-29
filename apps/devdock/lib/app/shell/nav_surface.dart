import 'package:devdock/ui/widgets/tap_surface.dart';
import 'package:material_ui/material_ui.dart';

/// Navigation target: one label with a selected state for screen readers.
class NavSurface extends StatelessWidget {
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
  Widget build(BuildContext context) => MergeSemantics(
    child: Semantics(
      button: true,
      selected: selected,
      label: label,
      child: TapSurface(
        color: color,
        onTap: onTap,
        child: ExcludeSemantics(child: child),
      ),
    ),
  );
}
