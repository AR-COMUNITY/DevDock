import 'package:devdock/ui/theme/tokens.dart';
import 'package:devdock/features/errors/presentation/message_screen.dart';
import 'package:material_ui/material_ui.dart';

class BootstrapErrorScreen extends StatelessWidget {
  const BootstrapErrorScreen({required this.onRetry, super.key});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => MessageScreen(
    title: 'DevDock could not start',
    message: 'Your data was not changed. Try again.',
    actions: [FilledButton(onPressed: onRetry, child: const Text('Retry'))],
  );
}

/// Replaces a widget that failed to build. Has no ancestors to rely on, and
/// shows no error details because they may contain remote data.
class PanelError extends StatelessWidget {
  const PanelError({super.key});

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: TextDirection.ltr,
    child: ColoredBox(
      color: AppColors.dark.surface,
      child: Center(
        child: Text(
          'Something went wrong here.',
          style: TextStyle(color: AppColors.dark.secondary, fontSize: 14),
        ),
      ),
    ),
  );
}
