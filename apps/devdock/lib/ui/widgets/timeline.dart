import 'package:devdock/ui/theme/tokens.dart';
import 'package:devdock/ui/widgets/status_badge.dart';
import 'package:devdock/ui/widgets/tap_surface.dart';
import 'package:material_ui/material_ui.dart';

class TimelineEntry {
  const TimelineEntry({
    required this.title,
    required this.subtitle,
    required this.time,
    required this.tone,
    required this.status,
    this.icon,
    this.onTap,
  });

  final String title;
  final String subtitle;
  final String time;
  final StatusTone tone;

  /// Spoken instead of the colored dot.
  final String status;
  final Widget? icon;
  final VoidCallback? onTap;
}

/// Entries connected by a line, newest first.
class ActivityTimeline extends StatelessWidget {
  const ActivityTimeline({required this.entries, super.key});

  final List<TimelineEntry> entries;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final (index, entry) in entries.indexed)
        _Entry(entry, isFirst: index == 0, isLast: index == entries.length - 1),
    ],
  );
}

class _Entry extends StatelessWidget {
  const _Entry(this.entry, {required this.isFirst, required this.isLast});

  final TimelineEntry entry;
  final bool isFirst;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final muted = context.text.bodyMedium?.copyWith(
      color: context.colors.secondary,
    );
    return MergeSemantics(
      child: Semantics(
        button: entry.onTap != null,
        child: TapSurface(
          onTap: entry.onTap,
          child: CustomPaint(
            painter: _RailPainter(
              dot: entry.tone.color(context.colors),
              line: context.colors.border,
              isFirst: isFirst,
              isLast: isLast,
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.xxxl,
                AppSpacing.sm,
                AppSpacing.xs,
                AppSpacing.sm,
              ),
              child: Row(
                children: [
                  if (entry.icon != null) ...[
                    SizedBox(width: 40, child: Center(child: entry.icon)),
                    const SizedBox(width: AppSpacing.lg),
                  ],
                  Expanded(
                    child: Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      spacing: AppSpacing.md,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              entry.title,
                              semanticsLabel: '${entry.status}: ${entry.title}',
                              style: context.text.titleSmall,
                            ),
                            Text(entry.subtitle, style: muted),
                          ],
                        ),
                        Text(entry.time, style: muted),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RailPainter extends CustomPainter {
  const _RailPainter({
    required this.dot,
    required this.line,
    required this.isFirst,
    required this.isLast,
  });

  final Color dot;
  final Color line;
  final bool isFirst;
  final bool isLast;

  @override
  void paint(Canvas canvas, Size size) {
    const x = 9.0;
    const y = 18.0;
    final paint = Paint()
      ..color = line
      ..strokeWidth = 2;
    if (!isFirst) {
      canvas.drawLine(const Offset(x, 0), const Offset(x, y - 9), paint);
    }
    if (!isLast) {
      canvas.drawLine(const Offset(x, y + 9), Offset(x, size.height), paint);
    }
    canvas.drawCircle(const Offset(x, y), 5, Paint()..color = dot);
  }

  @override
  bool shouldRepaint(_RailPainter old) =>
      old.dot != dot ||
      old.line != line ||
      old.isFirst != isFirst ||
      old.isLast != isLast;
}
