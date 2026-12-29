import 'dart:ui' as ui;

import 'package:devdock/ui/theme/tokens.dart';
import 'package:devdock/ui/widgets/provider_logos.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

enum ProviderKind {
  github('GitHub'),
  vercel('Vercel'),
  cloudflare('Cloudflare'),
  supabase('Supabase'),
  server('SSH');

  const ProviderKind(this.label);

  final String label;
}

/// Provider logo. Always decorative: the name is shown or announced nearby.
class ProviderMark extends StatelessWidget {
  const ProviderMark(this.provider, {this.size = 20, super.key});

  final ProviderKind provider;
  final double size;

  @override
  Widget build(BuildContext context) {
    final color = context.colors.primary;
    return ExcludeSemantics(
      child: switch (provider) {
        // Cloudflare requires written permission for its logo.
        ProviderKind.cloudflare => Icon(LucideIcons.cloud, size: size),
        ProviderKind.server => Icon(LucideIcons.squareTerminal, size: size),
        _ => CustomPaint(
          size: Size.square(size),
          painter: _LogoPainter(provider, color),
        ),
      },
    );
  }
}

class _LogoPainter extends CustomPainter {
  const _LogoPainter(this.provider, this.color);

  final ProviderKind provider;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    if (provider == ProviderKind.supabase) {
      canvas
        ..scale(size.height / 113)
        ..translate(2, 0)
        ..drawPath(
          supabaseLower,
          Paint()
            ..shader = ui.Gradient.linear(
              const Offset(53.9738, 54.974),
              const Offset(94.1635, 71.8295),
              const [Color(0xFF249361), Color(0xFF3ECF8E)],
            ),
        )
        ..drawPath(
          supabaseLower,
          Paint()
            ..shader = ui.Gradient.linear(
              const Offset(36.1558, 30.578),
              const Offset(54.4844, 65.0806),
              const [Color(0x33000000), Color(0x00000000)],
            ),
        )
        ..drawPath(supabaseUpper, Paint()..color = const Color(0xFF3ECF8E));
      return;
    }
    canvas
      ..scale(size.width / 24)
      ..drawPath(
        provider == ProviderKind.github ? githubMark : vercelMark,
        paint,
      );
  }

  @override
  bool shouldRepaint(_LogoPainter old) =>
      old.provider != provider || old.color != color;
}
