import 'package:devdock/app/shell/app_section.dart';
import 'package:devdock/app/shell/app_shell.dart';
import 'package:devdock/features/errors/presentation/not_found_screen.dart';
import 'package:devdock/features/lock/presentation/unlock_screen.dart';
import 'package:devdock/features/sections/presentation/section_screen.dart';
import 'package:devdock/features/settings/presentation/settings_screen.dart';
import 'package:devdock/features/setup/presentation/start_screen.dart';
import 'package:devdock_core/devdock_core.dart';
import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

const startLocation = '/start';
const unlockLocation = '/unlock';

String sectionLocation(WorkspaceId id, AppSection section) =>
    '/w/${Uri.encodeComponent(id.value)}/${section.path}';

/// Sends an empty install to setup and an existing one past it.
String? setupRedirect(String path, List<Workspace> workspaces) {
  if (workspaces.isEmpty) return path == startLocation ? null : startLocation;
  if (path == '/' || path == startLocation) {
    return sectionLocation(workspaces.first.id, AppSection.home);
  }
  return null;
}

/// Keeps every page behind the lock, and returns to the page that was open.
String? lockRedirect(Uri uri, {required bool locked}) {
  if (uri.path == unlockLocation) {
    return locked ? null : uri.queryParameters['from'] ?? '/';
  }
  if (!locked) return null;
  return Uri(
    path: unlockLocation,
    queryParameters: {'from': '$uri'},
  ).toString();
}

GoRouter createRouter({
  required List<Workspace> Function() workspaces,
  required bool Function() isLocked,
  required Listenable refresh,
  String? initialLocation,
}) {
  Workspace? find(String? id) =>
      workspaces().where((w) => w.id.value == id).firstOrNull;

  return GoRouter(
    initialLocation: initialLocation ?? '/',
    // A location chosen by the app wins over a stale platform deep link.
    overridePlatformDefaultLocation: initialLocation != null,
    refreshListenable: refresh,
    redirect: (context, state) {
      if (isLocked() || state.uri.path == unlockLocation) {
        return lockRedirect(state.uri, locked: isLocked());
      }
      return setupRedirect(state.uri.path, workspaces());
    },
    errorBuilder: (context, state) => const NotFoundScreen(),
    routes: [
      GoRoute(path: '/', redirect: (_, _) => startLocation),
      GoRoute(path: startLocation, builder: (_, _) => const StartScreen()),
      GoRoute(path: unlockLocation, builder: (_, _) => const UnlockScreen()),
      GoRoute(
        path: '/w/:wid',
        redirect: (context, state) {
          final id = state.pathParameters['wid']!;
          return state.uri.pathSegments.length == 2
              ? sectionLocation(WorkspaceId(id), AppSection.home)
              : null;
        },
        routes: [
          ShellRoute(
            builder: (context, state, child) {
              // Membership is checked on every route, deep links included.
              final workspace = find(state.pathParameters['wid']);
              if (workspace == null) return const NotFoundScreen();
              final section = AppSection.fromPath(
                state.uri.pathSegments.skip(2).join('/'),
              );
              if (section == null) return const NotFoundScreen();
              return AppShell(
                workspace: workspace,
                current: section,
                child: child,
              );
            },
            routes: [
              for (final section in AppSection.values)
                GoRoute(
                  path: section.path,
                  pageBuilder: (_, state) => NoTransitionPage(
                    key: state.pageKey,
                    // Without one focusable node, an empty page would trap Tab
                    // and make the navigation unreachable from the keyboard.
                    child: Focus(
                      debugLabel: 'Page content',
                      child: section == AppSection.settings
                          ? const SettingsScreen()
                          : SectionScreen(section: section),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
      // A real route, not only errorBuilder: go_router cannot handle system
      // back while nothing is matched.
      GoRoute(path: '/:unknown(.*)', builder: (_, _) => const NotFoundScreen()),
    ],
  );
}
