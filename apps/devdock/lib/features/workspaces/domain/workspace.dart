import 'package:devdock_core/devdock_core.dart';

/// A local grouping of projects. Grants no access to any provider.
final class Workspace {
  const Workspace({required this.id, required this.name});

  final WorkspaceId id;
  final String name;
}
