import 'package:devdock/features/dns/domain/record_draft.dart';
import 'package:devdock/ui/theme/tokens.dart';
import 'package:devdock/ui/widgets/controls.dart';
import 'package:devdock/ui/widgets/tap_surface.dart';
import 'package:devdock_provider_sdk/devdock_provider_sdk.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Fields of one DNS record. Nothing is sent from here: [onReview] gets the
/// new values and shows them first.
class RecordForm extends StatefulWidget {
  const RecordForm({
    required this.record,
    required this.canSave,
    required this.onReview,
    required this.onCancel,
    super.key,
  });

  /// Null for a new record.
  final DnsRecord? record;

  /// False without a connection.
  final bool canSave;
  final ValueChanged<Map<String, String>> onReview;
  final VoidCallback onCancel;

  @override
  State<RecordForm> createState() => _RecordFormState();
}

class _RecordFormState extends State<RecordForm> {
  late final RecordDraft _initial = widget.record == null
      ? RecordDraft.empty
      : RecordDraft.of(widget.record!);
  late final _name = TextEditingController(text: _initial.name);
  late final _content = TextEditingController(text: _initial.content);
  late String _type = _initial.type;
  late bool _isProxied = _initial.isProxied;
  late int _ttl = _initial.ttl;
  String? _nameError;
  String? _contentError;
  String? _notice;

  @override
  void dispose() {
    _name.dispose();
    _content.dispose();
    super.dispose();
  }

  void _review() {
    final draft = RecordDraft(
      type: _type,
      name: _name.text,
      content: _content.text,
      isProxied: _isProxied,
      ttl: _ttl,
    );
    final record = widget.record;
    final values = record == null ? draft.fields : draft.changesTo(record);
    setState(() {
      _nameError = draft.nameError;
      _contentError = draft.contentError;
      _notice = values.isEmpty ? 'Nothing was changed yet.' : null;
    });
    if (_nameError == null && _contentError == null && values.isNotEmpty) {
      widget.onReview(values);
    }
  }

  @override
  Widget build(BuildContext context) {
    final canProxy = RecordDraft.canProxy(_type);
    final isProxied = canProxy && _isProxied;
    const gap = SizedBox(height: AppSpacing.xl);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Dropdown(
          label: 'Type',
          value: _type,
          options: {
            for (final type in {...RecordDraft.types, _type}) type: type,
          },
          onChanged: (type) => setState(() => _type = type),
        ),
        gap,
        AppTextField(
          label: 'Name',
          controller: _name,
          hint: '@ or www',
          error: _nameError,
        ),
        gap,
        AppTextField(
          label: RecordDraft.contentLabel(_type),
          controller: _content,
          error: _contentError,
          onSubmitted: (_) => _review(),
        ),
        gap,
        Text('Proxy status', style: context.text.labelLarge),
        const SizedBox(height: AppSpacing.xs),
        MergeSemantics(
          child: Semantics(
            toggled: isProxied,
            enabled: canProxy,
            child: TapSurface(
              onTap: canProxy
                  ? () => setState(() => _isProxied = !_isProxied)
                  : null,
              child: Opacity(
                opacity: canProxy ? 1 : .5,
                child: Row(
                  children: [
                    SwitchMark(on: isProxied),
                    const SizedBox(width: AppSpacing.lg),
                    Expanded(
                      child: Text(
                        isProxied ? 'Proxied' : 'DNS only',
                        style: context.text.bodyMedium,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        gap,
        _Dropdown<int>(
          label: 'TTL',
          value: isProxied ? DnsRecord.automaticTtl : _ttl,
          options: {
            ...RecordDraft.ttls,
            if (!RecordDraft.ttls.containsKey(_ttl)) _ttl: '$_ttl s',
          },
          onChanged: isProxied ? null : (ttl) => setState(() => _ttl = ttl),
        ),
        const SizedBox(height: AppSpacing.xxxl),
        if (_notice case final notice?) ...[
          Semantics(
            liveRegion: true,
            child: Text(
              notice,
              style: context.text.bodyMedium?.copyWith(
                color: context.colors.secondary,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        FilledButton(
          onPressed: widget.canSave ? _review : null,
          child: const Text('Review changes'),
        ),
        const SizedBox(height: AppSpacing.md),
        OutlinedButton(onPressed: widget.onCancel, child: const Text('Cancel')),
      ],
    );
  }
}

/// A choice that looks like the text fields around it.
class _Dropdown<T> extends StatelessWidget {
  const _Dropdown({
    required this.label,
    required this.value,
    required this.options,
    required this.onChanged,
  });

  final String label;
  final T value;
  final Map<T, String> options;
  final ValueChanged<T>? onChanged;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      ExcludeSemantics(child: Text(label, style: context.text.labelLarge)),
      const SizedBox(height: AppSpacing.sm),
      LayoutBuilder(
        builder: (context, constraints) => MenuAnchor(
          consumeOutsideTap: true,
          menuChildren: [
            for (final MapEntry(:key, value: text) in options.entries)
              Semantics(
                selected: key == value,
                child: MenuItemButton(
                  style: MenuItemButton.styleFrom(
                    minimumSize: Size(constraints.maxWidth, 48),
                  ),
                  onPressed: () => onChanged?.call(key),
                  trailingIcon: key == value
                      ? const Icon(LucideIcons.check)
                      : null,
                  child: Text(text),
                ),
              ),
          ],
          builder: (context, menu, _) => OutlinedButton(
            onPressed: onChanged == null
                ? null
                : () => menu.isOpen ? menu.close() : menu.open(),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    options[value] ?? '',
                    semanticsLabel: '$label: ${options[value]}',
                  ),
                ),
                const Icon(LucideIcons.chevronDown, size: 18),
              ],
            ),
          ),
        ),
      ),
    ],
  );
}
