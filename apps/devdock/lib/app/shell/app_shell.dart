import 'package:devdock/app/providers.dart';
import 'package:devdock/app/router.dart';
import 'package:devdock/app/shell/app_section.dart';
import 'package:devdock/app/shell/bottom_navigation.dart';
import 'package:devdock/app/shell/brand_mark.dart';
import 'package:devdock/app/shell/side_navigation.dart';
import 'package:devdock/app/shell/window_class.dart';
import 'package:devdock/app/theme.dart';
import 'package:devdock/features/workspaces/domain/workspace.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Responsive frame around every workspace screen.
class AppShell extends StatelessWidget {
  const AppShell({
    required this.workspace,
    required this.current,
    required this.child,
    super.key,
  });

  final Workspace workspace;
  final AppSection current;

  /// The router's nested navigator. It has a global key, so its state survives
  /// moving between layouts on resize.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    void select(AppSection section) =>
        context.go(sectionLocation(workspace.id, section));

    return PopScope(
      // System back returns to Home first, then leaves the app.
      canPop: current == AppSection.home,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) select(AppSection.home);
      },
      child: LayoutBuilder(
        builder: (context, constraints) {
          final window = WindowClass.of(constraints.maxWidth);
          if (window == WindowClass.compact) {
            return Scaffold(
              body: SafeArea(
                bottom: false,
                child: Column(
                  children: [
                    const _CompactHeader(),
                    Expanded(child: child),
                  ],
                ),
              ),
              bottomNavigationBar: BottomNavigation(
                current: current,
                onSelect: select,
              ),
            );
          }
          return Scaffold(
            body: Row(
              children: [
                SideNavigation(
                  compact: window == WindowClass.medium,
                  workspaceName: workspace.name,
                  current: current,
                  onSelect: select,
                ),
                Expanded(
                  child: SafeArea(
                    left: false,
                    child: Column(
                      children: [
                        _WideHeader(
                          workspaceName: workspace.name,
                          section: current,
                        ),
                        Expanded(child: child),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _CompactHeader extends StatelessWidget {
  const _CompactHeader();

  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.fromLTRB(16, 12, 16, 12),
    child: Row(
      children: [
        Expanded(
          child: Align(alignment: Alignment.centerLeft, child: BrandMark()),
        ),
        DemoIndicator(),
      ],
    ),
  );
}

class _WideHeader extends StatelessWidget {
  const _WideHeader({required this.workspaceName, required this.section});

  final String workspaceName;
  final AppSection section;

  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(minHeight: 60),
    padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 6),
    decoration: const BoxDecoration(
      border: Border(bottom: BorderSide(color: ShellColors.border)),
    ),
    child: Row(
      children: [
        Expanded(
          child: Text.rich(
            TextSpan(
              text: '$workspaceName  /  ',
              style: const TextStyle(color: ShellColors.secondary),
              children: [
                TextSpan(
                  text: section.label,
                  style: const TextStyle(
                    color: ShellColors.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
        const DemoIndicator(),
      ],
    ),
  );
}

/// Always visible in the demo, with a way out when there is a live app.
class DemoIndicator extends ConsumerWidget {
  const DemoIndicator({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(appEnvironmentProvider).isDemo) {
      return const SizedBox.shrink();
    }
    final exit = ref.watch(demoControlsProvider).exit;
    if (exit != null) {
      return OutlinedButton(onPressed: exit, child: const Text('Exit demo'));
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: ShellColors.elevated,
        border: Border.all(color: ShellColors.border),
        borderRadius: BorderRadius.circular(8),
      ),
      child: const Text('Demo', style: TextStyle(fontSize: 12)),
    );
  }
}
