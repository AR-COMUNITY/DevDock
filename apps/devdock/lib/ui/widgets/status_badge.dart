import 'package:devdock/ui/theme/tokens.dart';
import 'package:material_ui/material_ui.dart';

enum StatusTone {
  success,
  building,
  warning,
  error,

  /// No current information, such as Unknown, Stale or No deployment. Drawn
  /// as a ring so it never looks like a real result.
  neutral;

  Color color(AppColors colors) => switch (this) {
    success => colors.success,
    building => colors.building,
    warning => colors.warning,
    error => colors.error,
    neutral => colors.secondary,
  };
}

/// Status dot, always followed by its text.
class StatusBadge extends StatelessWidget {
  const StatusBadge({
    required this.label,
    required this.tone,
    this.style,
    this.contained = false,
    this.semanticsLabel,
    super.key,
  });

  final String label;
  final StatusTone tone;
  final TextStyle? style;

  /// Spoken instead of [label], when only the color tells the status.
  final String? semanticsLabel;

  /// Pill background, used next to a title.
  final bool contained;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final color = tone.color(colors);
    final badge = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: tone == StatusTone.neutral ? null : color,
            border: Border.all(color: color, width: 1.5),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Flexible(
          child: Text(
            label,
            semanticsLabel: semanticsLabel,
            style: style ?? context.text.labelLarge,
          ),
        ),
      ],
    );
    if (!contained) return badge;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: colors.elevated,
        borderRadius: BorderRadius.circular(AppSpacing.xxxl),
      ),
      child: badge,
    );
  }
}
