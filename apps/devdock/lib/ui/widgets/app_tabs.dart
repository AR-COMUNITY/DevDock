import 'package:devdock/ui/theme/tokens.dart';
import 'package:devdock/ui/widgets/tap_surface.dart';
import 'package:material_ui/material_ui.dart';

/// Underlined tabs. The row scrolls when the labels do not fit.
class AppTabs<T> extends StatelessWidget {
  const AppTabs({
    required this.tabs,
    required this.value,
    required this.onChanged,
    super.key,
  });

  final Map<T, String> tabs;
  final T value;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: colors.border)),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            for (final MapEntry(:key, value: label) in tabs.entries)
              MergeSemantics(
                child: Semantics(
                  button: true,
                  inMutuallyExclusiveGroup: true,
                  selected: key == value,
                  child: TapSurface(
                    radius: 0,
                    onTap: () => onChanged(key),
                    child: Container(
                      constraints: const BoxConstraints(minHeight: 48),
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.lg,
                        vertical: AppSpacing.sm,
                      ),
                      decoration: BoxDecoration(
                        border: Border(
                          bottom: BorderSide(
                            color: key == value
                                ? colors.primary
                                : Colors.transparent,
                            width: 3,
                          ),
                        ),
                      ),
                      child: Center(
                        widthFactor: 1,
                        heightFactor: 1,
                        child: Text(
                          label,
                          style: key == value
                              ? context.text.titleSmall
                              : context.text.labelLarge?.copyWith(
                                  color: colors.secondary,
                                ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
