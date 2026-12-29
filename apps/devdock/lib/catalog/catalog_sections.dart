import 'package:devdock/app/shell/app_section.dart';
import 'package:devdock/app/shell/bottom_navigation.dart';
import 'package:devdock/app/shell/brand_mark.dart';
import 'package:devdock/app/shell/side_navigation.dart';
import 'package:devdock/app/shell/workspace_picker.dart';
import 'package:devdock/catalog/catalog_data.dart';
import 'package:devdock/ui/theme/tokens.dart';
import 'package:devdock/ui/widgets/app_card.dart';
import 'package:devdock/ui/widgets/app_icon_button.dart';
import 'package:devdock/ui/widgets/async_panel.dart';
import 'package:devdock/ui/widgets/card_grid.dart';
import 'package:devdock/ui/widgets/controls.dart';
import 'package:devdock/ui/widgets/initials_avatar.dart';
import 'package:devdock/ui/widgets/menus.dart';
import 'package:devdock/ui/widgets/messages.dart';
import 'package:devdock/ui/widgets/overlays.dart';
import 'package:devdock/ui/widgets/page_header.dart';
import 'package:devdock/ui/widgets/project_card.dart';
import 'package:devdock/ui/widgets/provider_mark.dart';
import 'package:devdock/ui/widgets/skeleton.dart';
import 'package:devdock/ui/widgets/sparkline.dart';
import 'package:devdock/ui/widgets/status_badge.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

const List<(String, Widget)> catalogSections = [
  ('Colors', _Colors()),
  ('Type', _Type()),
  ('Status', _Statuses()),
  ('Icons', _Icons()),
  ('Buttons', _Buttons()),
  ('Inputs', _Inputs()),
  ('Filters and menus', _Filters()),
  ('Overlays', _Overlays()),
  ('Page header', _Headers()),
  ('Project cards', _Cards()),
  ('Project cards, mobile', _DenseCards()),
  ('Project list', _Rows()),
  ('Skeletons', _Skeletons()),
  ('Panel states', _Panels()),
  ('Navigation', _Navigation()),
];

void _noop() {}

class _Flow extends StatelessWidget {
  const _Flow(this.children);

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: AppSpacing.lg,
    runSpacing: AppSpacing.md,
    crossAxisAlignment: WrapCrossAlignment.center,
    children: children,
  );
}

/// Same column rule as [SliverCardGrid], for a page that is not a sliver.
class _Grid extends StatelessWidget {
  const _Grid(this.children);

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => CustomScrollView(
    shrinkWrap: true,
    physics: const NeverScrollableScrollPhysics(),
    slivers: [
      SliverCardGrid(
        itemCount: children.length,
        itemBuilder: (_, index) => children[index],
      ),
    ],
  );
}

class _Colors extends StatelessWidget {
  const _Colors();

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return _Flow([
      for (final (name, color) in [
        ('background', c.background),
        ('surface', c.surface),
        ('elevated', c.elevated),
        ('border', c.border),
        ('primary', c.primary),
        ('secondary', c.secondary),
        ('success', c.success),
        ('warning', c.warning),
        ('error', c.error),
        ('building', c.building),
      ])
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: color,
                border: Border.all(color: c.border),
                borderRadius: BorderRadius.circular(AppRadius.control),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Text(name, style: context.text.bodySmall),
          ],
        ),
    ]);
  }
}

class _Type extends StatelessWidget {
  const _Type();

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text('Desktop title 28', style: context.text.headlineMedium),
      Text('Mobile title 24', style: context.text.headlineSmall),
      Text('Section 20', style: context.text.titleLarge),
      Text('Card title 16', style: context.text.titleMedium),
      Text('Body 14', style: context.text.bodyMedium),
      Text('Metadata 12', style: context.text.bodySmall),
      Text(
        '8ca21bf  10.0.2.15  [10:23:11]',
        style: context.text.bodyMedium?.copyWith(fontFamily: AppFonts.mono),
      ),
    ],
  );
}

class _Statuses extends StatelessWidget {
  const _Statuses();

  @override
  Widget build(BuildContext context) => const _Flow([
    StatusBadge(label: 'Ready', tone: StatusTone.success),
    StatusBadge(label: 'Building', tone: StatusTone.building),
    StatusBadge(label: 'Expiring soon', tone: StatusTone.warning),
    StatusBadge(label: 'Failed', tone: StatusTone.error),
    StatusBadge(label: 'Unknown', tone: StatusTone.neutral),
    StatusBadge(label: 'Stale', tone: StatusTone.neutral),
    StatusBadge(label: 'No deployment', tone: StatusTone.neutral),
    StatusBadge(label: 'Ready', tone: StatusTone.success, contained: true),
    SizedBox(
      width: 160,
      child: Sparkline(
        values: [41, 43, 42, 51, 44],
        color: Color(0xFF22C55E),
        metric: 'Build duration',
        unit: 's',
      ),
    ),
    SizedBox(
      width: 160,
      child: Sparkline(
        values: [41],
        color: Color(0xFF22C55E),
        metric: 'Build duration',
        unit: 's',
      ),
    ),
  ]);
}

class _Icons extends StatelessWidget {
  const _Icons();

  @override
  Widget build(BuildContext context) => _Flow([
    const BrandMark(),
    for (final provider in ProviderKind.values)
      Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          ProviderMark(provider, size: 24),
          const SizedBox(width: AppSpacing.sm),
          Text(provider.label),
        ],
      ),
    const InitialsAvatar('AR Projects'),
    const InitialsAvatar('Personal', round: true),
    const ProjectAvatar(color: Color(0xFFC4B5FD), letters: 'A'),
    const ProjectAvatar(color: Color(0xFFFFFFFF), letters: 'AR'),
    const ProjectAvatar(color: Color(0xFF3F3F46), icon: LucideIcons.codeXml),
  ]);
}

class _Buttons extends StatelessWidget {
  const _Buttons();

  @override
  Widget build(BuildContext context) => _Flow([
    FilledButton.icon(
      onPressed: _noop,
      icon: const Icon(LucideIcons.plus),
      label: const Text('New project'),
    ),
    OutlinedButton.icon(
      onPressed: _noop,
      icon: const Icon(LucideIcons.download),
      label: const Text('Import'),
    ),
    const TextButton(onPressed: _noop, child: Text('See all')),
    const FilledButton(onPressed: null, child: Text('Disabled')),
    const OutlinedButton(onPressed: null, child: Text('Disabled')),
    const AppIconButton(
      icon: LucideIcons.bell,
      label: 'Notifications',
      onPressed: _noop,
    ),
    const AppIconButton(
      icon: LucideIcons.star,
      label: 'Pin',
      style: IconButtonStyle.outlined,
      onPressed: _noop,
    ),
    const AppIconButton(
      icon: LucideIcons.plus,
      label: 'New project',
      style: IconButtonStyle.filled,
      onPressed: _noop,
    ),
  ]);
}

class _Inputs extends StatefulWidget {
  const _Inputs();

  @override
  State<_Inputs> createState() => _InputsState();
}

class _InputsState extends State<_Inputs> {
  bool _on = true;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.centerLeft,
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 480),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppSearchField(hint: 'Search projects...', onChanged: (_) {}),
          const SizedBox(height: AppSpacing.lg),
          const AppTextField(label: 'Name', hint: 'My project'),
          const SizedBox(height: AppSpacing.lg),
          const AppTextField(
            label: 'Address',
            hint: '203.0.113.10',
            mono: true,
            error: 'Enter a valid IPv4 address.',
          ),
          const SizedBox(height: AppSpacing.lg),
          const AppTextField(
            label: 'Access token',
            obscure: true,
            helper: 'Stored only on this device.',
          ),
          const SizedBox(height: AppSpacing.lg),
          const AppTextField(label: 'Zone', hint: 'Read only', enabled: false),
          const SizedBox(height: AppSpacing.lg),
          _Flow([
            for (final (label, value) in [
              ('Biometric lock', _on),
              ('Read-only mode', !_on),
            ])
              MergeSemantics(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(child: Text(label)),
                    const SizedBox(width: AppSpacing.sm),
                    Switch(
                      value: value,
                      onChanged: (_) => setState(() => _on = !_on),
                    ),
                  ],
                ),
              ),
          ]),
        ],
      ),
    ),
  );
}

class _Filters extends StatefulWidget {
  const _Filters();

  @override
  State<_Filters> createState() => _FiltersState();
}

class _FiltersState extends State<_Filters> {
  String _status = 'All';
  String _provider = 'all';
  bool _grid = true;

  @override
  Widget build(BuildContext context) => _Flow([
    for (final (label, count) in const [
      ('All', 6),
      ('Ready', 4),
      ('Building', 1),
      ('Failed', 1),
    ])
      FilterPill(
        label: label,
        count: count,
        selected: label == _status,
        onTap: () => setState(() => _status = label),
      ),
    AppSelect<String>(
      label: 'Provider',
      icon: LucideIcons.layers,
      value: _provider,
      options: const {
        'all': 'All providers',
        'vercel': 'Vercel',
        'cloudflare': 'Cloudflare',
      },
      onChanged: (value) => setState(() => _provider = value),
    ),
    IconSegments<bool>(
      value: _grid,
      onChanged: (value) => setState(() => _grid = value),
      segments: const [
        IconSegment(value: true, icon: LucideIcons.layoutGrid, label: 'Grid'),
        IconSegment(value: false, icon: LucideIcons.list, label: 'List'),
      ],
    ),
    const AppOverflowMenu(label: 'Actions', items: _menu),
  ]);
}

const _menu = [
  AppMenuItem(label: 'Rename', icon: LucideIcons.pencil, onSelected: _noop),
  AppMenuItem(label: 'Duplicate', icon: LucideIcons.copy, onSelected: null),
  AppMenuItem(
    label: 'Archive',
    icon: LucideIcons.archive,
    onSelected: _noop,
    destructive: true,
  ),
];

class _Overlays extends StatelessWidget {
  const _Overlays();

  @override
  Widget build(BuildContext context) => _Flow([
    OutlinedButton(
      onPressed: () => showAppOverlay<void>(
        context,
        title: 'Rename project',
        builder: (context) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const AppTextField(label: 'Name', hint: 'Aoyami'),
            const SizedBox(height: AppSpacing.xxl),
            FilledButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Save'),
            ),
          ],
        ),
      ),
      child: const Text('Open form'),
    ),
    OutlinedButton(
      onPressed: () => showConfirm(
        context,
        title: 'Remove connection?',
        message:
            'Projects stay on this device. Nothing is deleted from the '
            'provider.',
        confirmLabel: 'Remove',
        destructive: true,
      ),
      child: const Text('Open confirmation'),
    ),
  ]);
}

class _Headers extends StatelessWidget {
  const _Headers();

  @override
  Widget build(BuildContext context) => PageHeader(
    title: 'Projects',
    subtitle: 'Manage and deploy your applications.',
    actions: MediaQuery.sizeOf(context).width < 600
        ? const [
            AppIconButton(
              icon: LucideIcons.plus,
              label: 'New project',
              style: IconButtonStyle.filled,
              onPressed: _noop,
            ),
          ]
        : [
            OutlinedButton.icon(
              onPressed: _noop,
              icon: const Icon(LucideIcons.download),
              label: const Text('Import'),
            ),
            FilledButton.icon(
              onPressed: _noop,
              icon: const Icon(LucideIcons.plus),
              label: const Text('New project'),
            ),
          ],
  );
}

class _Cards extends StatelessWidget {
  const _Cards();

  @override
  Widget build(BuildContext context) => _Grid([
    for (final project in catalogProjects())
      ProjectCard(project: project, onOpen: _noop, onPin: _noop, menu: _menu),
  ]);
}

class _DenseCards extends StatelessWidget {
  const _DenseCards();

  @override
  Widget build(BuildContext context) => _Grid([
    for (final project in catalogProjects().take(4))
      ProjectCard(
        project: project,
        onOpen: _noop,
        onPin: _noop,
        menu: _menu,
        dense: true,
      ),
  ]);
}

class _Rows extends StatelessWidget {
  const _Rows();

  @override
  Widget build(BuildContext context) => AppCard.rows(
    children: [
      for (final project in catalogProjects(avatarSize: 40))
        ProjectRow(project: project, onOpen: _noop, onPin: _noop, menu: _menu),
    ],
  );
}

class _Skeletons extends StatelessWidget {
  const _Skeletons();

  @override
  Widget build(BuildContext context) => const _Grid([
    ProjectCardSkeleton(),
    ProjectCardSkeleton(dense: true),
    SkeletonRows(),
  ]);
}

class _Panels extends StatelessWidget {
  const _Panels();

  @override
  Widget build(BuildContext context) {
    Widget panel(
      AsyncValue<List<String>> value, {
      bool offline = false,
      String? permission,
      Widget? empty,
    }) => AsyncPanel<List<String>>(
      value: value,
      name: 'deployments',
      skeleton: const SkeletonRows(count: 2),
      isEmpty: (items) => items.isEmpty,
      empty: empty,
      isOffline: offline,
      lastSynced: '3 min ago',
      missingPermission: permission,
      onRetry: _noop,
      builder: (items) => AppCard.rows(
        children: [
          for (final item in items)
            Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Text(item),
            ),
        ],
      ),
    );
    const data = AsyncData(['Update landing and docs', 'Fix sitemap']);
    const failure = AsyncError<List<String>>('hidden', StackTrace.empty);
    return _Grid([
      panel(data),
      panel(const AsyncLoading()),
      panel(const AsyncData([])),
      panel(
        const AsyncData([]),
        empty: const StateMessage(
          icon: LucideIcons.searchX,
          title: 'No matching deployments',
          action: OutlinedButton(
            onPressed: _noop,
            child: Text('Clear filters'),
          ),
        ),
      ),
      panel(failure),
      // ignore: invalid_use_of_internal_member
      panel(failure.copyWithPrevious(data)),
      panel(data, offline: true),
      panel(const AsyncLoading(), offline: true),
      panel(data, permission: 'read deployments'),
    ]);
  }
}

class _Navigation extends StatefulWidget {
  const _Navigation();

  @override
  State<_Navigation> createState() => _NavigationState();
}

class _NavigationState extends State<_Navigation> {
  AppSection _current = AppSection.projects;

  @override
  Widget build(BuildContext context) {
    void select(AppSection section) => setState(() => _current = section);
    Widget side({required bool compact}) => SizedBox(
      height: 720,
      child: SideNavigation(
        compact: compact,
        workspaceName: 'AR Projects',
        onSwitchWorkspace: _noop,
        onToggle: _noop,
        current: _current,
        onSelect: select,
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const WorkspaceButton(name: 'AR Projects', onTap: _noop),
        const SizedBox(height: AppSpacing.lg),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 412),
          child: BottomNavigation(current: _current, onSelect: select),
        ),
        const SizedBox(height: AppSpacing.lg),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            side(compact: false),
            const SizedBox(width: AppSpacing.md),
            side(compact: true),
          ],
        ),
      ],
    );
  }
}
