import 'package:devdock/app/routes.dart';
import 'package:devdock/app/shell/app_section.dart';
import 'package:devdock/app/shell/app_shell.dart';
import 'package:devdock/features/activity/presentation/activity_screen.dart';
import 'package:devdock/features/dns/presentation/zone_screen.dart';
import 'package:devdock/features/errors/presentation/not_found_screen.dart';
import 'package:devdock/features/home/presentation/home_screen.dart';
import 'package:devdock/features/lock/presentation/unlock_screen.dart';
import 'package:devdock/features/projects/presentation/project_screen.dart';
import 'package:devdock/features/projects/presentation/projects_screen.dart';
import 'package:devdock/features/sections/presentation/section_screen.dart';
import 'package:devdock/features/services/presentation/service_screen.dart';
import 'package:devdock/features/services/presentation/services_screen.dart';
import 'package:devdock/features/settings/presentation/settings_screen.dart';
import 'package:devdock/features/setup/presentation/start_screen.dart';
import 'package:devdock_core/devdock_core.dart';
import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

const startLocation = '/start';
const unlockLocation = '/unlock';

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
              final path = state.uri.pathSegments.skip(2).join('/');
              final section = AppSection.fromPath(path);
              if (section == null) return const NotFoundScreen();
              return AppShell(
                workspace: workspace,
                current: section,
                parameters: state.pathParameters,
                child: child,
              );
            },
            routes: [
              for (final section in AppSection.values)
                _page(section.path, (state) {
                  final workspace = _workspace(state);
                  return switch (section) {
                    AppSection.home => HomeScreen(workspace),
                    AppSection.projects => ProjectsScreen(workspace),
                    AppSection.services => ServicesScreen(workspace),
                    AppSection.activity => ActivityScreen(workspace),
                    AppSection.settings => const SettingsScreen(),
                    _ => SectionScreen(section: section),
                  };
                }, routes: _children(section)),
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

WorkspaceId _workspace(GoRouterState state) =>
    WorkspaceId(state.pathParameters['wid']!);

/// Pages below a section. Each is stacked on its parent, so Back goes up.
List<RouteBase> _children(AppSection section) => switch (section) {
  AppSection.projects => [
    _page(
      ':pid/e/:eid/:tab',
      _project,
      redirect: (state) =>
          ProjectTab.values.asNameMap().containsKey(state.pathParameters['tab'])
          ? null
          : state.uri
                .replace(
                  pathSegments: [
                    ...state.uri.pathSegments.take(6),
                    ProjectTab.overview.name,
                  ],
                )
                .toString(),
      routes: [_page(':did', _project)],
    ),
  ],
  AppSection.services => [
    _page(
      ':cid',
      (state) => ServiceScreen(_workspace(state), _connection(state)),
      routes: [
        _page('dns/:zone', _zone, routes: [_page('records/:record', _zone)]),
      ],
    ),
  ],
  _ => const [],
};

ConnectionId _connection(GoRouterState state) =>
    ConnectionId(state.pathParameters['cid']!);

Widget _project(GoRouterState state) => ProjectScreen(
  workspace: _workspace(state),
  project: ProjectId(state.pathParameters['pid']!),
  environment: EnvironmentId(state.pathParameters['eid']!),
  tab:
      ProjectTab.values.asNameMap()[state.pathParameters['tab']] ??
      ProjectTab.overview,
  deployment: state.pathParameters['did'],
);

Widget _zone(GoRouterState state) => ZoneScreen(
  workspace: _workspace(state),
  connection: _connection(state),
  zone: ResourceId(state.pathParameters['zone']!),
  tab:
      ZoneTab.values.asNameMap()[state.uri.queryParameters['tab']] ??
      ZoneTab.dns,
  record: state.pathParameters['record'],
);

GoRoute _page(
  String path,
  Widget Function(GoRouterState state) builder, {
  List<RouteBase> routes = const [],
  String? Function(GoRouterState state)? redirect,
}) => GoRoute(
  path: path,
  routes: routes,
  redirect: redirect == null ? null : (_, state) => redirect(state),
  pageBuilder: (_, state) => NoTransitionPage(
    key: state.pageKey,
    // Without one focusable node, an empty page would trap Tab and make the
    // navigation unreachable from the keyboard.
    child: Focus(debugLabel: 'Page content', child: builder(state)),
  ),
);
