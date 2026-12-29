import 'package:devdock/ui/theme/tokens.dart';
import 'package:flutter/widgets.dart';

/// Columns for the space left after sidebar and page padding, per docs/UI.md.
int gridColumns(double available) =>
    ((available + AppSpacing.lg) / 336).floor().clamp(1, 4);

/// Sliver grid whose rows take the height of their tallest card, so cards can
/// grow with the text scale. Rows are built lazily.
class SliverCardGrid extends StatelessWidget {
  const SliverCardGrid({
    required this.itemCount,
    required this.itemBuilder,
    super.key,
  });

  final int itemCount;
  final IndexedWidgetBuilder itemBuilder;

  @override
  Widget build(BuildContext context) => SliverLayoutBuilder(
    builder: (context, constraints) {
      final columns = gridColumns(constraints.crossAxisExtent);
      return SliverList.separated(
        itemCount: (itemCount / columns).ceil(),
        separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.lg),
        itemBuilder: (context, row) {
          if (columns == 1) return itemBuilder(context, row);
          return IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var column = 0; column < columns; column++) ...[
                  if (column > 0) const SizedBox(width: AppSpacing.lg),
                  Expanded(
                    child: row * columns + column < itemCount
                        ? itemBuilder(context, row * columns + column)
                        : const SizedBox.shrink(),
                  ),
                ],
              ],
            ),
          );
        },
      );
    },
  );
}
