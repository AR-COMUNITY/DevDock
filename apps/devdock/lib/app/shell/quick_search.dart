import 'package:devdock/app/shell/app_section.dart';
import 'package:devdock/ui/theme/app_theme.dart';
import 'package:devdock/ui/theme/tokens.dart';
import 'package:devdock/ui/widgets/controls.dart';
import 'package:devdock/ui/widgets/overlays.dart';
import 'package:devdock/ui/widgets/tap_surface.dart';
import 'package:flutter/foundation.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Jumps to a section by name. Projects join the results in phase 05.
Future<AppSection?> showQuickSearch(BuildContext context) =>
    showAppOverlay<AppSection>(
      context,
      title: 'Go to',
      builder: (_) => const _QuickSearch(),
    );

class _QuickSearch extends StatefulWidget {
  const _QuickSearch();

  @override
  State<_QuickSearch> createState() => _QuickSearchState();
}

class _QuickSearchState extends State<_QuickSearch> {
  String _query = '';

  static List<AppSection> _match(String query) => [
    for (final section in AppSection.values)
      if (section.label.toLowerCase().contains(query.trim().toLowerCase()))
        section,
  ];

  @override
  Widget build(BuildContext context) {
    final matches = _match(_query);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppSearchField(
          hint: 'Search...',
          autofocus: true,
          onChanged: (value) => setState(() => _query = value),
          // Match again: Enter can arrive before the last rebuild.
          onSubmitted: (value) {
            final first = _match(value).firstOrNull;
            if (first != null) Navigator.pop(context, first);
          },
        ),
        const SizedBox(height: AppSpacing.md),
        if (matches.isEmpty)
          Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Text(
              'No results',
              textAlign: TextAlign.center,
              style: TextStyle(color: context.colors.secondary),
            ),
          ),
        for (final section in matches)
          MergeSemantics(
            child: Semantics(
              button: true,
              child: TapSurface(
                onTap: () => Navigator.pop(context, section),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.sm,
                  ),
                  child: Row(
                    children: [
                      Icon(section.icon),
                      const SizedBox(width: AppSpacing.lg),
                      Expanded(child: Text(section.label)),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Looks like a search field but opens the overlay.
class QuickSearchButton extends StatelessWidget {
  const QuickSearchButton({required this.onTap, super.key});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final muted = context.text.bodyMedium?.copyWith(color: colors.secondary);
    return MergeSemantics(
      child: Semantics(
        button: true,
        label: 'Search',
        child: TapSurface(
          onTap: onTap,
          borderColor: colors.border,
          minHeight: controlHeight,
          child: ExcludeSemantics(
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.xs,
              ),
              child: Row(
                children: [
                  const Icon(LucideIcons.search, size: 18),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(child: Text('Search...', style: muted)),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    decoration: BoxDecoration(
                      border: Border.all(color: colors.border),
                      borderRadius: BorderRadius.circular(AppSpacing.xs),
                    ),
                    child: Text(
                      defaultTargetPlatform == TargetPlatform.macOS
                          ? '⌘ K'
                          : 'Ctrl K',
                      style: context.text.labelMedium,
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
