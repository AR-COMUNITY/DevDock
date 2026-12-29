import 'package:devdock/app/shell/app_section.dart';
import 'package:devdock/ui/theme/tokens.dart';
import 'package:devdock/ui/widgets/messages.dart';
import 'package:devdock/ui/widgets/page_header.dart';
import 'package:material_ui/material_ui.dart';

/// Empty placeholder until each section gets its own feature.
class SectionScreen extends StatelessWidget {
  const SectionScreen({required this.section, super.key});

  final AppSection section;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => ListView(
      padding: EdgeInsets.all(
        constraints.maxWidth < 600 ? AppSpacing.lg : AppSpacing.xxxl,
      ),
      children: [
        PageHeader(title: section.title, subtitle: section.subtitle),
        const SizedBox(height: AppSpacing.xxl),
        StateMessage(
          icon: section.icon,
          title: 'This section is not available yet.',
        ),
      ],
    ),
  );
}
