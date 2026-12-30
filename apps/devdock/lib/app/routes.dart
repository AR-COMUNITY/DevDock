import 'package:devdock/app/shell/app_section.dart';
import 'package:devdock_core/devdock_core.dart';
import 'package:devdock_storage/devdock_storage.dart';

/// Pages of one project. The order is the order of the tabs.
enum ProjectTab {
  overview('Overview'),
  deployments('Deployments'),
  activity('Activity'),
  resources('Resources'),
  logs('Logs'),
  settings('Settings');

  const ProjectTab(this.label);

  final String label;

  /// On wide windows the activity is a panel of the overview.
  static const wide = [overview, deployments, resources, logs, settings];
  static const compact = [overview, deployments, activity];
}

enum ZoneTab { overview, dns }

String _path(List<String> segments) =>
    '/${segments.map(Uri.encodeComponent).join('/')}';

String sectionLocation(WorkspaceId id, AppSection section) =>
    '${_path(['w', id.value])}/${section.path}';

String projectLocation(
  WorkspaceId workspace,
  ProjectId project,
  EnvironmentId environment, [
  ProjectTab tab = ProjectTab.overview,
]) => _path([
  'w',
  workspace.value,
  'projects',
  project.value,
  'e',
  environment.value,
  tab.name,
]);

String deploymentLocation(
  WorkspaceId workspace,
  ProjectId project,
  EnvironmentId environment,
  String deployment,
) =>
    projectLocation(workspace, project, environment, ProjectTab.deployments) +
    _path([deployment]);

String serviceLocation(WorkspaceId workspace, ConnectionId connection) =>
    _path(['w', workspace.value, 'services', connection.value]);

String zoneLocation(
  WorkspaceId workspace,
  ConnectionId connection,
  ResourceId zone, {
  ZoneTab tab = ZoneTab.dns,
}) =>
    '${serviceLocation(workspace, connection)}/dns${_path([zone.value])}'
    '${tab == ZoneTab.dns ? '' : '?tab=${tab.name}'}';

String recordLocation(
  WorkspaceId workspace,
  ConnectionId connection,
  ResourceId zone,
  String record,
) => '${zoneLocation(workspace, connection, zone)}/records${_path([record])}';

/// Where a project opens. Null while it has no environment.
String? defaultProjectLocation(WorkspaceId workspace, ProjectData project) =>
    switch (project.main) {
      final main? => projectLocation(
        workspace,
        project.project.id,
        main.environment.id,
      ),
      null => null,
    };

String? resourceLocation(WorkspaceId workspace, Resource resource) =>
    resource.kind == 'zone'
    ? zoneLocation(workspace, resource.connectionId, resource.id)
    : serviceLocation(workspace, resource.connectionId);

/// The object an activity entry is about. Null when nothing can be opened.
String? activityLocation(WorkspaceId workspace, ActivityEvent event) {
  if ((event.projectId, event.environmentId, event.deploymentId) case (
    final project?,
    final environment?,
    final deployment?,
  )) {
    return deploymentLocation(workspace, project, environment, deployment);
  }
  if ((event.projectId, event.environmentId) case (
    final project?,
    final environment?,
  )) {
    return projectLocation(workspace, project, environment);
  }
  final connection = event.connectionId;
  if (connection == null) return null;
  final resource = event.resourceId;
  return event.provider == 'cloudflare' && resource != null
      ? zoneLocation(workspace, connection, resource)
      : serviceLocation(workspace, connection);
}
