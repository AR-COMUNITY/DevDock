import 'package:devdock/app/shell/brand_mark.dart';
import 'package:devdock/ui/theme/tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Centered, scrollable layout for setup and full-page messages.
class MessageScreen extends StatelessWidget {
  const MessageScreen({
    required this.title,
    required this.message,
    required this.actions,
    super.key,
  });

  final String title;
  final String message;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Align(
                  alignment: Alignment.centerLeft,
                  child: BrandMark(),
                ),
                const SizedBox(height: 32),
                Semantics(
                  header: true,
                  child: Text(title, style: context.text.headlineSmall),
                ),
                const SizedBox(height: 8),
                Text(
                  message,
                  style: TextStyle(color: context.colors.secondary),
                ),
                const SizedBox(height: 24),
                for (final action in actions)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: action,
                  ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
