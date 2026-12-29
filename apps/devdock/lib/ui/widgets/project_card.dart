import 'package:devdock/ui/theme/tokens.dart';
import 'package:devdock/ui/widgets/app_card.dart';
import 'package:devdock/ui/widgets/app_icon_button.dart';
import 'package:devdock/ui/widgets/menus.dart';
import 'package:devdock/ui/widgets/provider_mark.dart';
import 'package:devdock/ui/widgets/skeleton.dart';
import 'package:devdock/ui/widgets/sparkline.dart';
import 'package:devdock/ui/widgets/status_badge.dart';
import 'package:devdock/ui/widgets/tap_surface.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Display values for one project, already formatted.
class ProjectSummary {
  const ProjectSummary({
    required this.name,
    required this.avatar,
    required this.status,
    required this.tone,
    this.domain,
    this.repository,
    this.branch,
    this.message,
    this.updated,
    this.provider,
    this.buildSeconds = const [],
    this.pinned = false,
  });

  final String name;
  final Widget avatar;
  final String status;
  final StatusTone tone;
  final String? domain;
  final String? repository;
  final String? branch;
  final String? message;
  final String? updated;
  final ProviderKind? provider;
  final List<double> buildSeconds;
  final bool pinned;
}

class _Actions extends StatelessWidget {
  const _Actions(this.project, this.onPin, this.menu, {this.outlined = false});

  final ProjectSummary project;
  final VoidCallback onPin;
  final List<AppMenuItem> menu;
  final bool outlined;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      AppIconButton(
        icon: project.pinned ? Icons.star_rounded : LucideIcons.star,
        label: project.pinned ? 'Unpin ${project.name}' : 'Pin ${project.name}',
        style: outlined ? IconButtonStyle.outlined : IconButtonStyle.plain,
        onPressed: onPin,
      ),
      AppOverflowMenu(label: 'Actions for ${project.name}', items: menu),
    ],
  );
}

class _Title extends StatelessWidget {
  const _Title(this.project);

  final ProjectSummary project;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(project.name, style: context.text.titleMedium),
      Text(
        project.domain ?? 'No domain',
        style: context.text.bodyMedium?.copyWith(
          color: context.colors.secondary,
        ),
      ),
    ],
  );
}

class _IconText extends StatelessWidget {
  const _IconText({required this.icon, required this.text, this.maxLines = 2});

  final Widget icon;
  final String text;
  final int maxLines;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      icon,
      const SizedBox(width: AppSpacing.sm),
      Flexible(
        child: Text(
          text,
          maxLines: maxLines,
          overflow: TextOverflow.ellipsis,
          style: context.text.bodyMedium,
        ),
      ),
    ],
  );
}

/// Puts [end] at the right edge, or on the next line when both do not fit.
class _SplitLine extends StatelessWidget {
  const _SplitLine({this.start, this.end});

  final Widget? start;
  final Widget? end;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: AppSpacing.sm),
    child: Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: AppSpacing.md,
      runSpacing: AppSpacing.xs,
      children: [?start, ?end],
    ),
  );
}

/// Project card. [dense] is the mobile version without trend and provider.
class ProjectCard extends StatelessWidget {
  const ProjectCard({
    required this.project,
    required this.onOpen,
    required this.onPin,
    required this.menu,
    this.dense = false,
    super.key,
  });

  final ProjectSummary project;
  final VoidCallback onOpen;
  final VoidCallback onPin;
  final List<AppMenuItem> menu;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final muted = context.text.bodyMedium?.copyWith(color: colors.secondary);
    final header = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        project.avatar,
        const SizedBox(width: AppSpacing.lg),
        Expanded(child: _Title(project)),
        _Actions(project, onPin, menu, outlined: !dense),
      ],
    );
    // One-line metadata only fits near the default text size.
    final oneLine = dense && MediaQuery.textScalerOf(context).scale(14) <= 16;
    final details = oneLine
        ? _DenseDetails(project)
        : _buildDetails(context, colors, muted);
    return AppCard(
      onTap: onOpen,
      // The menu button has its own inset, so it sits closer to the edge.
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.xs,
        AppSpacing.lg,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          header,
          const SizedBox(height: AppSpacing.md),
          Padding(
            padding: const EdgeInsets.only(right: AppSpacing.md),
            child: details,
          ),
        ],
      ),
    );
  }

  Widget _buildDetails(
    BuildContext context,
    AppColors colors,
    TextStyle? muted,
  ) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    mainAxisSize: MainAxisSize.min,
    children: [
      Align(
        alignment: Alignment.centerLeft,
        child: StatusBadge(
          label: project.status,
          tone: project.tone,
          style: context.text.titleSmall,
        ),
      ),
      if (project.repository != null || project.branch != null)
        _SplitLine(
          start: project.repository == null
              ? null
              : _IconText(
                  icon: const ProviderMark(ProviderKind.github, size: 18),
                  text: project.repository!,
                ),
          end: project.branch == null
              ? null
              : _IconText(
                  icon: const Icon(LucideIcons.gitBranch, size: 18),
                  text: project.branch!,
                ),
        ),
      if (project.message != null || project.updated != null)
        _SplitLine(
          start: project.message == null
              ? null
              : Text(
                  project.message!,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: muted,
                ),
          end: project.updated == null
              ? null
              : Text(project.updated!, style: muted),
        ),
      if (!dense) ...[
        const SizedBox(height: AppSpacing.md),
        Sparkline(
          values: project.buildSeconds,
          color: project.tone.color(colors),
          metric: 'Build duration',
          unit: 's',
        ),
        if (project.provider case final provider?) ...[
          const SizedBox(height: AppSpacing.md),
          Align(
            alignment: Alignment.centerLeft,
            child: _IconText(
              icon: ProviderMark(provider, size: 18),
              text: provider.label,
            ),
          ),
        ],
      ],
    ],
  );
}

/// Two metadata lines with aligned separators, as in reference 01A.
class _DenseDetails extends StatelessWidget {
  const _DenseDetails(this.project);

  final ProjectSummary project;

  @override
  Widget build(BuildContext context) {
    final first = MediaQuery.textScalerOf(context).scale(76);
    final separator = Container(
      width: 1,
      height: 16,
      margin: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
      color: context.colors.border,
    );
    return Column(
      children: [
        Row(
          children: [
            ConstrainedBox(
              constraints: BoxConstraints(minWidth: first),
              child: StatusBadge(label: project.status, tone: project.tone),
            ),
            if (project.repository case final repository?) ...[
              separator,
              Expanded(
                child: _IconText(
                  icon: const ProviderMark(ProviderKind.github, size: 18),
                  text: repository,
                  maxLines: 1,
                ),
              ),
            ],
          ],
        ),
        if (project.branch != null || project.message != null) ...[
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              SizedBox(
                width: first,
                child: _IconText(
                  icon: const Icon(LucideIcons.gitBranch, size: 16),
                  text: project.branch ?? 'No branch',
                  maxLines: 1,
                ),
              ),
              separator,
              Expanded(
                child: Text(
                  project.message ?? '',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.text.bodyMedium,
                ),
              ),
              if (project.updated case final updated?) ...[
                separator,
                Text(updated, style: context.text.bodyMedium),
              ],
            ],
          ),
        ],
      ],
    );
  }
}

/// One line of the project list. Place inside [AppCard.rows].
class ProjectRow extends StatelessWidget {
  const ProjectRow({
    required this.project,
    required this.onOpen,
    required this.onPin,
    required this.menu,
    super.key,
  });

  final ProjectSummary project;
  final VoidCallback onOpen;
  final VoidCallback onPin;
  final List<AppMenuItem> menu;

  @override
  Widget build(BuildContext context) => TapSurface(
    onTap: onOpen,
    radius: 0,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.xs,
        AppSpacing.md,
      ),
      child: Row(
        children: [
          project.avatar,
          const SizedBox(width: AppSpacing.md),
          Expanded(
            // Status moves under the name instead of being cut off.
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.xs,
              children: [
                _Title(project),
                ConstrainedBox(
                  // Equal widths keep the status dots in one column.
                  constraints: BoxConstraints(
                    minWidth: MediaQuery.textScalerOf(
                      context,
                    ).scale(MediaQuery.sizeOf(context).width < 600 ? 76 : 120),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      StatusBadge(label: project.status, tone: project.tone),
                      if (project.updated != null)
                        Padding(
                          padding: const EdgeInsets.only(left: 16),
                          child: Text(
                            project.updated!,
                            style: context.text.bodySmall?.copyWith(
                              color: context.colors.secondary,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          _Actions(project, onPin, menu),
        ],
      ),
    ),
  );
}

/// Loading placeholder with the geometry of [ProjectCard].
class ProjectCardSkeleton extends StatelessWidget {
  const ProjectCardSkeleton({this.dense = false, super.key});

  final bool dense;

  @override
  Widget build(BuildContext context) => Skeleton(
    child: AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          const Row(
            children: [
              SkeletonBox(width: 48, height: 48, radius: 10),
              SizedBox(width: AppSpacing.lg),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SkeletonBox(width: 96, height: 16),
                    SizedBox(height: AppSpacing.sm),
                    SkeletonBox(width: 128),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          const SkeletonBox(width: 72),
          const SizedBox(height: AppSpacing.md),
          const SkeletonBox(),
          const SizedBox(height: AppSpacing.md),
          const SkeletonBox(),
          if (!dense) ...[
            const SizedBox(height: AppSpacing.lg),
            const SkeletonBox(height: 32),
            const SizedBox(height: AppSpacing.md),
            const SkeletonBox(width: 88),
          ],
        ],
      ),
    ),
  );
}
