import 'package:devdock/ui/theme/tokens.dart';
import 'package:devdock/ui/widgets/status_badge.dart';
import 'package:devdock/ui/widgets/tap_surface.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// One line of a list: icon, title, subtitle and status. Place it inside
/// `AppCard.rows`. The status moves below the title when space runs out.
class EntryRow extends StatelessWidget {
  const EntryRow({
    required this.leading,
    required this.title,
    this.subtitle,
    this.status,
    this.tone,
    this.trailing,
    this.onTap,
    this.showChevron = true,
    this.isInset = false,
    super.key,
  });

  final Widget leading;
  final String title;
  final String? subtitle;
  final String? status;
  final StatusTone? tone;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool showChevron;

  /// Inside a card that already has padding.
  final bool isInset;

  @override
  Widget build(BuildContext context) {
    final muted = context.text.bodyMedium?.copyWith(
      color: context.colors.secondary,
    );
    final content = Padding(
      padding: isInset
          ? const EdgeInsets.symmetric(vertical: AppSpacing.xs)
          : EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.md,
              trailing == null ? AppSpacing.md : AppSpacing.xs,
              AppSpacing.md,
            ),
      child: Row(
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 40),
            child: Center(widthFactor: 1, child: leading),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: AppSpacing.md,
              runSpacing: AppSpacing.xs,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(title, style: context.text.titleSmall),
                    if (subtitle != null) Text(subtitle!, style: muted),
                  ],
                ),
                if (status != null)
                  ConstrainedBox(
                    // Equal widths keep the dots in one column.
                    constraints: BoxConstraints(
                      minWidth: MediaQuery.textScalerOf(context).scale(84),
                    ),
                    child: StatusBadge(
                      label: status!,
                      tone: tone ?? StatusTone.neutral,
                      style: context.text.bodyMedium,
                    ),
                  ),
              ],
            ),
          ),
          if (trailing != null)
            trailing!
          else if (onTap != null && showChevron) ...[
            const SizedBox(width: AppSpacing.sm),
            const Icon(LucideIcons.chevronRight, size: 20),
          ],
        ],
      ),
    );
    if (onTap == null) return content;
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: TapSurface(onTap: onTap, radius: 0, child: content),
      ),
    );
  }
}

/// Label on the left, value on the right.
class PropertyRow extends StatelessWidget {
  const PropertyRow({
    required this.icon,
    required this.label,
    required this.value,
    this.mono = false,
    this.tone,
    super.key,
  });

  final IconData icon;
  final String label;
  final String value;
  final bool mono;
  final StatusTone? tone;

  @override
  Widget build(BuildContext context) {
    final style = context.text.bodyMedium?.copyWith(
      fontFamily: mono ? AppFonts.mono : null,
    );
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
        child: Row(
          children: [
            Icon(icon, size: 20, color: context.colors.secondary),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                spacing: AppSpacing.lg,
                children: [
                  Text(label, style: context.text.bodyMedium),
                  if (tone == null)
                    Text(value, style: style)
                  else
                    StatusBadge(label: value, tone: tone!, style: style),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Buttons that share the width, or stack when their labels do not fit.
class ActionPair extends StatelessWidget {
  const ActionPair({required this.first, required this.second, super.key});

  final Widget first;
  final Widget second;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.textScalerOf(context).scale(14) > 19) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          first,
          const SizedBox(height: AppSpacing.md),
          second,
        ],
      );
    }
    return Row(
      children: [
        Expanded(child: first),
        const SizedBox(width: AppSpacing.md),
        Expanded(child: second),
      ],
    );
  }
}
