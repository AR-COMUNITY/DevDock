import 'package:devdock/app/providers.dart';
import 'package:devdock/app/routes.dart';
import 'package:devdock/features/actions/application/action_providers.dart';
import 'package:devdock/features/actions/presentation/review.dart';
import 'package:devdock/features/common/project_look.dart';
import 'package:devdock/features/projects/presentation/project_scope.dart';
import 'package:devdock/features/remote/application/remote.dart';
import 'package:devdock/ui/theme/tokens.dart';
import 'package:devdock/ui/widgets/async_panel.dart';
import 'package:devdock/ui/widgets/controls.dart';
import 'package:devdock/ui/widgets/overlays.dart';
import 'package:devdock/ui/widgets/skeleton.dart';
import 'package:devdock_core/devdock_core.dart';
import 'package:devdock_provider_sdk/devdock_provider_sdk.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Builds [deployment] again, after a review.
Future<void> redeploy(
  BuildContext context,
  WidgetRef ref,
  ProjectScope scope,
  Deployment deployment,
) async {
  final link = scope.current.buildLink!;
  final provider = providerLabel(link.connection.provider);
  final sync = ref.read(syncProvider(scope.workspace).notifier);
  final commit = [?deployment.sha, ?deployment.ref].join(' on ');
  final done = await reviewAction(
    context,
    request: ActionRequest(
      operation: Operations.redeploy,
      target: ActionTarget(
        providerId: link.connection.provider,
        connectionId: link.connection.id,
        scopeId: link.connection.scopeId,
        workspaceId: scope.workspace,
        projectId: scope.project.id,
        environmentId: scope.environment.id,
        environmentKind: scope.environment.kind,
        kind: 'build',
        remoteId: deployment.remoteId,
        parentKind: link.resource.kind,
        parentId: link.resource.remoteId,
        name: scope.project.name,
      ),
      scope: ref.read(requestScopeProvider(scope.workspace)),
    ),
    texts: ReviewTexts(
      title: 'Redeploy ${scope.project.name}',
      context: '$provider • ${scope.environment.name} • $commit',
      confirmLabel: 'Redeploy',
      done: 'Redeploy started',
      activity: '${scope.project.name} redeploy requested',
    ),
  );
  if (!done) return;
  sync.follow(link.resource.id).ignore();
  if (context.mounted) {
    context.go(
      projectLocation(
        scope.workspace,
        scope.project.id,
        scope.environment.id,
        ProjectTab.deployments,
      ),
    );
  }
}

/// Sets one variable at the provider. [name] fills in a missing one.
Future<void> editVariables(
  BuildContext context,
  WidgetRef ref,
  ProjectScope scope, {
  String? name,
}) async {
  final link = scope.current.buildLink!;
  final key = remoteKey(scope.workspace, link.resource);
  final change = await showAppOverlay<(String, String)>(
    context,
    title: 'Edit variables',
    builder: (_) => _VariableForm(key, scope, name),
  );
  if (change == null || !context.mounted) return;
  final (variable, value) = change;
  final done = await reviewAction(
    context,
    request: ActionRequest(
      operation: Operations.setVariable,
      target: ActionTarget(
        providerId: link.connection.provider,
        connectionId: link.connection.id,
        scopeId: link.connection.scopeId,
        workspaceId: scope.workspace,
        projectId: scope.project.id,
        environmentId: scope.environment.id,
        environmentKind: scope.environment.kind,
        kind: link.resource.kind,
        remoteId: link.resource.remoteId,
        name: link.resource.safeName,
      ),
      scope: ref.read(requestScopeProvider(scope.workspace)),
      secretValues: {variable: value},
    ),
    texts: ReviewTexts(
      title: 'Review variable',
      context:
          '${providerLabel(link.connection.provider)} • '
          '${link.resource.safeName} • ${scope.environment.name}',
      confirmLabel: 'Save variable',
      done: '$variable saved. Redeploy to use it.',
      activity: 'Variable $variable changed',
    ),
  );
  if (done) ref.invalidate(variableNamesProvider(key));
}

class _VariableForm extends ConsumerStatefulWidget {
  const _VariableForm(this.resource, this.scope, this.name);

  final RemoteKey resource;
  final ProjectScope scope;
  final String? name;

  @override
  ConsumerState<_VariableForm> createState() => _VariableFormState();
}

class _VariableFormState extends ConsumerState<_VariableForm> {
  static final _validName = RegExp(r'^[A-Za-z_][A-Za-z0-9_]*$');

  late final _name = TextEditingController(text: widget.name);
  final _value = TextEditingController();
  String? _nameError;
  String? _valueError;

  @override
  void dispose() {
    _name.dispose();
    _value.dispose();
    super.dispose();
  }

  void _review() {
    final name = _name.text.trim();
    setState(() {
      _nameError = _validName.hasMatch(name)
          ? null
          : 'Use letters, digits and underscores.';
      _valueError = _value.text.isEmpty ? 'Enter a value.' : null;
    });
    if (_nameError == null && _valueError == null) {
      Navigator.pop(context, (name, _value.text));
    }
  }

  @override
  Widget build(BuildContext context) {
    final names = ref.watch(variableNamesProvider(widget.resource));
    final isDemo = ref.watch(appEnvironmentProvider).isDemo;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Saved in ${widget.scope.environment.name}. Saved values are never '
          'shown.',
          style: context.text.bodyMedium?.copyWith(
            color: context.colors.secondary,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        AsyncPanel(
          value: names,
          name: 'variables',
          skeleton: const SkeletonBox(width: 200),
          onRetry: () => ref.invalidate(variableNamesProvider(widget.resource)),
          builder: (names) => Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              for (final name in names)
                FilterPill(
                  label: name,
                  selected: false,
                  onTap: () => _name.text = name,
                ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        AppTextField(
          label: 'Name',
          controller: _name,
          hint: 'API_URL',
          error: _nameError,
          mono: true,
        ),
        const SizedBox(height: AppSpacing.lg),
        AppTextField(
          label: 'Value',
          controller: _value,
          obscure: true,
          error: _valueError,
          helper: isDemo ? 'Demo only. Do not enter a real secret.' : null,
          onSubmitted: (_) => _review(),
        ),
        const SizedBox(height: AppSpacing.xxl),
        FormButtons(label: 'Review changes', onSubmit: _review),
      ],
    );
  }
}
