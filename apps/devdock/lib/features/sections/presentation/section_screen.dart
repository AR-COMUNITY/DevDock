import 'package:devdock/app/shell/app_section.dart';
import 'package:devdock/app/theme.dart';
import 'package:material_ui/material_ui.dart';

/// Empty placeholder until each section gets its own feature.
class SectionScreen extends StatelessWidget {
  const SectionScreen({required this.section, super.key});

  final AppSection section;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => ListView(
      padding: EdgeInsets.all(constraints.maxWidth < 600 ? 16 : 32),
      children: [
        Semantics(
          header: true,
          child: Text(
            section.title,
            style: TextStyle(
              fontSize: constraints.maxWidth < 600 ? 24 : 28,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        // Only the mobile references show a subtitle.
        if (section.subtitle case final subtitle?
            when constraints.maxWidth < 600)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              subtitle,
              style: const TextStyle(
                fontSize: 14,
                color: ShellColors.secondary,
              ),
            ),
          ),
        const SizedBox(height: 24),
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: ShellColors.surface,
            border: Border.all(color: ShellColors.border),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            'This section is not available yet.',
            style: TextStyle(color: ShellColors.secondary),
          ),
        ),
      ],
    ),
  );
}
