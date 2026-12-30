import 'package:devdock/app/routes.dart';
import 'package:devdock/app/shell/app_section.dart';
import 'package:devdock/features/activity/presentation/activity_list.dart';
import 'package:devdock/features/common/offline_notice.dart';
import 'package:devdock/features/common/project_look.dart';
import 'package:devdock/features/deployments/presentation/deployment_views.dart';
import 'package:devdock/features/deployments/presentation/log_viewer.dart';
import 'package:devdock/features/projects/application/workspace_providers.dart';
import 'package:devdock/features/projects/presentation/environments.dart';
import 'package:devdock/features/projects/presentation/project_actions.dart';
import 'package:devdock/features/projects/presentation/project_scope.dart';
import 'package:devdock/features/projects/presentation/resource_rows.dart';
import 'package:devdock/features/projects/presentation/response_time_card.dart';
import 'package:devdock/features/remote/application/remote.dart';
import 'package:devdock/ui/format.dart';
import 'package:devdock/ui/theme/tokens.dart';
import 'package:devdock/ui/widgets/app_card.dart';
import 'package:devdock/ui/widgets/app_tabs.dart';
import 'package:devdock/ui/widgets/async_panel.dart';
import 'package:devdock/ui/widgets/detail_bar.dart';
import 'package:devdock/ui/widgets/menus.dart';
import 'package:devdock/ui/widgets/messages.dart';
import 'package:devdock/ui/widgets/page_scroll.dart';
import 'package:devdock/ui/widgets/rows.dart';
import 'package:devdock/ui/widgets/section_title.dart';
import 'package:devdock/ui/widgets/skeleton.dart';
import 'package:devdock/ui/widgets/status_badge.dart';
import 'package:devdock/ui/widgets/tap_surface.dart';
import 'package:devdock/ui/widgets/timeline.dart';
import 'package:devdock_core/devdock_core.dart';
import 'package:devdock_provider_sdk/devdock_provider_sdk.dart';
import 'package:devdock_storage/devdock_storage.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// A project in one of its environments, and optionally one of its builds.
class ProjectScreen extends ConsumerWidget {
  const ProjectScreen({
    required this.workspace,
    required this.project,
    required this.environment,
    required this.tab,
    this.deployment,
    super.key,
  });

  final WorkspaceId workspace;
  final ProjectId project;
  final EnvironmentId environment;
  final ProjectTab tab;
  final String? deployment;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(workspaceDataProvider(workspace));
    final compact = isCompact(context);
    final parent = sectionLocation(workspace, AppSection.projects);
    final found = data.value?.project(project);
    final current = found?.environment(environment);
    if (found == null || current == null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (compact) DetailBar(parent: parent),
          Expanded(
            child: PageScroll.children(
              children: [
                AsyncPanel(
                  value: data,
                  name: 'projects',
                  skeleton: const SkeletonRows(),
                  onRetry: () =>
                      ref.invalidate(workspaceDataProvider(workspace)),
                  builder: (_) => StateMessage(
                    icon: LucideIcons.folderX,
                    title: 'Project not found',
                    message: 'It does not exist in this workspace.',
                    action: FilledButton(
                      onPressed: () => context.go(parent),
                      child: const Text('All projects'),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      );
    }
    final scope = ProjectScope(workspace, found, current);
    final refresh = ref.read(syncProvider(workspace).notifier).refresh;

    if (compact && deployment != null) {
      final build = _find(current, deployment);
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DetailBar(
            parent: projectLocation(
              workspace,
              project,
              environment,
              ProjectTab.deployments,
            ),
            title: build?.status == RemoteStatus.failed
                ? 'Build logs'
                : 'Deployment',
          ),
          Expanded(
            child: PageScroll.children(
              onRefresh: refresh,
              children: [
                OfflineNotice(workspace),
                if (build == null)
                  _NoDeployment(scope, isMissing: true)
                else
                  DeploymentDetails(scope, build),
              ],
            ),
          ),
        ],
      );
    }

    final body = switch (tab) {
      ProjectTab.overview => _Overview(scope),
      ProjectTab.deployments => _Deployments(scope, deployment),
      ProjectTab.activity => _Activity(scope),
      ProjectTab.resources => _Resources(scope),
      ProjectTab.logs => _Logs(scope),
      ProjectTab.settings => _Settings(scope),
    };
    void openTab(ProjectTab tab) =>
        context.go(projectLocation(workspace, project, environment, tab));
    final tabs = compact ? ProjectTab.compact : ProjectTab.wide;
    final gap = compact ? AppSpacing.lg : AppSpacing.xxl;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (compact)
          DetailBar(
            parent: parent,
            menu: AppOverflowMenu(
              label: 'Actions for ${found.project.name}',
              vertical: true,
              items: [
                for (final tab in [ProjectTab.resources, ProjectTab.logs])
                  AppMenuItem(
                    label: tab.label,
                    icon: tab == ProjectTab.logs
                        ? LucideIcons.fileText
                        : LucideIcons.box,
                    onSelected: () => openTab(tab),
                  ),
                ...projectMenu(
                  context,
                  ref,
                  found.project,
                  isPage: true,
                  onEnvironments: () => showEnvironments(context, scope),
                ),
              ],
            ),
          ),
        Expanded(
          child: PageScroll.children(
            memory: '${workspace.value}/${project.value}/${tab.name}',
            onRefresh: refresh,
            children: [
              _Header(scope, tab),
              SizedBox(height: compact ? AppSpacing.md : AppSpacing.lg),
              AppTabs(
                tabs: {
                  for (final tab in tabs) tab: tab.label,
                  // Reached from the menu, so it needs a place here too.
                  if (!tabs.contains(tab)) tab: tab.label,
                },
                value: tab,
                onChanged: openTab,
              ),
              SizedBox(height: gap),
              OfflineNotice(workspace),
              body,
            ],
          ),
        ),
      ],
    );
  }
}

Deployment? _find(EnvironmentData environment, String? id) =>
    environment.builds.where((b) => b.remoteId == id).firstOrNull;

class _Header extends ConsumerWidget {
  const _Header(this.scope, this.tab);

  final ProjectScope scope;
  final ProjectTab tab;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final compact = isCompact(context);
    final project = scope.project;
    final title = Semantics(
      header: true,
      child: Text(
        project.name,
        style: compact
            ? context.text.headlineSmall
            : context.text.headlineMedium,
      ),
    );
    final label = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(
          child: compact
              ? StatusBadge(
                  label: scope.environment.name,
                  tone: scope.current.live == null
                      ? StatusTone.neutral
                      : StatusTone.success,
                  style: context.text.bodyMedium,
                )
              : Text(scope.environment.name),
        ),
        const SizedBox(width: AppSpacing.sm),
        const Icon(LucideIcons.chevronDown, size: 18),
      ],
    );
    void pick() => switchEnvironment(context, scope, tab);
    final spoken = 'Environment ${scope.environment.name}. Switch';
    if (compact) {
      return Row(
        children: [
          projectAvatar(project, size: 64),
          const SizedBox(width: AppSpacing.lg),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                title,
                MergeSemantics(
                  child: Semantics(
                    button: true,
                    label: spoken,
                    child: TapSurface(
                      onTap: pick,
                      child: ExcludeSemantics(
                        child: Center(
                          widthFactor: 1,
                          heightFactor: 1,
                          child: label,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      );
    }
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: AppSpacing.lg,
      runSpacing: AppSpacing.md,
      children: [
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: AppSpacing.xxl,
          runSpacing: AppSpacing.md,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                projectAvatar(project, size: 64),
                const SizedBox(width: AppSpacing.xxl),
                Flexible(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      title,
                      if (scope.host case final host?)
                        Text(
                          host,
                          style: context.text.bodyMedium?.copyWith(
                            color: context.colors.secondary,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
            Semantics(
              label: spoken,
              button: true,
              excludeSemantics: true,
              onTap: pick,
              child: OutlinedButton(onPressed: pick, child: label),
            ),
          ],
        ),
        if (tab == ProjectTab.overview || tab == ProjectTab.resources)
          FilledButton.icon(
            onPressed: () => showAddResource(context, scope),
            icon: const Icon(LucideIcons.plus),
            label: const Text('Add resource'),
          )
        else
          visitSiteButton(context, ref, scope.host),
      ],
    );
  }
}

/// A heading outside its card on compact windows, inside it on wide ones.
class _Panel extends StatelessWidget {
  const _Panel({
    required this.title,
    required this.child,
    this.trailing,
    this.isList = false,
  });

  final String title;
  final String? trailing;
  final Widget child;

  /// Rows bring their own padding.
  final bool isList;

  @override
  Widget build(BuildContext context) {
    final heading = SectionTitle(title, trailing: trailing);
    if (isCompact(context)) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          heading,
          const SizedBox(height: AppSpacing.md),
          AppCard(
            padding: isList
                ? EdgeInsets.zero
                : const EdgeInsets.all(AppSpacing.md),
            child: child,
          ),
        ],
      );
    }
    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          heading,
          const SizedBox(height: AppSpacing.md),
          child,
        ],
      ),
    );
  }
}

class _Overview extends ConsumerWidget {
  const _Overview(this.scope);

  final ProjectScope scope;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final compact = isCompact(context);
    final current = scope.current;
    final latest = current.latest;
    final live = current.live;
    // The version visitors see gets its own panel once it is not the latest.
    final showLive = live != null && live.remoteId != latest?.remoteId;
    final hosting = current.linkOf('hosting');
    final hasTimes =
        hosting != null &&
        hosting.connection.state == LinkState.connected &&
        scope.environment.kind == EnvironmentKind.production &&
        ref
                .read(remoteProvider)
                .adapter<ResponseTimeReader>(hosting.connection.provider) !=
            null;
    final gap = SizedBox(height: compact ? AppSpacing.xxl : AppSpacing.lg);

    final resources = _resourcePanel(context, connected: compact && showLive);
    final source = current.linkOf('source');
    final hasRepository =
        source != null &&
        source.connection.state == LinkState.connected &&
        ref
                .read(remoteProvider)
                .adapter<RepositoryReader>(source.connection.provider) !=
            null;
    final repository = hasRepository
        ? _RepositoryPanel(remoteKey(scope.workspace, source.resource))
        : null;
    final livePanel = showLive ? _LivePanel(scope, live) : null;
    final latestPanel = compact
        ? _LatestCompact(scope, showActions: showLive)
        : _LatestWide(scope, showVisit: !showLive);
    if (compact) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ...showLive
              ? [livePanel!, gap, latestPanel, gap, resources]
              : [resources, gap, latestPanel],
          if (repository != null) ...[gap, repository],
        ],
      );
    }
    final times = hasTimes
        ? ResponseTimeCard(remoteKey(scope.workspace, hosting.resource))
        : null;
    final activity = _RecentActivity(scope);
    return LayoutBuilder(
      builder: (context, constraints) {
        final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
        if (constraints.maxWidth / scale < 860) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (livePanel != null) ...[livePanel, gap],
              latestPanel,
              gap,
              resources,
              if (repository != null) ...[gap, repository],
              if (times != null) ...[gap, times],
              gap,
              activity,
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 3,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  resources,
                  if (repository != null) ...[gap, repository],
                  if (times != null) ...[gap, times],
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.lg),
            Expanded(
              flex: 2,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (livePanel != null) ...[livePanel, gap],
                  latestPanel,
                  gap,
                  activity,
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _resourcePanel(BuildContext context, {required bool connected}) {
    final links = scope.current.links;
    if (links.isEmpty) return _NoResources(scope);
    return _Panel(
      title: connected ? 'Connected resources' : 'Resources',
      trailing: connected || !isCompact(context)
          ? null
          : plural(links.length, 'resource'),
      isList: true,
      child: Column(
        children: [
          for (final (index, link) in links.indexed) ...[
            if (index > 0) const Divider(),
            if (connected)
              _ConnectedRow(scope, link)
            else
              ResourceRow(scope, link, showMenu: !isCompact(context)),
          ],
        ],
      ),
    );
  }
}

/// What the provider says about the code: branch, newest commit and open pull
/// requests.
class _RepositoryPanel extends ConsumerWidget {
  const _RepositoryPanel(this.repository);

  final RemoteKey repository;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final facts = ref.watch(repositoryProvider(repository));
    return _Panel(
      title: 'Repository',
      child: AsyncPanel(
        value: facts,
        name: 'repository details',
        isOffline: isOfflineError(facts.error),
        skeleton: const SkeletonRows(count: 2),
        onRetry: () => ref.invalidate(repositoryProvider(repository)),
        builder: (synced) {
          final facts = synced.value;
          final pulls = facts.pullRequests;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              PropertyRow(
                icon: facts.isPrivate ? LucideIcons.lock : LucideIcons.globe,
                label: 'Visibility',
                value: [
                  facts.isPrivate ? 'Private' : 'Public',
                  if (facts.isArchived) 'Archived',
                ].join(' • '),
              ),
              PropertyRow(
                icon: LucideIcons.gitBranch,
                label: 'Default branch',
                value: facts.branch,
                mono: true,
              ),
              PropertyRow(
                icon: LucideIcons.gitCommitHorizontal,
                label: 'Latest commit',
                value: facts.isEmpty
                    ? 'No commits yet'
                    : facts.sha == null
                    ? 'No permission'
                    : [facts.sha, ?facts.message].join(' • '),
              ),
              PropertyRow(
                icon: LucideIcons.gitPullRequest,
                label: 'Open pull requests',
                value: facts.denied.contains(RepositoryPart.pullRequests)
                    ? 'No permission'
                    : pulls.isEmpty
                    ? 'None'
                    : [
                        '${pulls.length}${pulls.length < 30 ? '' : '+'}',
                        pulls.first,
                      ].join(' • '),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _NoResources extends StatelessWidget {
  const _NoResources(this.scope);

  final ProjectScope scope;

  @override
  Widget build(BuildContext context) => StateMessage(
    icon: LucideIcons.box,
    title: 'No resources yet',
    message: 'Link hosting, a repository, DNS or a database.',
    action: OutlinedButton.icon(
      onPressed: () => showAddResource(context, scope),
      icon: const Icon(LucideIcons.plus),
      label: const Text('Add resource'),
    ),
  );
}

/// Names the service first, as next to a failed build.
class _ConnectedRow extends StatelessWidget {
  const _ConnectedRow(this.scope, this.link);

  final ProjectScope scope;
  final ResourceLink link;

  @override
  Widget build(BuildContext context) {
    final (status, tone) = linkLook(link.connection.state);
    return EntryRow(
      leading: providerIcon(link.connection.provider),
      title: providerLabel(link.connection.provider),
      subtitle: link.resource.safeName,
      status: status,
      tone: tone,
      onTap: () =>
          context.go(resourceLocation(scope.workspace, link.resource)!),
    );
  }
}

void _openBuild(BuildContext context, ProjectScope scope, Deployment build) =>
    context.go(
      deploymentLocation(
        scope.workspace,
        scope.project.id,
        scope.environment.id,
        build.remoteId,
      ),
    );

/// What visitors see now.
class _LivePanel extends ConsumerWidget {
  const _LivePanel(this.scope, this.live);

  final ProjectScope scope;
  final Deployment live;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final (status, tone) = statusLook(live.status);
    return _Panel(
      title: 'Current ${scope.environment.name.toLowerCase()}',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          EntryRow(
            isInset: true,
            leading: projectAvatar(scope.project, size: 44),
            title: scope.host ?? scope.project.name,
            subtitle: live.sha,
            status: status,
            tone: tone,
            onTap: () => _openBuild(context, scope, live),
          ),
          const SizedBox(height: AppSpacing.sm),
          visitSiteButton(context, ref, scope.host),
        ],
      ),
    );
  }
}

class _NoDeployment extends StatelessWidget {
  const _NoDeployment(this.scope, {this.isMissing = false});

  final ProjectScope scope;
  final bool isMissing;

  @override
  Widget build(BuildContext context) => StateMessage(
    icon: scope.showsRuns ? LucideIcons.workflow : LucideIcons.rocket,
    title: isMissing
        ? 'Deployment not found'
        : scope.showsRuns
        ? 'No CI runs'
        : 'No deployment',
    message: isMissing
        ? 'It is not part of this environment.'
        : scope.showsRuns
        ? 'Nothing ran on the default branch yet.'
        : 'Nothing was built for this environment yet.',
  );
}

class _LatestCompact extends ConsumerWidget {
  const _LatestCompact(this.scope, {required this.showActions});

  final ProjectScope scope;

  /// With a button, when this build needs attention.
  final bool showActions;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final build = scope.current.latest;
    if (build == null) return _NoDeployment(scope);
    final (status, tone) = statusLook(build.status);
    final provider = scope.current.buildLink!.connection.provider;
    final row = EntryRow(
      isInset: showActions,
      leading: showActions
          ? Container(
              width: 12,
              height: 12,
              decoration: BoxDecoration(
                color: tone.color(context.colors),
                shape: BoxShape.circle,
              ),
            )
          : providerIcon(provider),
      title: status,
      subtitle: [
        ?build.sha,
        watchTime(ref).ago(build.startedAt),
        if (showActions && build.duration != null)
          formatDuration(build.duration!),
      ].join(' • '),
      onTap: () => _openBuild(context, scope, build),
    );
    return _Panel(
      title: scope.showsRuns ? 'Latest CI run' : 'Latest deployment',
      isList: !showActions,
      child: !showActions
          ? row
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                row,
                const SizedBox(height: AppSpacing.sm),
                _viewLogs(context, scope, build),
              ],
            ),
    );
  }
}

Widget _viewLogs(BuildContext context, ProjectScope scope, Deployment build) =>
    OutlinedButton.icon(
      onPressed: () => _openBuild(context, scope, build),
      icon: const Icon(LucideIcons.fileText),
      label: const Text('View logs'),
    );

class _LatestWide extends ConsumerWidget {
  const _LatestWide(this.scope, {required this.showVisit});

  final ProjectScope scope;
  final bool showVisit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final build = scope.current.latest;
    if (build == null) return _NoDeployment(scope);
    final link = scope.current.buildLink!;
    final (status, tone) = statusLook(build.status);
    final muted = context.text.bodyMedium?.copyWith(
      color: context.colors.secondary,
    );
    return _Panel(
      title: scope.showsRuns ? 'Latest CI run' : 'Latest deployment',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              ProviderTile(link.connection.provider),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: AppSpacing.md,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          link.resource.safeName,
                          style: context.text.titleMedium,
                        ),
                        Text(
                          '${providerLabel(link.connection.provider)} • '
                          '${watchTime(ref).ago(build.startedAt)}',
                          style: muted,
                        ),
                      ],
                    ),
                    StatusBadge(label: status, tone: tone),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.xl,
            runSpacing: AppSpacing.sm,
            children: [
              if (build.ref != null)
                Fact(
                  const Icon(LucideIcons.gitBranch, size: 18),
                  build.ref!,
                  mono: true,
                ),
              if (build.sha != null)
                Fact(
                  const Icon(LucideIcons.code, size: 18),
                  build.sha!,
                  mono: true,
                ),
              if (build.duration != null)
                Fact(
                  const Icon(LucideIcons.clock, size: 18),
                  formatDuration(build.duration!),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          if (showVisit)
            ActionPair(
              first: visitSiteButton(context, ref, scope.host),
              second: _viewLogs(context, scope, build),
            )
          else
            _viewLogs(context, scope, build),
        ],
      ),
    );
  }
}

List<ActivityEvent> _eventsOf(WidgetRef ref, ProjectScope scope) => [
  for (final event
      in ref.watch(activityProvider(scope.workspace)).value ??
          const <ActivityEvent>[])
    if (event.projectId == scope.project.id) event,
];

class _RecentActivity extends ConsumerWidget {
  const _RecentActivity(this.scope);

  final ProjectScope scope;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final events = _eventsOf(ref, scope).take(5);
    return _Panel(
      title: 'Recent activity',
      child: events.isEmpty
          ? Text(
              'No activity yet',
              style: context.text.bodyMedium?.copyWith(
                color: context.colors.secondary,
              ),
            )
          : ActivityTimeline(
              entries: timelineEntries(
                context,
                scope.workspace,
                events,
                watchTime(ref),
              ),
            ),
    );
  }
}

class _Deployments extends StatelessWidget {
  const _Deployments(this.scope, this.selected);

  final ProjectScope scope;
  final String? selected;

  @override
  Widget build(BuildContext context) {
    final builds = scope.current.builds;
    if (builds.isEmpty) return _NoDeployment(scope);
    if (isCompact(context)) return DeploymentList(scope);
    final build = selected == null
        ? builds.first
        : _find(scope.current, selected);
    final list = _Panel(
      title: scope.showsRuns ? 'CI runs' : 'Deployments',
      trailing: plural(builds.length, scope.showsRuns ? 'run' : 'deployment'),
      child: DeploymentList(scope, selected: build?.remoteId ?? ''),
    );
    final details = build == null
        ? _NoDeployment(scope, isMissing: true)
        : DeploymentPanel(scope, build);
    return LayoutBuilder(
      builder: (context, constraints) {
        final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
        if (constraints.maxWidth / scale < 860) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              details,
              const SizedBox(height: AppSpacing.lg),
              list,
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(flex: 10, child: list),
            const SizedBox(width: AppSpacing.lg),
            Expanded(flex: 21, child: details),
          ],
        );
      },
    );
  }
}

class _Activity extends ConsumerWidget {
  const _Activity(this.scope);

  final ProjectScope scope;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final events = _eventsOf(ref, scope);
    if (events.isEmpty) {
      return const StateMessage(
        icon: LucideIcons.activity,
        title: 'No activity yet',
      );
    }
    return ActivityByDay(
      workspace: scope.workspace,
      events: events,
      time: watchTime(ref),
    );
  }
}

class _Resources extends StatelessWidget {
  const _Resources(this.scope);

  final ProjectScope scope;

  @override
  Widget build(BuildContext context) {
    final links = scope.current.links;
    if (links.isEmpty) return _NoResources(scope);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Panel(
          title: 'Resources',
          trailing: plural(links.length, 'resource'),
          isList: true,
          child: Column(
            children: [
              for (final (index, link) in links.indexed) ...[
                if (index > 0) const Divider(),
                ResourceRow(scope, link, showMenu: true),
              ],
            ],
          ),
        ),
        if (isCompact(context)) ...[
          const SizedBox(height: AppSpacing.lg),
          FilledButton.icon(
            onPressed: () => showAddResource(context, scope),
            icon: const Icon(LucideIcons.plus),
            label: const Text('Add resource'),
          ),
        ],
      ],
    );
  }
}

class _Logs extends ConsumerStatefulWidget {
  const _Logs(this.scope);

  final ProjectScope scope;

  @override
  ConsumerState<_Logs> createState() => _LogsState();
}

class _LogsState extends ConsumerState<_Logs> {
  /// Null follows the latest build.
  String? _chosen;

  @override
  Widget build(BuildContext context) {
    final builds = widget.scope.current.builds;
    final build = _find(widget.scope.current, _chosen) ?? builds.firstOrNull;
    if (build == null) return _NoDeployment(widget.scope);
    final time = watchTime(ref);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: AppSelect(
            label: 'Deployment',
            icon: LucideIcons.rocket,
            value: build.remoteId,
            options: {
              for (final build in builds)
                build.remoteId: [
                  statusLook(build.status).$1,
                  ?build.name,
                  ?build.sha,
                  time.ago(build.startedAt),
                ].join(' • '),
            },
            onChanged: (id) => setState(() => _chosen = id),
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        BuildLogSection(
          logKey(widget.scope, build),
          key: ValueKey(build.remoteId),
        ),
      ],
    );
  }
}

class _Settings extends ConsumerWidget {
  const _Settings(this.scope);

  final ProjectScope scope;

  @override
  Widget build(BuildContext context, WidgetRef ref) => _Panel(
    title: 'Project settings',
    isList: true,
    child: Column(
      children: [
        for (final (index, item) in projectMenu(
          context,
          ref,
          scope.project,
          isPage: true,
          onEnvironments: () => showEnvironments(context, scope),
        ).indexed) ...[
          if (index > 0) const Divider(),
          EntryRow(
            leading: Icon(
              item.icon,
              color: item.destructive ? context.colors.error : null,
            ),
            title: item.label,
            onTap: item.onSelected,
          ),
        ],
      ],
    ),
  );
}
