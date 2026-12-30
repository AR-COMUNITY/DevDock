import 'package:devdock/app/providers.dart';
import 'package:devdock/app/shell/window_class.dart';
import 'package:devdock_core/devdock_core.dart';
import 'package:devdock_storage/devdock_storage.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

enum ProjectSort { manual, updated }

enum ProjectLayout { grid, list }

/// How the Projects screen of one workspace looks. Everything but the search
/// text is remembered.
final class ProjectsView {
  const ProjectsView({
    this.query = '',
    this.status,
    this.provider,
    this.sort = ProjectSort.manual,
    this.showArchived = false,
    this._layouts = const {},
  });

  /// The statuses that can be filtered on.
  static const statuses = [
    RemoteStatus.ready,
    RemoteStatus.building,
    RemoteStatus.failed,
  ];

  final String query;
  final RemoteStatus? status;
  final String? provider;
  final ProjectSort sort;
  final bool showArchived;
  final Map<WindowClass, ProjectLayout> _layouts;

  ProjectLayout layoutFor(WindowClass window) =>
      _layouts[window] ?? ProjectLayout.grid;

  bool get hasFilters =>
      query.trim().isNotEmpty || status != null || provider != null;

  List<ProjectData> apply(WorkspaceData data) {
    final words = query.trim().toLowerCase();
    final result = [
      for (final project in data.projects)
        if ((project.project.archivedAt != null) == showArchived &&
            (status == null || project.main?.latest?.status == status) &&
            (provider == null || _uses(project, provider!)) &&
            (words.isEmpty || _matches(project, words)))
          project,
    ];
    if (sort == ProjectSort.updated) {
      final order = {for (final (index, p) in result.indexed) p: index};
      result.sort((a, b) {
        final left = a.main?.latest?.startedAt;
        final right = b.main?.latest?.startedAt;
        // Projects without a build go last, in their saved order.
        final byTime = left == null || right == null
            ? (left == null ? 1 : 0) - (right == null ? 1 : 0)
            : right.compareTo(left);
        return byTime != 0 ? byTime : order[a]! - order[b]!;
      });
    }
    return result;
  }

  static bool _uses(ProjectData project, String provider) => project
      .environments
      .any((e) => e.links.any((l) => l.connection.provider == provider));

  static bool _matches(ProjectData data, String words) => [
    data.project.name,
    data.project.domain,
    data.main?.linkOf('source')?.resource.safeName,
  ].any((text) => text != null && text.toLowerCase().contains(words));
}

final projectsViewProvider =
    AsyncNotifierProvider.family<
      ProjectsViewController,
      ProjectsView,
      WorkspaceId
    >(ProjectsViewController.new);

class ProjectsViewController extends AsyncNotifier<ProjectsView> {
  ProjectsViewController(this._workspace);

  final WorkspaceId _workspace;

  PreferenceRepository get _preferences =>
      PreferenceRepository(ref.read(databaseProvider));

  @override
  Future<ProjectsView> build() async {
    final saved = await PreferenceRepository(ref.watch(databaseProvider))
        .load(_workspace);
    String? value(String key) => saved[(PreferenceRepository.anyDevice, key)];
    return ProjectsView(
      status: ProjectsView.statuses
          .where((s) => s.name == value('status'))
          .firstOrNull,
      provider: switch (value('provider')) {
        null || '' => null,
        final provider => provider,
      },
      sort: ProjectSort.values.asNameMap()[value('sort')] ?? ProjectSort.manual,
      layouts: {
        for (final window in WindowClass.values)
          window: ?ProjectLayout.values
              .asNameMap()[saved[(window.name, 'layout')]],
      },
    );
  }

  void search(String query) => _set((v) => _copy(v, query: query));

  /// Null clears a filter.
  Future<void> filterStatus(RemoteStatus? status) =>
      _save('status', status?.name, (v) => _copy(v, status: () => status));

  Future<void> filterProvider(String? provider) =>
      _save('provider', provider, (v) => _copy(v, provider: () => provider));

  Future<void> clearFilters() async {
    search('');
    await filterStatus(null);
    await filterProvider(null);
  }

  Future<void> sortBy(ProjectSort sort) =>
      _save('sort', sort.name, (v) => _copy(v, sort: sort));

  Future<void> layout(WindowClass window, ProjectLayout layout) => _save(
    'layout',
    layout.name,
    (v) => _copy(v, layouts: {...v._layouts, window: layout}),
    deviceClass: window.name,
  );

  void showArchived(bool value) => _set((v) => _copy(v, showArchived: value));

  void _set(ProjectsView Function(ProjectsView) edit) {
    if (state.value case final view?) state = AsyncData(edit(view));
  }

  Future<void> _save(
    String key,
    String? value,
    ProjectsView Function(ProjectsView) edit, {
    String deviceClass = PreferenceRepository.anyDevice,
  }) async {
    await future;
    _set(edit);
    await _preferences.save(
      _workspace,
      key,
      value ?? '',
      deviceClass: deviceClass,
    );
  }

  static ProjectsView _copy(
    ProjectsView v, {
    String? query,
    RemoteStatus? Function()? status,
    String? Function()? provider,
    ProjectSort? sort,
    bool? showArchived,
    Map<WindowClass, ProjectLayout>? layouts,
  }) => ProjectsView(
    query: query ?? v.query,
    status: status == null ? v.status : status(),
    provider: provider == null ? v.provider : provider(),
    sort: sort ?? v.sort,
    showArchived: showArchived ?? v.showArchived,
    layouts: layouts ?? v._layouts,
  );
}
