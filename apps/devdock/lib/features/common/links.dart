import 'package:devdock/app/providers.dart';
import 'package:devdock/ui/theme/tokens.dart';
import 'package:devdock/ui/widgets/overlays.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

Future<void> showSite(BuildContext context, WidgetRef ref, String host) =>
    openLink(context, ref, Uri.parse('https://$host'), title: 'Visit site');

/// Opens [link] in the browser. Shows the address when that is not possible,
/// and always in the demo, because its sites do not exist.
Future<void> openLink(
  BuildContext context,
  WidgetRef ref,
  Uri link, {
  String title = 'Open link',
}) async {
  final environment = ref.read(appEnvironmentProvider);
  if (await environment.openLink?.call(link) ?? false) return;
  if (!context.mounted) return;
  final url = '$link';
  final isDemo = environment.isDemo;
  await showAppOverlay<void>(
    context,
    title: title,
    builder: (context) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SelectableText(
          url,
          style: context.text.bodyLarge?.copyWith(fontFamily: AppFonts.mono),
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          isDemo
              ? 'The demo has no real sites, so nothing is opened.'
              : 'Copy the address and open it in your browser.',
          style: context.text.bodyMedium?.copyWith(
            color: context.colors.secondary,
          ),
        ),
        const SizedBox(height: AppSpacing.xxl),
        FilledButton.icon(
          onPressed: () async {
            await Clipboard.setData(ClipboardData(text: url));
            if (context.mounted) Navigator.pop(context);
          },
          icon: const Icon(LucideIcons.copy),
          label: const Text('Copy link'),
        ),
      ],
    ),
  );
}
