import 'package:devdock/ui/theme/tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Heading of a group, with an optional count or link at the end.
class SectionTitle extends StatelessWidget {
  const SectionTitle(this.title, {this.trailing, this.action, super.key});

  final String title;
  final String? trailing;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Semantics(
          header: true,
          child: Text(title, style: context.text.titleMedium),
        ),
      ),
      if (trailing != null)
        Text(
          trailing!,
          style: context.text.bodyMedium?.copyWith(
            color: context.colors.secondary,
          ),
        ),
      ?action,
    ],
  );
}
