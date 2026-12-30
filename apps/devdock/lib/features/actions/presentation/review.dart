import 'package:devdock/app/providers.dart';
import 'package:devdock/features/actions/application/action_providers.dart';
import 'package:devdock/features/projects/application/workspace_providers.dart';
import 'package:devdock/ui/theme/tokens.dart';
import 'package:devdock/ui/widgets/app_card.dart';
import 'package:devdock/ui/widgets/controls.dart';
import 'package:devdock/ui/widgets/messages.dart';
import 'package:devdock/ui/widgets/overlays.dart';
import 'package:devdock/ui/widgets/skeleton.dart';
import 'package:devdock_core/devdock_core.dart';
import 'package:devdock_storage/devdock_storage.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Texts of one kind of change.
final class ReviewTexts {
  const ReviewTexts({
    required this.title,
    required this.context,
    required this.confirmLabel,
    required this.done,
    required this.activity,
    this.fields = const {},
    this.values = const {},
  });

  final String title;

  /// Where the change happens, such as "Cloudflare • aoyami.dev".
  final String context;
  final String confirmLabel;

  /// Shown once the provider took the change.
  final String done;

  /// Title of the entry in the local timeline.
  final String activity;

  /// Labels of the changed fields and of values that need words.
  final Map<String, String> fields;
  final Map<String, Map<String, String>> values;
}

/// Shows what [request] would change and sends it only after a confirmation.
/// True when the provider took the change.
Future<bool> reviewAction(
  BuildContext context, {
  required ActionRequest request,
  required ReviewTexts texts,
  ResourceId? resourceId,
}) async {
  final done = await showAppOverlay<bool>(
    context,
    title: texts.title,
    builder: (_) => _Review(request, texts, resourceId),
  );
  if ((done ?? false) && context.mounted) showMessage(context, texts.done);
  return done ?? false;
}

/// Tells why nothing was sent.
String refusalMessage(ActionRefusal reason) => switch (reason) {
  ActionRefusal.readOnly =>
    'Read-only mode is on. Turn it off in Settings to make changes.',
  ActionRefusal.locked => 'DevDock is locked.',
  ActionRefusal.notMember =>
    'This account is not connected to this workspace any more.',
  ActionRefusal.notAllowed => 'This account is not allowed to do that.',
  ActionRefusal.contextChanged => 'You left the workspace. Start again.',
  ActionRefusal.expired => 'This review is too old. Review the change again.',
  ActionRefusal.conflict =>
    'It was changed by someone else in the meantime. Review the change again.',
  ActionRefusal.nameMismatch => 'The name does not match.',
  ActionRefusal.busy => 'Another change is still running.',
  ActionRefusal.noChange => 'There is nothing to change.',
  ActionRefusal.notApproved ||
  ActionRefusal.logUnavailable => 'The change could not be started.',
};

String failureMessage(ProviderErrorKind? kind) => switch (kind) {
  ProviderErrorKind.offline => 'You are offline.',
  ProviderErrorKind.unauthorized ||
  ProviderErrorKind.noSecret => 'The account must be connected again.',
  ProviderErrorKind.forbidden => 'The account is not allowed to do that.',
  ProviderErrorKind.notFound => 'It does not exist any more.',
  ProviderErrorKind.rateLimited => 'Too many requests. Try again later.',
  ProviderErrorKind.timeout => 'The provider did not answer in time.',
  _ => 'The provider refused the request.',
};

enum _Step { loading, refused, ready, sending, failed, unknown }

class _Review extends ConsumerStatefulWidget {
  const _Review(this.request, this.texts, this.resourceId);

  final ActionRequest request;
  final ReviewTexts texts;
  final ResourceId? resourceId;

  @override
  ConsumerState<_Review> createState() => _ReviewState();
}

class _ReviewState extends ConsumerState<_Review> {
  final _name = TextEditingController();
  _Step _step = _Step.loading;
  ActionIntent? _intent;
  String _message = '';

  /// Another review can lead to success.
  bool _canReviewAgain = false;

  ActionRunner get _runner => ref.read(actionRunnerProvider);

  @override
  void initState() {
    super.initState();
    _prepare();
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _refuse(Object error) {
    if (!mounted) return;
    setState(() {
      _step = _Step.refused;
      switch (error) {
        case ActionRefused(:final reason):
          _message = refusalMessage(reason);
          _canReviewAgain =
              reason == ActionRefusal.conflict ||
              reason == ActionRefusal.expired;
        case ProviderFailure(:final kind):
          _message = failureMessage(kind);
          _canReviewAgain = true;
        default:
          _message = failureMessage(null);
          _canReviewAgain = false;
      }
    });
  }

  Future<void> _prepare() async {
    if (_step != _Step.loading) setState(() => _step = _Step.loading);
    try {
      final intent = await _runner.prepare(widget.request);
      if (!mounted) return;
      setState(() {
        _intent = intent;
        _step = _Step.ready;
      });
    } on Exception catch (e) {
      _refuse(e);
    }
  }

  Future<void> _confirm() async {
    if (_step != _Step.ready) return;
    final intent = _intent!;
    final adapter = ref
        .read(appEnvironmentProvider)
        .providers[intent.target.providerId];
    if (adapter is! MutationPort) {
      _refuse(const ActionRefused(ActionRefusal.notAllowed));
      return;
    }
    setState(() => _step = _Step.sending);
    final ActionOutcome outcome;
    try {
      outcome = await _runner.confirm(
        intent,
        adapter as MutationPort,
        typedName: _name.text.trim(),
      );
    } on Exception catch (e) {
      _refuse(e);
      return;
    }
    switch (outcome.result) {
      case ActionResult.confirmed || ActionResult.accepted:
        await _finish(intent);
      case ActionResult.failed:
        if (!mounted) return;
        setState(() {
          _step = _Step.failed;
          _message = failureMessage(outcome.error);
        });
      case ActionResult.unknown || ActionResult.started:
        if (!mounted) return;
        setState(() {
          _step = _Step.unknown;
          _message =
              'The connection broke before the answer arrived. The change may '
              'or may not be active. Check the status before you try again.';
        });
    }
  }

  /// Reads the target once more. Never sends the change again.
  Future<void> _check() async {
    final intent = _intent!;
    setState(() => _step = _Step.sending);
    try {
      final result = await _runner.verify(intent, intent.request.scope);
      if (result == ActionResult.confirmed) return await _finish(intent);
      _message =
          'The change is not visible yet. Check again in a moment, or look at '
          'the current state before you try again.';
    } on ProviderFailure catch (e) {
      _message = failureMessage(e.kind);
    }
    if (mounted) setState(() => _step = _Step.unknown);
  }

  Future<void> _finish(ActionIntent intent) async {
    final target = intent.target;
    await ref
        .read(activityRepositoryProvider)
        .record(
          target.workspaceId,
          ActivityEvent(
            key: 'action/${intent.id}',
            time: ref.read(clockProvider).now(),
            kind: ActivityKind.change,
            title: widget.texts.activity,
            subtitle: widget.texts.context,
            provider: target.providerId,
            projectId: target.projectId,
            environmentId: target.environmentId,
            connectionId: target.connectionId,
            resourceId: widget.resourceId,
          ),
        );
    if (mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final muted = context.text.bodyMedium?.copyWith(
      color: context.colors.secondary,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(widget.texts.context, style: muted),
        const SizedBox(height: AppSpacing.lg),
        switch (_step) {
          _Step.loading => const SkeletonRows(count: 2),
          _Step.refused || _Step.failed => InlineNotice(
            icon: LucideIcons.circleAlert,
            text: _step == _Step.failed
                ? '$_message Nothing was changed.'
                : _message,
          ),
          _Step.unknown => InlineNotice(
            icon: LucideIcons.circleHelp,
            text: 'Unknown. $_message',
          ),
          _Step.ready || _Step.sending => _ConfirmDiff(
            _intent!,
            widget.texts,
            name: _name,
            enabled: _step == _Step.ready,
          ),
        },
        const SizedBox(height: AppSpacing.xxl),
        OverflowBar(
          alignment: MainAxisAlignment.end,
          overflowAlignment: OverflowBarAlignment.end,
          spacing: AppSpacing.md,
          overflowSpacing: AppSpacing.sm,
          children: _buttons(),
        ),
      ],
    );
  }

  List<Widget> _buttons() {
    final isRisky = _intent?.request.operation.risk == ActionRisk.destructive;
    return [
      OutlinedButton(
        autofocus: true,
        onPressed: _step == _Step.sending
            ? null
            : () => Navigator.pop(context, false),
        child: Text(
          _step == _Step.ready || _step == _Step.loading ? 'Cancel' : 'Close',
        ),
      ),
      if (_step == _Step.refused && _canReviewAgain)
        FilledButton(onPressed: _prepare, child: const Text('Review again')),
      if (_step == _Step.unknown)
        FilledButton(onPressed: _check, child: const Text('Check status')),
      if (_step == _Step.ready || _step == _Step.sending)
        ValueListenableBuilder(
          valueListenable: _name,
          builder: (context, name, _) => FilledButton(
            style: isRisky ? destructiveButton : null,
            onPressed:
                _step == _Step.ready &&
                    (!_intent!.needsTypedName ||
                        name.text.trim() == _intent!.target.name)
                ? _confirm
                : null,
            child: Text(widget.texts.confirmLabel),
          ),
        ),
    ];
  }
}

/// The review itself: every field before and after, and who else is affected.
class _ConfirmDiff extends StatelessWidget {
  const _ConfirmDiff(
    this.intent,
    this.texts, {
    required this.name,
    required this.enabled,
  });

  final ActionIntent intent;
  final ReviewTexts texts;
  final TextEditingController name;
  final bool enabled;

  String _value(FieldChange change, String? value) =>
      texts.values[change.field]?[value] ?? value ?? '';

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final mono = context.text.bodyMedium?.copyWith(fontFamily: AppFonts.mono);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (intent.changes.isNotEmpty)
          AppCard.rows(
            children: [
              for (final change in intent.changes)
                MergeSemantics(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          texts.fields[change.field] ?? change.field,
                          style: context.text.labelLarge,
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        if (change.isSecret)
                          Text('New value, hidden', style: mono)
                        else ...[
                          if (change.before != null)
                            Text(
                              '− ${_value(change, change.before)}',
                              semanticsLabel:
                                  'Before: ${_value(change, change.before)}',
                              style: mono?.copyWith(color: colors.error),
                            ),
                          Text(
                            '+ ${_value(change, change.after)}',
                            semanticsLabel:
                                'After: ${_value(change, change.after)}',
                            style: mono?.copyWith(color: colors.success),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
            ],
          ),
        if (intent.affectedProjects.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.lg),
          Text(
            'Affects ${intent.affectedProjects.join(', ')}',
            style: context.text.bodyMedium,
          ),
        ],
        if (intent.needsTypedName) ...[
          const SizedBox(height: AppSpacing.lg),
          AppTextField(
            label: 'Type ${intent.target.name} to confirm',
            controller: name,
            enabled: enabled,
            mono: true,
          ),
        ],
      ],
    );
  }
}
