import 'package:devdock/app/routes.dart';
import 'package:devdock/features/actions/application/action_providers.dart';
import 'package:devdock/features/actions/presentation/review.dart';
import 'package:devdock/features/common/project_look.dart';
import 'package:devdock/features/dns/presentation/record_form.dart';
import 'package:devdock/features/projects/application/workspace_providers.dart';
import 'package:devdock/features/remote/application/remote.dart';
import 'package:devdock/ui/format.dart';
import 'package:devdock/ui/theme/tokens.dart';
import 'package:devdock/ui/widgets/app_card.dart';
import 'package:devdock/ui/widgets/app_icon_button.dart';
import 'package:devdock/ui/widgets/app_tabs.dart';
import 'package:devdock/ui/widgets/async_panel.dart';
import 'package:devdock/ui/widgets/controls.dart';
import 'package:devdock/ui/widgets/detail_bar.dart';
import 'package:devdock/ui/widgets/menus.dart';
import 'package:devdock/ui/widgets/messages.dart';
import 'package:devdock/ui/widgets/page_scroll.dart';
import 'package:devdock/ui/widgets/rows.dart';
import 'package:devdock/ui/widgets/section_title.dart';
import 'package:devdock/ui/widgets/skeleton.dart';
import 'package:devdock/ui/widgets/status_badge.dart';
import 'package:devdock/ui/widgets/tap_surface.dart';
import 'package:devdock_core/devdock_core.dart';
import 'package:devdock_provider_sdk/devdock_provider_sdk.dart';
import 'package:devdock_storage/devdock_storage.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// A domain with its DNS records. [record] is the one being edited, or
/// [newRecord].
class ZoneScreen extends ConsumerStatefulWidget {
  const ZoneScreen({
    required this.workspace,
    required this.connection,
    required this.zone,
    required this.tab,
    this.record,
    super.key,
  });

  static const newRecord = 'new';

  final WorkspaceId workspace;
  final ConnectionId connection;
  final ResourceId zone;
  final ZoneTab tab;
  final String? record;

  @override
  ConsumerState<ZoneScreen> createState() => _ZoneScreenState();
}

class _ZoneScreenState extends ConsumerState<ZoneScreen> {
  static const _panelWidth = 380.0;
  static const _minTableWidth = 600.0;

  final _search = TextEditingController();

  /// Keeps what was typed when a resize moves the form.
  final _form = GlobalKey();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  String get _zoneLocation =>
      zoneLocation(widget.workspace, widget.connection, widget.zone);

  void _edit(String record) => context.go(
    recordLocation(widget.workspace, widget.connection, widget.zone, record),
  );

  ActionTarget _target(
    Connection connection,
    Resource zone, [
    DnsRecord? record,
  ]) => ActionTarget(
    providerId: connection.provider,
    connectionId: connection.id,
    scopeId: connection.scopeId,
    workspaceId: widget.workspace,
    kind: record == null ? zone.kind : DnsRecord.kind,
    remoteId: record?.id ?? zone.remoteId,
    parentKind: record == null ? null : zone.kind,
    parentId: record == null ? null : zone.remoteId,
    name: record == null ? zone.safeName : _fullName(record, zone),
  );

  static String _fullName(DnsRecord record, Resource zone) =>
      record.name == '@' ? zone.safeName : '${record.name}.${zone.safeName}';

  static const _fields = {
    'type': 'Type',
    'name': 'Name',
    'content': 'Content',
    'proxied': 'Proxy status',
    'ttl': 'TTL',
  };
  static const _values = {
    'proxied': {'true': 'Proxied', 'false': 'DNS only'},
    'ttl': {'1': 'Auto'},
  };

  Future<void> _save(
    Connection connection,
    Resource zone,
    DnsRecord? record,
    Map<String, String> values,
  ) async {
    final target = _target(connection, zone, record);
    final done = await reviewAction(
      context,
      resourceId: zone.id,
      request: ActionRequest(
        operation: record == null
            ? Operations.createRecord
            : Operations.updateRecord,
        target: target,
        scope: ref.read(requestScopeProvider(widget.workspace)),
        values: values,
      ),
      texts: ReviewTexts(
        title: record == null ? 'Review new record' : 'Review changes',
        context:
            '${providerLabel(connection.provider)} • ${connection.label} • '
            '${target.name}',
        confirmLabel: record == null ? 'Add record' : 'Save changes',
        done: record == null ? 'Record added' : 'Record updated',
        activity: record == null ? 'DNS record added' : 'DNS record updated',
        fields: _fields,
        values: _values,
      ),
    );
    if (!done || !mounted) return;
    ref.invalidate(dnsRecordsProvider(remoteKey(widget.workspace, zone)));
    context.go(_zoneLocation);
  }

  Future<void> _delete(
    Connection connection,
    Resource zone,
    DnsRecord record,
  ) async {
    final target = _target(connection, zone, record);
    final done = await reviewAction(
      context,
      resourceId: zone.id,
      request: ActionRequest(
        operation: Operations.deleteRecord,
        target: target,
        scope: ref.read(requestScopeProvider(widget.workspace)),
      ),
      texts: ReviewTexts(
        title: 'Delete ${record.type} record?',
        context:
            '${providerLabel(connection.provider)} • ${connection.label} • '
            '${target.name} → ${record.content}',
        confirmLabel: 'Delete record',
        done: 'Record deleted',
        activity: 'DNS record deleted',
      ),
    );
    if (!done || !mounted) return;
    ref.invalidate(dnsRecordsProvider(remoteKey(widget.workspace, zone)));
    if (widget.record == record.id) context.go(_zoneLocation);
  }

  @override
  Widget build(BuildContext context) {
    final compact = isCompact(context);
    final parent = serviceLocation(widget.workspace, widget.connection);
    final connection = ref.watch(
      connectionProvider((widget.workspace, widget.connection)),
    );
    final known = ref.watch(knownResourcesProvider(widget.connection));
    final zone = known.value
        ?.where((r) => r.id == widget.zone && r.kind == 'zone')
        .firstOrNull;
    if (connection == null || zone == null) {
      final loading =
          known.isLoading ||
          ref.watch(workspaceDataProvider(widget.workspace)).isLoading;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (compact) DetailBar(parent: parent),
          Expanded(
            child: PageScroll.children(
              children: [
                if (loading)
                  const SkeletonRows()
                else
                  const StateMessage(
                    icon: LucideIcons.globe,
                    title: 'Domain not found',
                    message: 'It does not belong to this workspace.',
                  ),
              ],
            ),
          ),
        ],
      );
    }

    final key = remoteKey(widget.workspace, zone);
    final records = ref.watch(dnsRecordsProvider(key));
    return LayoutBuilder(
      builder: (context, constraints) {
        final padding = compact ? AppSpacing.lg : AppSpacing.xxxl;
        final available = constraints.maxWidth - 2 * padding;
        final hasRoomForPanel =
            available - _panelWidth - AppSpacing.lg >= _minTableWidth;
        final form = widget.record == null
            ? null
            : _editor(connection, zone, records);
        final onlyForm = form != null && !hasRoomForPanel;
        final page = PageScroll.children(
          memory: '${widget.workspace.value}/zone/${zone.id.value}',
          onRefresh: () async => ref.invalidate(dnsRecordsProvider(key)),
          children: [
            _header(connection, zone, compact),
            const SizedBox(height: AppSpacing.lg),
            AppTabs(
              tabs: const {ZoneTab.overview: 'Overview', ZoneTab.dns: 'DNS'},
              value: widget.tab,
              onChanged: (tab) => context.go(
                zoneLocation(
                  widget.workspace,
                  widget.connection,
                  widget.zone,
                  tab: tab,
                ),
              ),
            ),
            SizedBox(height: compact ? AppSpacing.lg : AppSpacing.xxl),
            if (widget.tab == ZoneTab.overview)
              _Overview(widget.workspace, zone, records)
            else
              _recordPanel(connection, zone, records, compact),
          ],
        );
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (compact)
              DetailBar(
                parent: onlyForm ? _zoneLocation : parent,
                title: onlyForm ? _formTitle : null,
              ),
            Expanded(
              child: onlyForm
                  ? PageScroll.children(
                      children: [
                        if (compact)
                          form
                        else
                          AppCard(
                            padding: const EdgeInsets.all(AppSpacing.xxl),
                            child: form,
                          ),
                      ],
                    )
                  : form == null
                  ? page
                  : Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(child: page),
                        SizedBox(
                          width: _panelWidth + AppSpacing.lg,
                          child: SingleChildScrollView(
                            padding: const EdgeInsets.fromLTRB(
                              0,
                              AppSpacing.xxxl,
                              AppSpacing.lg,
                              AppSpacing.xxxl,
                            ),
                            child: AppCard(
                              padding: const EdgeInsets.all(AppSpacing.xxl),
                              child: form,
                            ),
                          ),
                        ),
                      ],
                    ),
            ),
          ],
        );
      },
    );
  }

  String get _formTitle =>
      widget.record == ZoneScreen.newRecord ? 'Add record' : 'Edit record';

  Widget _editor(
    Connection connection,
    Resource zone,
    AsyncValue<Synced<List<DnsRecord>>> records,
  ) {
    final isNew = widget.record == ZoneScreen.newRecord;
    final record = records.value?.value
        .where((r) => r.id == widget.record)
        .firstOrNull;
    void close() => context.go(_zoneLocation);
    if (!isNew && record == null) {
      return records.isLoading
          ? const SkeletonRows(count: 2)
          : StateMessage(
              icon: LucideIcons.searchX,
              title: 'Record not found',
              action: OutlinedButton(
                onPressed: close,
                child: const Text('Close'),
              ),
            );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!isCompact(context)) ...[
          SectionTitle(
            _formTitle,
            action: AppIconButton(
              icon: LucideIcons.x,
              label: 'Close',
              onPressed: close,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
        ],
        KeyedSubtree(
          key: _form,
          child: RecordForm(
            // Another record starts with its own values.
            key: ValueKey(widget.record),
            record: record,
            canSave: !(records.value?.isOffline ?? true),
            onCancel: close,
            onReview: (values) => _save(connection, zone, record, values),
          ),
        ),
      ],
    );
  }

  Widget _header(Connection connection, Resource zone, bool compact) {
    final status = ref
        .watch(resourceStatusProvider(remoteKey(widget.workspace, zone)))
        .value;
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: AppSpacing.xxl,
      runSpacing: AppSpacing.sm,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            providerIcon(connection.provider, size: compact ? 40 : 56),
            const SizedBox(width: AppSpacing.xl),
            Flexible(
              child: Semantics(
                header: true,
                child: Text(
                  zone.safeName,
                  style: compact
                      ? context.text.headlineSmall
                      : context.text.headlineMedium,
                ),
              ),
            ),
          ],
        ),
        if (connection.state != LinkState.connected)
          StatusBadge(
            label: linkLook(connection.state).$1,
            tone: linkLook(connection.state).$2,
            contained: true,
          )
        else if (status != null)
          StatusBadge(
            label: resourceStatusLabel(zone.kind, status.value),
            tone: status.isOffline
                ? StatusTone.neutral
                : statusLook(status.value).$2,
            contained: true,
          ),
      ],
    );
  }

  Widget _recordPanel(
    Connection connection,
    Resource zone,
    AsyncValue<Synced<List<DnsRecord>>> records,
    bool compact,
  ) {
    final heading = SectionTitle(
      'DNS records',
      action: FilledButton.icon(
        onPressed: records.hasValue && !records.requireValue.isOffline
            ? () => _edit(ZoneScreen.newRecord)
            : null,
        icon: const Icon(LucideIcons.plus),
        label: const Text('Add record'),
      ),
    );
    final synced = records.value;
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        heading,
        const SizedBox(height: AppSpacing.lg),
        AppSearchField(
          hint: 'Search records...',
          controller: _search,
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: AppSpacing.lg),
        AsyncPanel(
          value: records,
          name: 'records',
          skeleton: const SkeletonRows(),
          isOffline:
              isOfflineError(records.error) || (synced?.isOffline ?? false),
          lastSynced: synced == null
              ? null
              : watchTime(ref).ago(synced.fetchedAt),
          onRetry: () => ref.invalidate(
            dnsRecordsProvider(remoteKey(widget.workspace, zone)),
          ),
          isEmpty: (records) => records.value.isEmpty,
          builder: (records) {
            final words = _search.text.trim().toLowerCase();
            final shown = [
              for (final record in records.value)
                if ('${record.type} ${record.name} ${record.content}'
                    .toLowerCase()
                    .contains(words))
                  record,
            ];
            if (shown.isEmpty) {
              return StateMessage(
                icon: LucideIcons.searchX,
                title: 'No matching records',
                action: OutlinedButton(
                  onPressed: () => setState(_search.clear),
                  child: const Text('Clear search'),
                ),
              );
            }
            return _RecordTable(
              records: shown,
              selected: widget.record,
              onEdit: (record) => _edit(record.id),
              onDelete: records.isOffline
                  ? null
                  : (record) => _delete(connection, zone, record),
            );
          },
        ),
      ],
    );
    return compact
        ? content
        : AppCard(
            padding: const EdgeInsets.all(AppSpacing.xxl),
            child: content,
          );
  }
}

class _Overview extends ConsumerWidget {
  const _Overview(this.workspace, this.zone, this.records);

  final WorkspaceId workspace;
  final Resource zone;
  final AsyncValue<Synced<List<DnsRecord>>> records;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(workspaceDataProvider(workspace)).value;
    final users = [
      for (final project in data?.projects ?? const <ProjectData>[])
        if (project.environments.any(
          (e) => e.links.any((l) => l.resource.id == zone.id),
        ))
          project.project.name,
    ];
    final synced = records.value;
    return AppCard(
      child: Column(
        children: [
          PropertyRow(
            icon: LucideIcons.globe,
            label: 'Domain',
            value: zone.safeName,
          ),
          PropertyRow(
            icon: LucideIcons.list,
            label: 'Records',
            value: synced == null ? 'Unknown' : '${synced.value.length}',
          ),
          PropertyRow(
            icon: LucideIcons.layers,
            label: 'Used by',
            value: users.isEmpty ? 'No project' : users.join(', '),
          ),
          if (synced != null)
            PropertyRow(
              icon: LucideIcons.refreshCw,
              label: 'Last synced',
              value: watchTime(ref).ago(synced.fetchedAt),
            ),
        ],
      ),
    );
  }
}

/// A table on wide panels, stacked entries on narrow ones.
class _RecordTable extends StatelessWidget {
  const _RecordTable({
    required this.records,
    required this.selected,
    required this.onEdit,
    required this.onDelete,
  });

  final List<DnsRecord> records;
  final String? selected;
  final ValueChanged<DnsRecord> onEdit;
  final ValueChanged<DnsRecord>? onDelete;

  static const _flex = [3, 3, 6, 4, 2];
  static const _menuWidth = 48.0;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
      if (constraints.maxWidth / scale < 540) {
        return AppCard.rows(
          children: [for (final record in records) _stacked(context, record)],
        );
      }
      final heading = context.text.labelLarge?.copyWith(
        color: context.colors.secondary,
      );
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ExcludeSemantics(
            child: _cells([
              for (final text in const [
                'Type',
                'Name',
                'Content',
                'Proxy',
                'TTL',
              ])
                Text(text, style: heading),
            ], const SizedBox(width: _menuWidth)),
          ),
          for (final record in records) ...[
            const Divider(),
            _row(context, record),
          ],
          const Divider(),
        ],
      );
    },
  );

  Widget _cells(List<Widget> cells, Widget end) => Padding(
    padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: Row(
        children: [
          const SizedBox(width: AppSpacing.md),
          for (final (index, cell) in cells.indexed)
            Expanded(
              flex: _flex[index],
              child: Padding(
                padding: const EdgeInsets.only(right: AppSpacing.sm),
                child: Align(alignment: Alignment.centerLeft, child: cell),
              ),
            ),
          end,
        ],
      ),
    ),
  );

  Widget _menu(DnsRecord record) => AppOverflowMenu(
    label: 'Actions for ${record.type} ${record.name}',
    items: [
      AppMenuItem(
        label: 'Edit',
        icon: LucideIcons.pencil,
        onSelected: () => onEdit(record),
      ),
      AppMenuItem(
        label: 'Delete',
        icon: LucideIcons.trash2,
        destructive: true,
        onSelected: onDelete == null ? null : () => onDelete!(record),
      ),
    ],
  );

  static StatusBadge _proxy(BuildContext context, DnsRecord record) =>
      StatusBadge(
        label: record.isProxied ? 'Proxied' : 'DNS only',
        tone: record.isProxied ? StatusTone.success : StatusTone.neutral,
        style: context.text.bodyMedium,
      );

  static String _ttl(DnsRecord record) =>
      record.ttl == DnsRecord.automaticTtl ? 'Auto' : '${record.ttl} s';

  Widget _row(BuildContext context, DnsRecord record) {
    final isSelected = record.id == selected;
    final style = context.text.bodyMedium;
    return Semantics(
      button: true,
      selected: isSelected,
      child: TapSurface(
        color: isSelected ? context.colors.elevated : Colors.transparent,
        borderColor: isSelected ? context.colors.border : null,
        onTap: () => onEdit(record),
        child: _cells([
          _TypeTag(record.type),
          Text(record.name, style: style),
          Text(record.content, style: style),
          _proxy(context, record),
          Text(_ttl(record), style: style),
        ], SizedBox(width: _menuWidth, child: _menu(record))),
      ),
    );
  }

  Widget _stacked(BuildContext context, DnsRecord record) {
    final muted = context.text.bodyMedium?.copyWith(
      color: context.colors.secondary,
    );
    return Semantics(
      button: true,
      child: TapSurface(
        radius: 0,
        onTap: () => onEdit(record),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.md,
            AppSpacing.xs,
            AppSpacing.md,
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: AppSpacing.md,
                      runSpacing: AppSpacing.xs,
                      children: [
                        _TypeTag(record.type),
                        Text(record.name, style: context.text.titleSmall),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(record.content, style: context.text.bodyMedium),
                    const SizedBox(height: AppSpacing.xs),
                    Wrap(
                      spacing: AppSpacing.lg,
                      children: [
                        _proxy(context, record),
                        Text('TTL ${_ttl(record)}', style: muted),
                      ],
                    ),
                  ],
                ),
              ),
              _menu(record),
            ],
          ),
        ),
      ),
    );
  }
}

class _TypeTag extends StatelessWidget {
  const _TypeTag(this.type);

  final String type;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(
      horizontal: AppSpacing.md,
      vertical: AppSpacing.xs,
    ),
    decoration: BoxDecoration(
      border: Border.all(color: context.colors.border),
      borderRadius: BorderRadius.circular(6),
    ),
    child: Text(type, style: context.text.labelMedium),
  );
}
