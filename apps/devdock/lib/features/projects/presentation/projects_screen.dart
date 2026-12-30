import 'package:devdock/app/routes.dart';
import 'package:devdock/app/shell/app_section.dart';
import 'package:devdock/app/shell/window_class.dart';
import 'package:devdock/features/common/offline_notice.dart';
import 'package:devdock/features/common/project_look.dart';
import 'package:devdock/features/projects/application/projects_view.dart';
import 'package:devdock/features/projects/application/workspace_providers.dart';
import 'package:devdock/features/projects/presentation/project_actions.dart';
import 'package:devdock/features/projects/presentation/project_form.dart';
import 'package:devdock/features/remote/application/remote.dart';
import 'package:devdock/features/services/presentation/import_projects.dart';
import 'package:devdock/ui/format.dart';
import 'package:devdock/ui/theme/tokens.dart';
import 'package:devdock/ui/widgets/app_card.dart';
import 'package:devdock/ui/widgets/app_icon_button.dart';
import 'package:devdock/ui/widgets/async_panel.dart';
import 'package:devdock/ui/widgets/card_grid.dart';
import 'package:devdock/ui/widgets/controls.dart';
import 'package:devdock/ui/widgets/menus.dart';
import 'package:devdock/ui/widgets/messages.dart';
import 'package:devdock/ui/widgets/overlays.dart';
import 'package:devdock/ui/widgets/page_header.dart';
import 'package:devdock/ui/widgets/page_scroll.dart';
import 'package:devdock/ui/widgets/project_card.dart';
import 'package:devdock/ui/widgets/skeleton.dart';
import 'package:devdock/ui/widgets/tap_surface.dart';
import 'package:devdock_core/devdock_core.dart';
import 'package:devdock_storage/devdock_storage.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

class ProjectsScreen extends ConsumerStatefulWidget {
  const ProjectsScreen(this.workspace, {super.key});

  final WorkspaceId workspace;

  @override
  ConsumerState<ProjectsScreen> createState() => _ProjectsScreenState();
}

class _ProjectsScreenState extends ConsumerState<ProjectsScreen> {
  final _search = TextEditingController();

  WorkspaceId get _workspace => widget.workspace;
  ProjectsViewController get _view =>
      ref.read(projectsViewProvider(_workspace).notifier);

  @override
  void initState() {
    super.initState();
    _search.text =
        ref.read(projectsViewProvider(_workspace)).value?.query ?? '';
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _clear() {
    _search.clear();
    _view.clearFilters();
  }

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(workspaceDataProvider(_workspace));
    final view = ref.watch(projectsViewProvider(_workspace)).value;
    final compact = isCompact(context);
    final window = WindowClass.of(MediaQuery.sizeOf(context).width);
    final loaded = data.value;
    final layout = view?.layoutFor(window) ?? ProjectLayout.grid;
    final gap = compact ? AppSpacing.lg : AppSpacing.xxl;

    return PageScroll(
      memory: '${_workspace.value}/projects',
      onRefresh: ref.read(syncProvider(_workspace).notifier).refresh,
      slivers: [
        SliverList.list(
          children: [
            PageHeader(
              title: AppSection.projects.title,
              subtitle: AppSection.projects.subtitle,
              actions: compact
                  ? [
                      AppIconButton(
                        icon: LucideIcons.plus,
                        label: 'New project',
                        style: IconButtonStyle.filled,
                        onPressed: () => showNewProject(context, _workspace),
                      ),
                    ]
                  : [
                      OutlinedButton.icon(
                        onPressed: () =>
                            showImportProjects(context, _workspace),
                        icon: const Icon(LucideIcons.download),
                        label: const Text('Import'),
                      ),
                      FilledButton.icon(
                        onPressed: () => showNewProject(context, _workspace),
                        icon: const Icon(LucideIcons.plus),
                        label: const Text('New project'),
                      ),
                    ],
            ),
            SizedBox(height: gap),
            OfflineNotice(_workspace),
            if (loaded != null && view != null) ...[
              if (!compact) ...[
                _StatStrip(loaded, view, _view.filterStatus),
                SizedBox(height: gap),
              ],
              _toolbar(loaded, view, window, layout),
              if (compact) ...[
                const SizedBox(height: AppSpacing.md),
                _chips(loaded, view),
              ],
              SizedBox(height: gap),
              if (view.showArchived) ...[
                InlineNotice(
                  icon: LucideIcons.archive,
                  text: 'Archived projects',
                  action: TextButton(
                    onPressed: () => _view.showArchived(false),
                    child: const Text('Show active'),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
              ],
            ],
          ],
        ),
        if (loaded == null || view == null)
          SliverToBoxAdapter(
            child: AsyncPanel(
              value: data,
              name: 'projects',
              skeleton: ProjectCardSkeleton(dense: compact),
              onRetry: () => ref.invalidate(workspaceDataProvider(_workspace)),
              builder: (_) => const SkeletonRows(),
            ),
          )
        else ...[
          _results(loaded, view, layout, compact),
          SliverToBoxAdapter(child: _footer(loaded, view, compact)),
        ],
      ],
    );
  }

  Widget _toolbar(
    WorkspaceData data,
    ProjectsView view,
    WindowClass window,
    ProjectLayout layout,
  ) {
    final search = AppSearchField(
      hint: 'Search projects...',
      controller: _search,
      onChanged: _view.search,
    );
    final toggle = IconSegments(
      segments: const [
        IconSegment(
          value: ProjectLayout.grid,
          icon: LucideIcons.layoutGrid,
          label: 'Grid view',
        ),
        IconSegment(
          value: ProjectLayout.list,
          icon: LucideIcons.list,
          label: 'List view',
        ),
      ],
      value: layout,
      onChanged: (value) => _view.layout(window, value),
    );
    if (window == WindowClass.compact) {
      return Row(
        children: [
          Expanded(child: search),
          const SizedBox(width: AppSpacing.md),
          toggle,
        ],
      );
    }
    final selects = [
      _providerSelect(data, view),
      AppSelect(
        label: 'Sort',
        icon: LucideIcons.arrowUpDown,
        value: view.sort,
        options: _sorts,
        onChanged: _view.sortBy,
      ),
      toggle,
    ];
    if (window == WindowClass.medium ||
        MediaQuery.textScalerOf(context).scale(14) > 19) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          search,
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.md,
            runSpacing: AppSpacing.sm,
            children: selects,
          ),
        ],
      );
    }
    return Row(
      children: [
        Expanded(child: search),
        for (final select in selects) ...[
          const SizedBox(width: AppSpacing.lg),
          select,
        ],
      ],
    );
  }

  static const _sorts = {
    ProjectSort.manual: 'Default order',
    ProjectSort.updated: 'Last updated',
  };

  Map<String?, String> _providers(WorkspaceData data, ProjectsView view) => {
    null: 'All providers',
    for (final provider in {
      for (final connection in data.connections) connection.provider,
      // Keeps the active filter visible after its account is gone.
      ?view.provider,
    })
      provider: providerLabel(provider),
  };

  Widget _providerSelect(WorkspaceData data, ProjectsView view) => AppSelect(
    label: 'Provider',
    icon: LucideIcons.layers,
    value: view.provider,
    options: _providers(data, view),
    onChanged: _view.filterProvider,
  );

  Widget _chips(WorkspaceData data, ProjectsView view) {
    final counts = _statusCounts(data);
    final more = [
      if (view.provider case final provider?) providerLabel(provider),
      if (view.sort != ProjectSort.manual) _sorts[view.sort]!,
    ];
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (final status in [null, ...ProjectsView.statuses]) ...[
            FilterPill(
              label: status == null ? 'All' : statusLook(status).$1,
              count: counts[status] ?? 0,
              selected: view.status == status,
              onTap: () => _view.filterStatus(status),
            ),
            const SizedBox(width: AppSpacing.sm),
          ],
          FilterPill(
            label: more.isEmpty ? 'More' : more.join(', '),
            selected: more.isNotEmpty,
            onTap: () => showAppOverlay<void>(
              context,
              title: 'Sort and filter',
              builder: (_) => _MoreFilters(_workspace),
            ),
          ),
        ],
      ),
    );
  }

  Widget _results(
    WorkspaceData data,
    ProjectsView view,
    ProjectLayout layout,
    bool compact,
  ) {
    final projects = view.apply(data);
    final time = watchTime(ref);
    if (projects.isEmpty) {
      return SliverToBoxAdapter(
        child: view.hasFilters
            ? StateMessage(
                icon: LucideIcons.searchX,
                title: 'No matching projects',
                message: 'Try another search or remove the filters.',
                action: OutlinedButton(
                  onPressed: _clear,
                  child: const Text('Clear filters'),
                ),
              )
            : StateMessage(
                icon: LucideIcons.folder,
                title: view.showArchived
                    ? 'No archived projects'
                    : 'No projects yet',
                message: view.showArchived
                    ? null
                    : 'Create one, or import it from a connected service.',
              ),
      );
    }
    final denied = ref.watch(
      syncProvider(_workspace).select((sync) => sync.denied),
    );
    VoidCallback open(ProjectData project) => () {
      final location = defaultProjectLocation(_workspace, project);
      if (location != null) context.go(location);
    };
    if (layout == ProjectLayout.grid) {
      return SliverCardGrid(
        itemCount: projects.length,
        itemBuilder: (context, index) {
          final project = projects[index];
          return ProjectCard(
            key: ValueKey(project.project.id),
            project: projectSummary(
              project,
              time,
              denied: denied[project.main?.buildLink?.resource.id],
            ),
            dense: compact,
            onOpen: open(project),
            onPin: () => togglePin(context, ref, project.project),
            menu: projectMenu(context, ref, project.project),
          );
        },
      );
    }
    return SliverList.builder(
      itemCount: projects.length,
      itemBuilder: (context, index) {
        final project = projects[index];
        return _ListFrame(
          key: ValueKey(project.project.id),
          isFirst: index == 0,
          isLast: index == projects.length - 1,
          child: ProjectRow(
            project: projectSummary(
              project,
              time,
              avatarSize: 40,
              denied: denied[project.main?.buildLink?.resource.id],
            ),
            onOpen: open(project),
            onPin: () => togglePin(context, ref, project.project),
            menu: projectMenu(context, ref, project.project),
          ),
        );
      },
    );
  }

  Widget _footer(WorkspaceData data, ProjectsView view, bool compact) {
    final archived = data.projects.length - data.active.length;
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.xxl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (compact && !view.showArchived)
            FilledButton.icon(
              onPressed: () => showImportProjects(context, _workspace),
              icon: const Icon(LucideIcons.download),
              label: const Text('Import project'),
            ),
          if (archived > 0 && !view.showArchived)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: () => _view.showArchived(true),
                icon: const Icon(LucideIcons.archive),
                label: Text('Archived ($archived)'),
              ),
            ),
        ],
      ),
    );
  }
}

/// Projects per status of their latest build. The null key counts all.
Map<RemoteStatus?, int> _statusCounts(WorkspaceData data) {
  final counts = <RemoteStatus?, int>{null: data.active.length};
  for (final project in data.active) {
    if (project.main?.latest?.status case final status?) {
      counts[status] = (counts[status] ?? 0) + 1;
    }
  }
  return counts;
}

/// One lazily built part of a bordered list.
class _ListFrame extends StatelessWidget {
  const _ListFrame({
    required this.isFirst,
    required this.isLast,
    required this.child,
    super.key,
  });

  final bool isFirst;
  final bool isLast;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    const radius = Radius.circular(AppRadius.card);
    final shape = BorderRadius.vertical(
      top: isFirst ? radius : Radius.zero,
      bottom: isLast ? radius : Radius.zero,
    );
    // Overlaps the next part, so neighbours share one line.
    return Align(
      heightFactor: 1,
      child: Container(
        decoration: BoxDecoration(color: colors.border, borderRadius: shape),
        padding: EdgeInsets.fromLTRB(1, isFirst ? 1 : 0, 1, 1),
        child: Material(
          color: colors.surface,
          clipBehavior: Clip.antiAlias,
          borderRadius: BorderRadius.vertical(
            top: isFirst
                ? const Radius.circular(AppRadius.card - 1)
                : Radius.zero,
            bottom: isLast
                ? const Radius.circular(AppRadius.card - 1)
                : Radius.zero,
          ),
          child: child,
        ),
      ),
    );
  }
}

/// Counts that also filter.
class _StatStrip extends StatelessWidget {
  const _StatStrip(this.data, this.view, this.onSelect);

  final WorkspaceData data;
  final ProjectsView view;
  final ValueChanged<RemoteStatus?> onSelect;

  @override
  Widget build(BuildContext context) {
    final counts = _statusCounts(data);
    final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
    Widget stat(RemoteStatus? status) {
      final count = counts[status] ?? 0;
      final (label, tone) = statusLook(status);
      return MergeSemantics(
        child: Semantics(
          button: true,
          selected: view.status == status,
          child: TapSurface(
            color: status != null && view.status == status
                ? context.colors.elevated
                : Colors.transparent,
            onTap: () => onSelect(status),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.md,
              ),
              child: Row(
                children: [
                  if (status == null)
                    const Icon(LucideIcons.layers, size: 24)
                  else
                    Container(
                      width: 10,
                      height: 10,
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      decoration: BoxDecoration(
                        color: tone.color(context.colors),
                        shape: BoxShape.circle,
                      ),
                    ),
                  const SizedBox(width: AppSpacing.md),
                  Text('$count', style: context.text.headlineSmall),
                  const SizedBox(width: AppSpacing.sm),
                  Flexible(
                    child: Text(
                      status == null ? 'Projects' : label,
                      style: context.text.bodyMedium?.copyWith(
                        color: context.colors.secondary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.xs),
      child: LayoutBuilder(
        builder: (context, constraints) {
          // Two by two when four columns are too narrow for the labels.
          final rows = constraints.maxWidth / scale < 560
              ? const [
                  [null, RemoteStatus.ready],
                  [RemoteStatus.building, RemoteStatus.failed],
                ]
              : const [
                  [null, ...ProjectsView.statuses],
                ];
          return Column(
            children: [
              for (final row in rows)
                Row(
                  children: [
                    for (final (index, status) in row.indexed) ...[
                      if (index > 0)
                        Container(
                          width: 1,
                          height: 32,
                          color: context.colors.border,
                          margin: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.xs,
                          ),
                        ),
                      Expanded(child: stat(status)),
                    ],
                  ],
                ),
            ],
          );
        },
      ),
    );
  }
}

/// The toolbar of wide windows as a sheet.
class _MoreFilters extends ConsumerWidget {
  const _MoreFilters(this.workspace);

  final WorkspaceId workspace;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(workspaceDataProvider(workspace)).value;
    final view = ref.watch(projectsViewProvider(workspace)).value;
    final controller = ref.read(projectsViewProvider(workspace).notifier);
    if (data == null || view == null) return const SizedBox.shrink();
    Widget group(String title, List<Widget> pills) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: context.text.labelLarge),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: pills,
        ),
        const SizedBox(height: AppSpacing.xl),
      ],
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        group('Sort', [
          for (final MapEntry(:key, value: label)
              in _ProjectsScreenState._sorts.entries)
            FilterPill(
              label: label,
              selected: view.sort == key,
              onTap: () => controller.sortBy(key),
            ),
        ]),
        group('Provider', [
          FilterPill(
            label: 'All providers',
            selected: view.provider == null,
            onTap: () => controller.filterProvider(null),
          ),
          for (final provider in {
            for (final connection in data.connections) connection.provider,
          })
            FilterPill(
              label: providerLabel(provider),
              selected: view.provider == provider,
              onTap: () => controller.filterProvider(provider),
            ),
        ]),
        FilledButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Done'),
        ),
      ],
    );
  }
}
