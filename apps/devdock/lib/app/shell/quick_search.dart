import 'package:devdock/app/routes.dart';
import 'package:devdock/app/shell/app_section.dart';
import 'package:devdock/features/common/project_look.dart';
import 'package:devdock/features/projects/application/workspace_providers.dart';
import 'package:devdock/ui/theme/app_theme.dart';
import 'package:devdock/ui/theme/tokens.dart';
import 'package:devdock/ui/widgets/controls.dart';
import 'package:devdock/ui/widgets/overlays.dart';
import 'package:devdock/ui/widgets/tap_surface.dart';
import 'package:devdock_core/devdock_core.dart';
import 'package:devdock_storage/devdock_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Finds a section or project by name. Resolves to its location.
Future<String?> showQuickSearch(BuildContext context, WorkspaceId workspace) =>
    showAppOverlay<String>(
      context,
      title: 'Go to',
      builder: (_) => _QuickSearch(workspace),
    );

typedef _Match = ({String label, Widget icon, String location});

class _QuickSearch extends ConsumerStatefulWidget {
  const _QuickSearch(this.workspace);

  final WorkspaceId workspace;

  @override
  ConsumerState<_QuickSearch> createState() => _QuickSearchState();
}

class _QuickSearchState extends ConsumerState<_QuickSearch> {
  static const _maxProjects = 8;

  String _query = '';

  List<_Match> _match(String query) {
    final words = query.trim().toLowerCase();
    bool matches(String text) => text.toLowerCase().contains(words);
    final data = ref.read(workspaceDataProvider(widget.workspace)).value;
    return [
      for (final section in AppSection.values)
        if (matches(section.label))
          (
            label: section.label,
            icon: Icon(section.icon),
            location: sectionLocation(widget.workspace, section),
          ),
      // The full list belongs to the Projects screen.
      if (words.isNotEmpty)
        for (final project
            in (data?.active ?? const <ProjectData>[])
                .where((p) => matches(p.project.name))
                .take(_maxProjects))
          if (defaultProjectLocation(widget.workspace, project)
              case final location?)
            (
              label: project.project.name,
              icon: projectAvatar(project.project, size: 24),
              location: location,
            ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(workspaceDataProvider(widget.workspace));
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
            if (first != null) Navigator.pop(context, first.location);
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
        for (final match in matches)
          MergeSemantics(
            child: Semantics(
              button: true,
              child: TapSurface(
                onTap: () => Navigator.pop(context, match.location),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.sm,
                  ),
                  child: Row(
                    children: [
                      match.icon,
                      const SizedBox(width: AppSpacing.lg),
                      Expanded(child: Text(match.label)),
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
