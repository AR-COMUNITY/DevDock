import 'package:devdock/features/errors/presentation/message_screen.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Shown for unknown routes and workspaces. Never echoes the requested link.
class NotFoundScreen extends StatelessWidget {
  const NotFoundScreen({super.key});

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: false,
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop) context.go('/');
    },
    child: MessageScreen(
      title: 'Page not found',
      message: 'This link does not match anything on this device.',
      actions: [
        FilledButton(
          onPressed: () => context.go('/'),
          child: const Text('Go to Home'),
        ),
      ],
    ),
  );
}
