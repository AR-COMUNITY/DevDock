import 'package:devdock/app/routes.dart';
import 'package:devdock/features/common/links.dart';
import 'package:devdock/features/common/project_look.dart';
import 'package:devdock/features/deployments/domain/log_text.dart';
import 'package:devdock/features/deployments/presentation/deployment_actions.dart';
import 'package:devdock/features/deployments/presentation/log_viewer.dart';
import 'package:devdock/features/projects/presentation/project_scope.dart';
import 'package:devdock/features/remote/application/remote.dart';
import 'package:devdock/ui/format.dart';
import 'package:devdock/ui/theme/tokens.dart';
import 'package:devdock/ui/widgets/app_card.dart';
import 'package:devdock/ui/widgets/provider_mark.dart';
import 'package:devdock/ui/widgets/rows.dart';
import 'package:devdock/ui/widgets/status_badge.dart';
import 'package:devdock/ui/widgets/tap_surface.dart';
import 'package:devdock_core/devdock_core.dart';
import 'package:devdock_provider_sdk/devdock_provider_sdk.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

LogKey logKey(ProjectScope scope, Deployment deployment) => (
  resource: remoteKey(scope.workspace, scope.current.buildLink!.resource),
  build: deployment.remoteId,
  status: deployment.status,
);

/// "Failed because API_URL is missing.", or the first error of the log.
String? _failureReason(WidgetRef ref, ProjectScope scope, Deployment build) {
  if (build.status != RemoteStatus.failed) return null;
  final lines = [
    for (final line
        in ref.watch(buildLogProvider(logKey(scope, build))).value ??
            const <LogChunk>[])
      cleanLogText(line.text),
  ];
  final variable = missingVariable(lines);
  if (variable != null) return 'Failed because $variable is missing.';
  return lines.where(isLogError).firstOrNull;
}

String? _missingName(WidgetRef ref, ProjectScope scope, Deployment build) =>
    missingVariable([
      for (final line
          in ref.read(buildLogProvider(logKey(scope, build))).value ??
              const <LogChunk>[])
        line.text,
    ]);

/// Whether a write makes sense now. The runner checks everything again.
bool _canWrite(WidgetRef ref, ProjectScope scope) =>
    scope.current.buildLink?.connection.state == LinkState.connected &&
    !ref.watch(syncProvider(scope.workspace)).isOffline;

/// GitHub runs are only read here, so the way to act on one is its page there.
Widget? _openRunButton(
  BuildContext context,
  WidgetRef ref,
  ProjectScope scope,
  Deployment build,
) {
  final link = scope.current.buildLink!;
  if (build.name == null || link.connection.provider != 'github') return null;
  return OutlinedButton.icon(
    onPressed: () => openLink(
      context,
      ref,
      Uri.https(
        'github.com',
        '/${link.resource.safeName}/actions/runs/${build.remoteId}',
      ),
    ),
    icon: const Icon(LucideIcons.externalLink),
    label: const Text('Open on GitHub'),
  );
}

Widget _redeployButton(
  BuildContext context,
  WidgetRef ref,
  ProjectScope scope,
  Deployment build,
) => OutlinedButton.icon(
  onPressed: _canWrite(ref, scope) && build.status != RemoteStatus.building
      ? () => redeploy(context, ref, scope, build)
      : null,
  icon: const Icon(LucideIcons.rotateCw),
  label: const Text('Redeploy'),
);

Widget _variablesButton(
  BuildContext context,
  WidgetRef ref,
  ProjectScope scope,
  Deployment build,
) => FilledButton.icon(
  onPressed: _canWrite(ref, scope)
      ? () => editVariables(
          context,
          ref,
          scope,
          name: _missingName(ref, scope, build),
        )
      : null,
  icon: const Icon(LucideIcons.slidersHorizontal),
  label: const Text('Edit variables'),
);

Widget visitSiteButton(BuildContext context, WidgetRef ref, String? host) =>
    FilledButton.icon(
      onPressed: host == null ? null : () => showSite(context, ref, host),
      icon: const Icon(LucideIcons.externalLink),
      label: const Text('Visit site'),
    );

class _LiveTag extends StatelessWidget {
  const _LiveTag();

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: 2),
    decoration: BoxDecoration(
      color: context.colors.elevated,
      border: Border.all(color: context.colors.border),
      borderRadius: BorderRadius.circular(6),
    ),
    child: Text('Live', style: context.text.labelMedium),
  );
}

/// The build history. [selected] is the one shown next to the list.
class DeploymentList extends ConsumerWidget {
  const DeploymentList(this.scope, {this.selected, super.key});

  final ProjectScope scope;
  final String? selected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final builds = scope.current.builds;
    final time = watchTime(ref);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (index, build) in builds.indexed) ...[
          if (index > 0) const Divider(),
          _row(context, build, time),
        ],
      ],
    );
  }

  Widget _row(BuildContext context, Deployment build, TimeFormat time) {
    final colors = context.colors;
    final isSelected = build.remoteId == selected;
    final (status, tone) = statusLook(build.status);
    final muted = context.text.bodyMedium?.copyWith(color: colors.secondary);
    final repository = scope.current.linkOf('source')?.resource.safeName;
    Widget part(Widget icon, String text) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        icon,
        const SizedBox(width: AppSpacing.sm),
        Flexible(child: Text(text, style: context.text.bodyMedium)),
      ],
    );
    return MergeSemantics(
      child: Semantics(
        button: true,
        selected: selected == null ? null : isSelected,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
          child: TapSurface(
            color: isSelected ? colors.elevated : Colors.transparent,
            borderColor: isSelected ? colors.primary : null,
            onTap: () => context.go(
              deploymentLocation(
                scope.workspace,
                scope.project.id,
                scope.environment.id,
                build.remoteId,
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: AppSpacing.md,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Flexible(
                            child: StatusBadge(
                              label: status,
                              tone: tone,
                              style: context.text.titleSmall,
                            ),
                          ),
                          if (build.isLive) ...[
                            const SizedBox(width: AppSpacing.sm),
                            const _LiveTag(),
                          ],
                        ],
                      ),
                      Text(time.ago(build.startedAt), style: muted),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Wrap(
                    spacing: AppSpacing.lg,
                    runSpacing: AppSpacing.xs,
                    children: [
                      if (repository != null)
                        part(
                          const ProviderMark(ProviderKind.github, size: 18),
                          repository,
                        ),
                      if (build.name case final name?)
                        part(const Icon(LucideIcons.workflow, size: 16), name),
                      if (build.ref != null)
                        part(
                          const Icon(LucideIcons.gitBranch, size: 16),
                          build.ref!,
                        ),
                      if (build.sha != null)
                        Text(
                          build.sha!,
                          style: context.text.bodyMedium?.copyWith(
                            fontFamily: AppFonts.mono,
                          ),
                        ),
                    ],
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

/// Details and log of one build, next to the list on wide windows.
class DeploymentPanel extends ConsumerWidget {
  const DeploymentPanel(this.scope, this.deployment, {super.key});

  final ProjectScope scope;
  final Deployment deployment;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final time = watchTime(ref);
    final link = scope.current.buildLink!;
    final reason = _failureReason(ref, scope, deployment);
    final repository = scope.current.linkOf('source')?.resource.safeName;
    final muted = context.text.bodyMedium?.copyWith(
      color: context.colors.secondary,
    );
    final (_, tone) = statusLook(deployment.status);
    final openRun = _openRunButton(context, ref, scope, deployment);
    final title = switch (deployment.status) {
      RemoteStatus.passed => 'CI passed',
      RemoteStatus.failed when openRun != null => 'CI failed',
      RemoteStatus.canceled when openRun != null => 'CI canceled',
      RemoteStatus.building when openRun != null => 'CI running',
      RemoteStatus.failed => 'Build failed',
      RemoteStatus.building => 'Building',
      RemoteStatus.canceled => 'Build canceled',
      RemoteStatus.ready => 'Build ready',
      RemoteStatus.unknown => 'Status unknown',
    };
    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.xxl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppSpacing.lg,
            runSpacing: AppSpacing.md,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  StatusBadge(
                    label: title,
                    tone: tone,
                    style: context.text.titleLarge,
                  ),
                  Padding(
                    padding: const EdgeInsets.only(left: AppSpacing.lg),
                    child: Text(
                      [
                        time.ago(deployment.startedAt),
                        if (deployment.duration case final duration?)
                          'Lasted ${formatDuration(duration)}',
                      ].join(' • '),
                      style: muted,
                    ),
                  ),
                ],
              ),
              Wrap(
                spacing: AppSpacing.md,
                runSpacing: AppSpacing.sm,
                children: openRun != null
                    ? [openRun]
                    : [
                        if (deployment.status == RemoteStatus.failed)
                          _variablesButton(context, ref, scope, deployment),
                        _redeployButton(context, ref, scope, deployment),
                      ],
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xl),
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppSpacing.xxxl,
            runSpacing: AppSpacing.md,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ProviderTile(link.connection.provider),
                  const SizedBox(width: AppSpacing.md),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        providerLabel(link.connection.provider),
                        style: context.text.titleSmall,
                      ),
                      Text(
                        deployment.name ?? scope.environment.name,
                        style: muted,
                      ),
                    ],
                  ),
                ],
              ),
              if (repository != null)
                Fact(
                  const ProviderMark(ProviderKind.github, size: 20),
                  repository,
                ),
              if (deployment.ref != null)
                Fact(
                  const Icon(LucideIcons.gitBranch, size: 18),
                  deployment.ref!,
                ),
              if (deployment.sha != null)
                Fact(
                  const Icon(LucideIcons.code, size: 18),
                  deployment.sha!,
                  mono: true,
                ),
            ],
          ),
          if (reason != null) ...[
            const SizedBox(height: AppSpacing.lg),
            StatusBadge(
              label: reason,
              tone: StatusTone.error,
              style: context.text.bodyMedium?.copyWith(
                color: context.colors.error,
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.lg),
          const Divider(),
          const SizedBox(height: AppSpacing.md),
          BuildLogSection(
            logKey(scope, deployment),
            key: ValueKey(deployment.remoteId),
          ),
          const SizedBox(height: AppSpacing.xl),
          const Divider(),
          const SizedBox(height: AppSpacing.lg),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: AppSpacing.xxl,
            runSpacing: AppSpacing.lg,
            children: [
              for (final (label, icon, value) in [
                ('Branch', LucideIcons.gitBranch, deployment.ref ?? 'Unknown'),
                ('Commit', LucideIcons.code, deployment.sha ?? 'Unknown'),
                ('Duration', LucideIcons.clock, _durationText(deployment)),
                (
                  openRun == null ? 'Deployed' : 'Started',
                  LucideIcons.calendar,
                  time.ago(deployment.startedAt),
                ),
              ])
                MergeSemantics(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(label, style: muted),
                      const SizedBox(height: AppSpacing.xs),
                      Fact(Icon(icon, size: 18), value),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

String _durationText(Deployment build) => switch (build.duration) {
  final duration? => formatDuration(duration),
  null when build.status == RemoteStatus.building => 'Running',
  null => 'Unknown',
};

/// Provider icon in a bordered square.
class ProviderTile extends StatelessWidget {
  const ProviderTile(this.provider, {super.key});

  final String provider;

  @override
  Widget build(BuildContext context) => Container(
    width: 44,
    height: 44,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: context.colors.background,
      border: Border.all(color: context.colors.border),
      borderRadius: BorderRadius.circular(AppRadius.control),
    ),
    child: providerIcon(provider, size: 24),
  );
}

/// Icon and one value.
class Fact extends StatelessWidget {
  const Fact(this.icon, this.text, {this.mono = false, super.key});

  final Widget icon;
  final String text;
  final bool mono;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      icon,
      const SizedBox(width: AppSpacing.sm),
      Flexible(
        child: Text(
          text,
          style: context.text.bodyMedium?.copyWith(
            fontFamily: mono ? AppFonts.mono : null,
          ),
        ),
      ),
    ],
  );
}

/// One build as a page of its own, for narrow windows.
class DeploymentDetails extends ConsumerWidget {
  const DeploymentDetails(this.scope, this.deployment, {super.key});

  final ProjectScope scope;
  final Deployment deployment;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final time = watchTime(ref);
    final link = scope.current.buildLink!;
    final openRun = _openRunButton(context, ref, scope, deployment);
    final isFailed = deployment.status == RemoteStatus.failed;
    final (status, tone) = statusLook(deployment.status);
    final muted = context.text.bodyMedium?.copyWith(
      color: context.colors.secondary,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  if (isFailed)
                    projectAvatar(scope.project)
                  else
                    providerIcon(link.connection.provider, size: 40),
                  const SizedBox(width: AppSpacing.lg),
                  Expanded(
                    child: Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: AppSpacing.md,
                      runSpacing: AppSpacing.sm,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              isFailed
                                  ? scope.project.name
                                  : link.resource.safeName,
                              style: context.text.titleMedium,
                            ),
                            Text(
                              providerLabel(link.connection.provider),
                              style: muted,
                            ),
                          ],
                        ),
                        if (isFailed)
                          StatusBadge(
                            label: deployment.name ?? scope.environment.name,
                            // The environment itself still runs.
                            tone: scope.current.live == null
                                ? StatusTone.neutral
                                : StatusTone.success,
                            contained: true,
                          )
                        else
                          StatusBadge(
                            label: status,
                            tone: tone,
                            contained: true,
                          ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              const Divider(),
              const SizedBox(height: AppSpacing.sm),
              if (!isFailed)
                PropertyRow(
                  icon: deployment.name == null
                      ? LucideIcons.layers
                      : LucideIcons.workflow,
                  label: deployment.name == null ? 'Environment' : 'Workflow',
                  value: deployment.name ?? scope.environment.name,
                ),
              PropertyRow(
                icon: LucideIcons.gitBranch,
                label: 'Branch',
                value: deployment.ref ?? 'Unknown',
                mono: true,
              ),
              PropertyRow(
                icon: LucideIcons.hash,
                label: 'Commit',
                value: deployment.sha ?? 'Unknown',
                mono: true,
              ),
              PropertyRow(
                icon: LucideIcons.timer,
                label: 'Duration',
                value: _durationText(deployment),
                mono: true,
              ),
              if (isFailed)
                PropertyRow(
                  icon: LucideIcons.box,
                  label: openRun != null
                      ? 'Run'
                      : deployment.remoteId == scope.current.latest?.remoteId
                      ? 'Latest build'
                      : 'Build',
                  value: '$status ${time.ago(deployment.startedAt)}',
                  tone: tone,
                ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        BuildLogSection(logKey(scope, deployment)),
        const SizedBox(height: AppSpacing.xl),
        if (openRun != null)
          openRun
        else
          ActionPair(
            first: isFailed
                ? _variablesButton(context, ref, scope, deployment)
                : visitSiteButton(context, ref, scope.host),
            second: _redeployButton(context, ref, scope, deployment),
          ),
      ],
    );
  }
}
