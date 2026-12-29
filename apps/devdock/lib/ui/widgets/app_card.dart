import 'package:devdock/ui/theme/tokens.dart';
import 'package:devdock/ui/widgets/tap_surface.dart';
import 'package:material_ui/material_ui.dart';

/// Bordered panel. With [onTap] the whole card is one target, and buttons
/// inside it keep their own taps.
class AppCard extends StatelessWidget {
  const AppCard({
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.all(AppSpacing.lg),
    super.key,
  });

  /// Rows separated by lines, like the lists in the references.
  factory AppCard.rows({required List<Widget> children, Key? key}) => AppCard(
    key: key,
    padding: EdgeInsets.zero,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (index, child) in children.indexed) ...[
          if (index > 0) const Divider(),
          child,
        ],
      ],
    ),
  );

  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final content = Padding(padding: padding, child: child);
    if (onTap != null) {
      return TapSurface(
        onTap: onTap,
        color: colors.surface,
        borderColor: colors.border,
        radius: AppRadius.card,
        child: content,
      );
    }
    return Material(
      color: colors.surface,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.card),
        side: BorderSide(color: colors.border),
      ),
      child: content,
    );
  }
}
