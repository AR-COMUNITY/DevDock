import 'package:devdock/app/providers.dart';
import 'package:devdock/ui/theme/tokens.dart';
import 'package:devdock/ui/widgets/overlays.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Shows the address of a site. The app does not open a browser yet, and the
/// demo never will, because its sites do not exist.
Future<void> showSite(BuildContext context, WidgetRef ref, String host) {
  final url = 'https://$host';
  final isDemo = ref.read(appEnvironmentProvider).isDemo;
  return showAppOverlay<void>(
    context,
    title: 'Visit site',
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
