import 'package:devdock/app/routes.dart';
import 'package:devdock/app/shell/app_section.dart';
import 'package:devdock/app/shell/bottom_navigation.dart';
import 'package:devdock/app/shell/quick_search.dart';
import 'package:devdock/app/shell/shell_header.dart';
import 'package:devdock/app/shell/side_navigation.dart';
import 'package:devdock/app/shell/window_class.dart';
import 'package:devdock/app/shell/workspace_picker.dart';
import 'package:devdock/features/actions/application/action_providers.dart';
import 'package:devdock/features/settings/application/settings_controller.dart';
import 'package:devdock/ui/theme/tokens.dart';
import 'package:devdock_core/devdock_core.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Responsive frame around every workspace screen.
class AppShell extends ConsumerWidget {
  const AppShell({
    required this.workspace,
    required this.current,
    required this.child,
    this.parameters = const {},
    super.key,
  });

  final Workspace workspace;
  final AppSection current;

  /// Path parameters of the open page.
  final Map<String, String> parameters;

  /// The router's nested navigator. It has a global key, so its state survives
  /// moving between layouts on resize.
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Keeps the work of this workspace alive until another one is opened.
    ref
      ..watch(requestScopeProvider(workspace.id))
      ..watch(refreshCoordinatorProvider(workspace.id));

    void select(AppSection section) =>
        context.go(sectionLocation(workspace.id, section));

    Future<void> search() async {
      final location = await showQuickSearch(context, workspace.id);
      if (location != null && context.mounted) context.go(location);
    }

    Future<void> switchWorkspace() async {
      final chosen = await showWorkspacePicker(context, current: workspace);
      if (chosen == null || chosen.id == workspace.id || !context.mounted) {
        return;
      }
      context.go(sectionLocation(chosen.id, current));
    }

    // The workspace is always there; anything else is a page below a section.
    final isDetail = parameters.length > 1;

    return PopScope(
      // System back returns to Home first, then leaves the app.
      canPop: current == AppSection.home,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) select(AppSection.home);
      },
      child: CallbackShortcuts(
        bindings: {
          const SingleActivator(LogicalKeyboardKey.keyK, control: true): search,
          const SingleActivator(LogicalKeyboardKey.keyK, meta: true): search,
        },
        child: LayoutBuilder(
          builder: (context, constraints) {
            final window = WindowClass.of(constraints.maxWidth);
            if (window == WindowClass.compact) {
              return Scaffold(
                body: SafeArea(
                  bottom: false,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Pages below a section bring their own bar.
                      if (!isDetail)
                        CompactHeader(
                          workspace: workspace.id,
                          section: current,
                        ),
                      if (current == AppSection.projects && !isDetail)
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.lg,
                          ),
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: WorkspaceButton(
                              name: workspace.name,
                              onTap: switchWorkspace,
                            ),
                          ),
                        ),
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
            final expanded = window == WindowClass.expanded;
            final collapsed = ref.watch(
              settingsProvider.select((s) => s.sidebarCollapsed),
            );
            return Scaffold(
              body: Row(
                children: [
                  SideNavigation(
                    compact: !expanded || collapsed,
                    onToggle: expanded
                        ? () => ref
                              .read(settingsProvider.notifier)
                              .change(
                                (s) => s.copyWith(sidebarCollapsed: !collapsed),
                              )
                        : null,
                    workspaceName: workspace.name,
                    onSwitchWorkspace: switchWorkspace,
                    current: current,
                    onSelect: select,
                  ),
                  Expanded(
                    child: SafeArea(
                      left: false,
                      child: Column(
                        children: [
                          WideHeader(
                            workspace: workspace,
                            section: current,
                            parameters: parameters,
                            onSearch: search,
                            onSettings: () => select(AppSection.settings),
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
      ),
    );
  }
}
