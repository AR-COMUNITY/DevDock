import 'package:devdock/ui/theme/tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Page title with actions. Actions move below the title when space runs out.
class PageHeader extends StatelessWidget {
  const PageHeader({
    required this.title,
    this.subtitle,
    this.actions = const [],
    super.key,
  });

  final String title;

  /// Only shown on compact windows, as in the references.
  final String? subtitle;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final compact = MediaQuery.sizeOf(context).width < 600;
    final heading = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(
            title,
            style: compact
                ? context.text.headlineSmall
                : context.text.headlineMedium,
          ),
        ),
        if (compact && subtitle != null)
          Text(
            subtitle!,
            style: context.text.bodyMedium?.copyWith(
              color: context.colors.secondary,
            ),
          ),
      ],
    );
    if (actions.isEmpty) return heading;
    if (compact) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: heading),
          const SizedBox(width: AppSpacing.md),
          ...actions,
        ],
      );
    }
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: AppSpacing.lg,
      runSpacing: AppSpacing.md,
      children: [
        heading,
        Wrap(
          spacing: AppSpacing.md,
          runSpacing: AppSpacing.sm,
          children: actions,
        ),
      ],
    );
  }
}
