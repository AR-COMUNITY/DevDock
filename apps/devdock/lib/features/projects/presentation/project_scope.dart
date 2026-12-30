import 'package:devdock_core/devdock_core.dart';
import 'package:devdock_storage/devdock_storage.dart';

/// The project and environment a page is about.
final class ProjectScope {
  const ProjectScope(this.workspace, this.data, this.current);

  final WorkspaceId workspace;
  final ProjectData data;
  final EnvironmentData current;

  Project get project => data.project;
  Environment get environment => current.environment;

  /// The list shows checks of the code instead of deployments, because only a
  /// repository is linked.
  bool get showsRuns => switch (current.latest) {
    final latest? => latest.name != null,
    null => current.buildLink?.role == 'source',
  };

  /// Address of the running site, without a scheme.
  String? get host => environment.kind == EnvironmentKind.production
      ? project.domain
      : environment.remoteRef;
}
