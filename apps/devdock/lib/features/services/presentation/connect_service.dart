import 'package:devdock/app/app_secrets.dart';
import 'package:devdock/app/providers.dart';
import 'package:devdock/app/routes.dart';
import 'package:devdock/features/actions/presentation/review.dart';
import 'package:devdock/features/common/links.dart';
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
import 'package:devdock_provider_github/devdock_provider_github.dart';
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

/// How to get a token for a provider.
typedef _TokenHelp = ({Uri page, String text, String? broadPrefix});

final _tokenHelp = <String, _TokenHelp>{
  GitHubProvider.id: (
    page: GitHubProvider.newTokenPage,
    text:
        'Create a fine-grained token with read access to Contents, Actions '
        'and Pull requests. For an organization, choose it as the resource '
        'owner. DevDock sees only the repositories you select.',
    // A classic token.
    broadPrefix: 'ghp_',
  ),
};

class _ConnectService extends ConsumerStatefulWidget {
  const _ConnectService(this.workspace, this.reconnect);

  final WorkspaceId workspace;
  final Connection? reconnect;

  @override
  ConsumerState<_ConnectService> createState() => _ConnectServiceState();
}

class _ConnectServiceState extends ConsumerState<_ConnectService> {
  final _label = TextEditingController();
  final _token = TextEditingController();
  late final AppSecrets _secrets = ref.read(appEnvironmentProvider).secrets;
  late String? _provider = widget.reconnect?.provider;

  /// Withdrawn when this closes. Nothing is saved before Connect.
  ConnectionId? _session;
  String _secret = '';
  (AccountInfo, Capabilities, List<RemoteResource>)? _found;

  /// Owner whose resources are used, or empty for everything the token sees.
  late String _owner = widget.reconnect?.scopeId ?? '';
  String? _error;
  String? _labelError;
  bool _busy = false;

  @override
  void dispose() {
    _label.dispose();
    _token.dispose();
    _withdraw();
    super.dispose();
  }

  void _withdraw() {
    if (_session case final session?) _secrets.withdraw(session);
    _session = null;
  }

  /// Asks the provider who this is before anything is saved.
  Future<void> _check(String secret) async {
    if (secret.isEmpty) {
      setState(() => _error = 'Paste a token first.');
      return;
    }
    final session = _secrets.offer(secret);
    setState(() {
      _session = session;
      _secret = secret;
      _error = null;
    });
    final remote = ref.read(remoteProvider);
    final adapter = remote.adapter<ProviderAdapter>(_provider!)!;
    final request = remote.context(widget.workspace, session);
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
        limit: 100,
      );
      if (resources.failure case final failure?) throw failure;
      if (!mounted) return;
      final owners = _ownersOf(resources.items);
      setState(() {
        _found = (info, capabilities, resources.items);
        // A token for one organization is that organization's connection, so
        // the same person can add another one next to it.
        if (widget.reconnect == null &&
            owners.length == 1 &&
            owners.keys.single != info.externalAccountId) {
          _owner = owners.keys.single;
        }
        _label.text = widget.reconnect?.label ?? owners[_owner] ?? info.name;
        _token.clear();
      });
    } on ProviderFailure catch (e) {
      _fail(switch (e.kind) {
        ProviderErrorKind.unauthorized || ProviderErrorKind.noSecret =>
          'This token does not work. Check that it was copied completely and '
              'has not expired.',
        final kind => failureMessage(kind),
      });
    }
  }

  /// Name of each owner by ID.
  static Map<String, String> _ownersOf(List<RemoteResource> resources) => {
    for (final resource in resources)
      if ((resource.ownerId, resource.ownerName) case (final id?, final name?))
        id: name,
  };

  static List<RemoteResource> _inScope(
    List<RemoteResource> resources,
    String owner,
  ) => [
    for (final resource in resources)
      if (owner.isEmpty || resource.ownerId == owner) resource,
  ];

  void _fail(String message) {
    _withdraw();
    if (!mounted) return;
    setState(() {
      _secret = '';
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
              scopeId: _owner,
              label: _label.text,
            ),
            _secret,
          );
      await ref
          .read(resourceRepositoryProvider)
          .upsertAll(connection.id, _inScope(resources, _owner));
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
        : [
            for (final adapter in environment.providers.all)
              if (_tokenHelp.containsKey(adapter.providerId))
                adapter.providerId,
          ];
    if (providers.isEmpty) {
      return const StateMessage(
        icon: LucideIcons.plug,
        title: 'No services available',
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
            environment.isDemo
                ? 'The demo signs in to ${providerLabel(provider)} with a '
                      'made-up account. No real service is contacted.'
                : _tokenHelp[provider]!.text,
            style: muted,
          ),
          const SizedBox(height: AppSpacing.lg),
          if (_error case final error?) ...[
            InlineNotice(icon: LucideIcons.circleAlert, text: error),
            const SizedBox(height: AppSpacing.lg),
          ],
          if (_session != null)
            const SkeletonRows(count: 2)
          else if (!environment.isDemo) ...[
            Align(
              alignment: Alignment.centerLeft,
              child: OutlinedButton.icon(
                onPressed: () => openLink(
                  context,
                  ref,
                  _tokenHelp[provider]!.page,
                  title: 'Create a token',
                ),
                icon: const Icon(LucideIcons.externalLink),
                label: Text('Create token on ${providerLabel(provider)}'),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            AppTextField(
              label: 'Token',
              controller: _token,
              obscure: true,
              mono: true,
              helper: 'Kept only in the secure storage of this device.',
              onSubmitted: (token) => _check(token.trim()),
            ),
            const SizedBox(height: AppSpacing.xxl),
            FormButtons(
              label: 'Continue',
              onSubmit: () => _check(_token.text.trim()),
            ),
          ] else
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
    final owners = _ownersOf(resources);
    final broadPrefix = _tokenHelp[provider]?.broadPrefix;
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
                value: '${_inScope(resources, _owner).length}',
              ),
            ],
          ),
        ),
        if (broadPrefix != null && _secret.startsWith(broadPrefix)) ...[
          const SizedBox(height: AppSpacing.lg),
          const InlineNotice(
            icon: LucideIcons.triangleAlert,
            text:
                'This is a classic token. It can do more than DevDock needs. '
                'A fine-grained token is safer.',
          ),
        ],
        if (widget.reconnect == null && owners.length > 1) ...[
          const SizedBox(height: AppSpacing.lg),
          Text('Owner', style: context.text.labelLarge),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              for (final MapEntry(key: id, value: name) in {
                '': 'All',
                ...owners,
              }.entries)
                FilterPill(
                  label: name,
                  selected: id == _owner,
                  onTap: () => setState(() {
                    final suggested = owners[_owner] ?? info.name;
                    // Keeps a label that was typed by hand.
                    if (_label.text == suggested) {
                      _label.text = owners[id] ?? info.name;
                    }
                    _owner = id;
                  }),
                ),
            ],
          ),
        ],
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
