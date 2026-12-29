import 'package:devdock/ui/theme/tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Bottom sheet on compact windows, centered dialog on wider ones.
///
/// Both close with system Back or Escape, scroll when tall, stay above the
/// keyboard and return focus to the control that opened them.
Future<T?> showAppOverlay<T>(
  BuildContext context, {
  required String title,
  required WidgetBuilder builder,
}) {
  if (MediaQuery.sizeOf(context).width < 600) {
    return showModalBottomSheet<T>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) => _OverlayBody(
        title: title,
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          0,
          AppSpacing.lg,
          AppSpacing.lg,
        ),
        keyboardInset: true,
        child: builder(context),
      ),
    );
  }
  return showDialog<T>(
    context: context,
    builder: (context) => Dialog(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: _OverlayBody(
          title: title,
          padding: const EdgeInsets.all(AppSpacing.xxl),
          child: builder(context),
        ),
      ),
    ),
  );
}

class _OverlayBody extends StatelessWidget {
  const _OverlayBody({
    required this.title,
    required this.padding,
    required this.child,
    this.keyboardInset = false,
  });

  final String title;
  final EdgeInsets padding;
  final bool keyboardInset;
  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(
      bottom: keyboardInset ? MediaQuery.viewInsetsOf(context).bottom : 0,
    ),
    child: SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: padding,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              header: true,
              child: Text(title, style: context.text.titleLarge),
            ),
            const SizedBox(height: AppSpacing.lg),
            child,
          ],
        ),
      ),
    ),
  );
}

/// Asks before an action. Resolves to true only for the confirm button.
Future<bool> showConfirm(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  bool destructive = false,
}) async {
  final confirmed = await showAppOverlay<bool>(
    context,
    title: title,
    builder: (context) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          message,
          style: context.text.bodyMedium?.copyWith(
            color: context.colors.secondary,
          ),
        ),
        const SizedBox(height: AppSpacing.xxl),
        OverflowBar(
          alignment: MainAxisAlignment.end,
          overflowAlignment: OverflowBarAlignment.end,
          spacing: AppSpacing.md,
          overflowSpacing: AppSpacing.sm,
          children: [
            // Cancel gets the first focus, so Enter is never destructive.
            OutlinedButton(
              autofocus: true,
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              style: destructive
                  ? FilledButton.styleFrom(
                      backgroundColor: const Color(0xFFDC2626),
                      foregroundColor: Colors.white,
                    )
                  : null,
              onPressed: () => Navigator.pop(context, true),
              child: Text(confirmLabel),
            ),
          ],
        ),
      ],
    ),
  );
  return confirmed ?? false;
}
