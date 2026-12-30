import 'package:devdock/features/common/project_look.dart';
import 'package:devdock/features/deployments/domain/log_text.dart';
import 'package:devdock/features/remote/application/remote.dart';
import 'package:devdock/ui/theme/tokens.dart';
import 'package:devdock/ui/widgets/app_icon_button.dart';
import 'package:devdock/ui/widgets/async_panel.dart';
import 'package:devdock/ui/widgets/messages.dart';
import 'package:devdock/ui/widgets/overlays.dart';
import 'package:devdock/ui/widgets/section_title.dart';
import 'package:devdock/ui/widgets/skeleton.dart';
import 'package:devdock_core/devdock_core.dart';
import 'package:devdock_provider_sdk/devdock_provider_sdk.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Title, copy and wrap buttons, and the log of one build.
class BuildLogSection extends ConsumerStatefulWidget {
  const BuildLogSection(this.log, {super.key});

  final LogKey log;

  @override
  ConsumerState<BuildLogSection> createState() => _BuildLogSectionState();
}

class _BuildLogSectionState extends ConsumerState<BuildLogSection> {
  bool _wrap = false;

  @override
  Widget build(BuildContext context) {
    final log = ref.watch(buildLogProvider(widget.log));
    final lines = log.value ?? const <LogChunk>[];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionTitle(
          'Build logs',
          action: lines.isEmpty
              ? const SizedBox(height: 48)
              : Row(
                  children: [
                    AppIconButton(
                      icon: LucideIcons.textWrap,
                      label: 'Wrap lines',
                      isToggled: _wrap,
                      color: _wrap ? null : context.colors.secondary,
                      onPressed: () => setState(() => _wrap = !_wrap),
                    ),
                    AppIconButton(
                      icon: LucideIcons.copy,
                      label: 'Copy logs',
                      style: IconButtonStyle.outlined,
                      onPressed: () async {
                        await Clipboard.setData(
                          ClipboardData(
                            text: [
                              for (final line in lines) cleanLogText(line.text),
                            ].join('\n'),
                          ),
                        );
                        if (context.mounted) {
                          showMessage(context, 'Logs copied');
                        }
                      },
                    ),
                  ],
                ),
        ),
        const SizedBox(height: AppSpacing.sm),
        AsyncPanel(
          value: log,
          name: 'logs',
          skeleton: const SkeletonRows(count: 2),
          isOffline: isOfflineError(log.error),
          isEmpty: (lines) => lines.isEmpty,
          empty: const StateMessage(
            icon: LucideIcons.fileText,
            title: 'No logs yet',
          ),
          onRetry: () => ref.invalidate(buildLogProvider(widget.log)),
          builder: (lines) =>
              LogViewer(lines, status: widget.log.status, wrap: _wrap),
        ),
      ],
    );
  }
}

/// Log lines as plain text. Long lines scroll sideways unless [wrap] is on.
class LogViewer extends ConsumerWidget {
  const LogViewer(
    this.lines, {
    required this.status,
    this.wrap = false,
    super.key,
  });

  final List<LogChunk> lines;
  final RemoteStatus status;
  final bool wrap;

  /// More would make the page slow. The end says why a build failed.
  static const maxLines = 400;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hidden = lines.length - maxLines;
    final time = watchTime(ref);
    final colors = context.colors;
    final style = context.text.bodySmall!.copyWith(
      fontFamily: AppFonts.mono,
      fontSize: 13,
      height: 20 / 13,
    );

    Widget line(int index, LogChunk chunk) {
      final text = cleanLogText(chunk.text);
      final isError = isLogError(text);
      final isSuccess =
          status == RemoteStatus.ready || status == RemoteStatus.passed;
      final body = Text(
        text,
        softWrap: wrap,
        style: isError ? style.copyWith(color: colors.error) : style,
      );
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: wrap ? MainAxisSize.max : MainAxisSize.min,
          children: [
            if (chunk.time case final at?) ...[
              Text('[${time.log(at)}]', style: style),
              const SizedBox(width: AppSpacing.md),
            ],
            Padding(
              padding: const EdgeInsets.only(top: 3),
              child: ExcludeSemantics(
                child: Icon(
                  isError
                      ? LucideIcons.x
                      : index == 0 && !isSuccess
                      ? Icons.play_arrow_rounded
                      : LucideIcons.check,
                  size: 14,
                  color: isError
                      ? colors.error
                      : isSuccess
                      ? colors.success
                      : colors.secondary,
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            wrap ? Expanded(child: body) : body,
          ],
        ),
      );
    }

    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (hidden > 0)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: Text(
              'The last $maxLines of ${lines.length} lines. Copy logs has all '
              'of them.',
              style: style.copyWith(color: colors.secondary),
            ),
          ),
        for (final (index, chunk)
            in lines.skip(hidden > 0 ? hidden : 0).indexed)
          line(index, chunk),
      ],
    );
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: colors.background,
        border: Border.all(color: colors.border),
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
      child: wrap
          ? Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: content,
            )
          : SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.all(AppSpacing.md),
              child: content,
            ),
    );
  }
}
