import 'package:devdock/app/demo_environment.dart';
import 'package:devdock/app/providers.dart';
import 'package:devdock/app/routes.dart';
import 'package:devdock/features/actions/presentation/review.dart';
import 'package:devdock/features/common/project_look.dart';
import 'package:devdock/features/projects/application/workspace_providers.dart';
import 'package:devdock/features/projects/presentation/environments.dart';
import 'package:devdock/features/remote/application/remote.dart';
import 'package:devdock/ui/theme/tokens.dart';
import 'package:devdock/ui/widgets/app_card.dart';
import 'package:devdock/ui/widgets/controls.dart';
import 'package:devdock/ui/widgets/messages.dart';
import 'package:devdock/ui/widgets/overlays.dart';
import 'package:devdock/ui/widgets/rows.dart';
import 'package:devdock/ui/widgets/skeleton.dart';
import 'package:devdock_core/demo.dart';
import 'package:devdock_core/devdock_core.dart';
import 'package:devdock_provider_sdk/devdock_provider_sdk.dart';
import 'package:devdock_storage/devdock_storage.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Adds an account to the workspace, or restores access with [reconnect], and
/// opens it.
Future<void> showConnectService(
  BuildContext context,
  WorkspaceId workspace, {
  Connection? reconnect,
}) async {
  final connection = await showAppOverlay<Connection>(
    context,
    title: reconnect == null
        ? 'Connect service'
        : 'Reconnect ${reconnect.label}',
    builder: (_) => _ConnectService(workspace, reconnect),
  );
  if (connection == null || !context.mounted) return;
  showMessage(context, '${connection.label} connected');
  context.go(serviceLocation(workspace, connection.id));
}

class _ConnectService extends ConsumerStatefulWidget {
  const _ConnectService(this.workspace, this.reconnect);

  final WorkspaceId workspace;
  final Connection? reconnect;

  @override
  ConsumerState<_ConnectService> createState() => _ConnectServiceState();
}

class _ConnectServiceState extends ConsumerState<_ConnectService> {
  final _label = TextEditingController();
  late String? _provider = widget.reconnect?.provider;
  String? _account;
  (AccountInfo, Capabilities, List<RemoteResource>)? _found;
  String? _error;
  String? _labelError;
  bool _busy = false;

  @override
  void dispose() {
    _label.dispose();
    super.dispose();
  }

  /// Asks the provider who this is before anything is saved.
  Future<void> _check(String account) async {
    setState(() {
      _account = account;
      _error = null;
    });
    final remote = ref.read(remoteProvider);
    final adapter = remote.adapter<ProviderAdapter>(_provider!)!;
    final request = remote.context(
      widget.workspace,
      DemoSecrets.pending(account),
    );
    try {
      final info = await adapter.identify(request);
      final expected = widget.reconnect?.externalAccountId;
      if (expected != null && info.externalAccountId != expected) {
        _fail('This is ${info.name}, another account. Choose the same one.');
        return;
      }
      final capabilities = await adapter.capabilities(request);
      final resources = await collectPages(
        (query) => adapter.discover(request, query),
        idOf: (resource) => '${resource.kind}/${resource.remoteId}',
      );
      if (!mounted) return;
      setState(() {
        _found = (info, capabilities, resources.items);
        _label.text = widget.reconnect?.label ?? info.name;
      });
    } on ProviderFailure catch (e) {
      _fail(failureMessage(e.kind));
    }
  }

  void _fail(String message) {
    if (!mounted) return;
    setState(() {
      _account = null;
      _error = message;
    });
  }

  Future<void> _connect() async {
    if (_busy) return;
    final (info, _, resources) = _found!;
    setState(() => _busy = true);
    try {
      final connection = await ref
          .read(connectionRepositoryProvider)
          .connect(
            widget.workspace,
            NewConnection(
              provider: _provider!,
              externalAccountId: info.externalAccountId,
              label: _label.text,
            ),
            _account!,
          );
      await ref
          .read(resourceRepositoryProvider)
          .upsertAll(connection.id, resources);
      await ref
          .read(activityRepositoryProvider)
          .record(
            widget.workspace,
            ActivityEvent(
              key: 'connect/${randomId()}',
              time: ref.read(clockProvider).now(),
              kind: ActivityKind.change,
              title: '${providerLabel(_provider!)} connected',
              subtitle: connection.label,
              provider: _provider,
              connectionId: connection.id,
            ),
          );
      ref.read(syncProvider(widget.workspace).notifier).refresh().ignore();
      if (mounted) Navigator.pop(context, connection);
    } on Exception catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _labelError = e is VaultException
            ? 'The secret could not be saved on this device.'
            : storageMessage(e);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final environment = ref.watch(appEnvironmentProvider);
    final providers = environment.isDemo
        ? DemoData.providerNames.keys.toList()
        : const <String>[];
    if (providers.isEmpty) {
      return const StateMessage(
        icon: LucideIcons.plug,
        title: 'No services available yet',
        message:
            'This version cannot connect to real accounts. Try the demo to '
            'see how it works.',
      );
    }
    final muted = context.text.bodyMedium?.copyWith(
      color: context.colors.secondary,
    );
    final provider = _provider;
    if (provider == null) {
      return AppCard.rows(
        children: [
          for (final id in providers)
            EntryRow(
              leading: providerIcon(id),
              title: providerLabel(id),
              onTap: () => setState(() => _provider = id),
            ),
        ],
      );
    }
    final found = _found;
    if (found == null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'The demo signs in to ${providerLabel(provider)} with a made-up '
            'account. No real service is contacted.',
            style: muted,
          ),
          const SizedBox(height: AppSpacing.lg),
          if (_error case final error?) ...[
            InlineNotice(icon: LucideIcons.circleAlert, text: error),
            const SizedBox(height: AppSpacing.lg),
          ],
          if (_account != null)
            const SkeletonRows(count: 2)
          else
            AppCard.rows(
              children: [
                for (final MapEntry(key: account, value: name)
                    in DemoData.accounts.entries)
                  EntryRow(
                    leading: providerIcon(provider),
                    title: name,
                    subtitle: 'Demo account',
                    onTap: () => _check(account),
                  ),
              ],
            ),
          if (widget.reconnect == null) ...[
            const SizedBox(height: AppSpacing.lg),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: () => setState(() {
                  _provider = null;
                  _error = null;
                }),
                icon: const Icon(LucideIcons.arrowLeft),
                label: const Text('Other service'),
              ),
            ),
          ],
        ],
      );
    }
    final (info, capabilities, resources) = found;
    final canWrite = capabilities.allowed.any((c) => c.isWrite);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppCard(
          child: Column(
            children: [
              PropertyRow(
                icon: LucideIcons.user,
                label: 'Account',
                value: info.name,
              ),
              PropertyRow(
                icon: LucideIcons.shieldCheck,
                label: 'Access',
                value: canWrite ? 'Read and write' : 'Read only',
              ),
              PropertyRow(
                icon: LucideIcons.box,
                label: 'Resources',
                value: '${resources.length}',
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        AppTextField(
          label: 'Label',
          controller: _label,
          helper: 'Helps you tell accounts apart.',
          error: _labelError,
          onSubmitted: (_) => _connect(),
        ),
        const SizedBox(height: AppSpacing.xxl),
        FormButtons(label: 'Connect', onSubmit: _busy ? null : _connect),
      ],
    );
  }
}
