import 'package:devdock/ui/theme/app_theme.dart';
import 'package:devdock/ui/theme/tokens.dart';
import 'package:devdock/ui/widgets/tap_surface.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Search input with a clear button.
class AppSearchField extends StatefulWidget {
  const AppSearchField({
    required this.hint,
    required this.onChanged,
    this.controller,
    this.autofocus = false,
    this.onSubmitted,
    super.key,
  });

  final String hint;
  final ValueChanged<String> onChanged;
  final TextEditingController? controller;
  final bool autofocus;
  final ValueChanged<String>? onSubmitted;

  @override
  State<AppSearchField> createState() => _AppSearchFieldState();
}

class _AppSearchFieldState extends State<AppSearchField> {
  TextEditingController? _own;

  TextEditingController get _controller =>
      widget.controller ?? (_own ??= TextEditingController());

  @override
  void dispose() {
    _own?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final iconSize = BoxConstraints(minWidth: 44, minHeight: controlHeight);
    return ValueListenableBuilder(
      valueListenable: _controller,
      builder: (context, value, _) => TextField(
        controller: _controller,
        autofocus: widget.autofocus,
        autocorrect: false,
        style: context.text.bodyMedium,
        textInputAction: TextInputAction.search,
        onChanged: widget.onChanged,
        onSubmitted: widget.onSubmitted,
        decoration: InputDecoration(
          hintText: widget.hint,
          prefixIcon: const Icon(LucideIcons.search, size: 20),
          prefixIconConstraints: iconSize,
          suffixIconConstraints: iconSize,
          suffixIcon: value.text.isEmpty
              ? null
              : IconButton(
                  tooltip: 'Clear search',
                  icon: const Icon(LucideIcons.x, size: 18),
                  onPressed: () {
                    _controller.clear();
                    widget.onChanged('');
                  },
                ),
        ),
      ),
    );
  }
}

/// Labelled text input for forms.
class AppTextField extends StatelessWidget {
  const AppTextField({
    required this.label,
    this.controller,
    this.hint,
    this.helper,
    this.error,
    this.enabled = true,
    this.obscure = false,
    this.mono = false,
    this.autofocus = false,
    this.onChanged,
    this.onSubmitted,
    super.key,
  });

  final String label;
  final TextEditingController? controller;
  final String? hint;
  final String? helper;
  final String? error;
  final bool enabled;
  final bool obscure;
  final bool mono;
  final bool autofocus;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: context.text.labelLarge),
        const SizedBox(height: AppSpacing.sm),
        TextField(
          controller: controller,
          enabled: enabled,
          obscureText: obscure,
          autocorrect: !obscure && !mono,
          enableSuggestions: !obscure && !mono,
          autofocus: autofocus,
          onChanged: onChanged,
          onSubmitted: onSubmitted,
          style: context.text.bodyMedium?.copyWith(
            fontFamily: mono ? AppFonts.mono : null,
            color: enabled ? null : context.colors.secondary,
          ),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: context.text.bodyMedium?.copyWith(
              fontFamily: mono ? AppFonts.mono : null,
              color: context.colors.secondary,
            ),
            helperText: helper,
            helperMaxLines: 3,
            errorText: error,
          ),
        ),
      ],
    ),
  );
}

/// Filter pill with an optional count, such as "Failed 1".
class FilterPill extends StatelessWidget {
  const FilterPill({
    required this.label,
    required this.selected,
    required this.onTap,
    this.count,
    super.key,
  });

  final String label;
  final int? count;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final color = selected ? colors.onPrimary : colors.primary;
    return MergeSemantics(
      child: Semantics(
        button: true,
        selected: selected,
        child: TapSurface(
          onTap: onTap,
          color: selected ? colors.primary : Colors.transparent,
          borderColor: selected ? colors.primary : colors.border,
          radius: 24,
          minHeight: controlHeight,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: AppSpacing.sm,
            ),
            child: Center(
              widthFactor: 1,
              heightFactor: 1,
              child: Text.rich(
                TextSpan(
                  text: label,
                  children: [
                    if (count != null)
                      TextSpan(
                        text: '  $count',
                        style: selected
                            ? null
                            : TextStyle(color: colors.secondary),
                      ),
                  ],
                ),
                style: context.text.labelLarge?.copyWith(
                  color: color,
                  fontWeight: selected ? FontWeight.w600 : null,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class IconSegment<T> {
  const IconSegment({
    required this.value,
    required this.icon,
    required this.label,
  });

  final T value;
  final IconData icon;
  final String label;
}

/// Small icon switch, such as grid or list.
class IconSegments<T> extends StatelessWidget {
  const IconSegments({
    required this.segments,
    required this.value,
    required this.onChanged,
    super.key,
  });

  final List<IconSegment<T>> segments;
  final T value;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    // The references use a white selection on mobile and gray on desktop.
    final compact = MediaQuery.sizeOf(context).width < 600;
    final fill = compact ? colors.primary : colors.border;
    final onFill = compact ? colors.onPrimary : colors.primary;
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border.all(color: colors.border),
        borderRadius: BorderRadius.circular(AppRadius.control),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final segment in segments)
            Tooltip(
              message: segment.label,
              excludeFromSemantics: true,
              child: Semantics(
                button: true,
                inMutuallyExclusiveGroup: true,
                selected: segment.value == value,
                label: segment.label,
                child: SizedBox(
                  width: controlHeight,
                  child: TapSurface(
                    onTap: () => onChanged(segment.value),
                    minHeight: controlHeight,
                    child: Container(
                      margin: const EdgeInsets.all(3),
                      height: controlHeight - 6,
                      decoration: BoxDecoration(
                        color: segment.value == value ? fill : null,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Icon(
                        segment.icon,
                        size: 18,
                        color: segment.value == value ? onFill : null,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Shows the state only: the row around it is the target and
/// speaks for it.
class SwitchMark extends StatelessWidget {
  const SwitchMark({required this.on, super.key});

  final bool on;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return AnimatedContainer(
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 150),
      width: 44,
      height: 26,
      padding: const EdgeInsets.all(3),
      alignment: on ? Alignment.centerRight : Alignment.centerLeft,
      decoration: BoxDecoration(
        color: on
            ? colors.success
            : colors.secondary.withValues(alpha: dark ? .4 : .8),
        borderRadius: BorderRadius.circular(13),
      ),
      child: const DecoratedBox(
        decoration: BoxDecoration(color: Colors.white, shape: BoxShape.circle),
        child: SizedBox.square(dimension: 20),
      ),
    );
  }
}
