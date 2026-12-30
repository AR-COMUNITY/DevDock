import 'package:devdock_core/src/ids.dart';

/// A local grouping of projects. Grants no access to any provider.
final class Workspace {
  const Workspace({required this.id, required this.name});

  final WorkspaceId id;
  final String name;
}

final class Project {
  const Project({
    required this.id,
    required this.workspaceId,
    required this.slug,
    required this.name,
    required this.iconKey,
    required this.color,
    required this.pinned,
    this.domain,
    this.archivedAt,
    this.defaultEnvironmentId,
  });

  final ProjectId id;
  final WorkspaceId workspaceId;
  final String slug;
  final String name;

  /// Icon name, or one or two letters.
  final String iconKey;

  /// ARGB.
  final int color;
  final bool pinned;
  final String? domain;
  final DateTime? archivedAt;
  final EnvironmentId? defaultEnvironmentId;
}

enum EnvironmentKind { production, preview, staging, development, custom }

final class Environment {
  const Environment({
    required this.id,
    required this.projectId,
    required this.name,
    required this.kind,
    this.remoteRef,
  });

  final EnvironmentId id;
  final ProjectId projectId;
  final String name;
  final EnvironmentKind kind;
  final String? remoteRef;
}

enum LinkState {
  connected,

  /// The secret is gone or was never restored; metadata is still usable.
  needsRelink,

  /// Disconnected on purpose.
  disconnected,
}

final class Connection {
  const Connection({
    required this.id,
    required this.provider,
    required this.externalAccountId,
    required this.scopeId,
    required this.label,
    required this.state,
  });

  final ConnectionId id;
  final String provider;
  final String externalAccountId;

  /// Team or organization within the account, or empty.
  final String scopeId;
  final String label;
  final LinkState state;
}

final class Resource {
  const Resource({
    required this.id,
    required this.connectionId,
    required this.kind,
    required this.remoteId,
    required this.safeName,
    required this.fetchedAt,
  });

  final ResourceId id;
  final ConnectionId connectionId;
  final String kind;
  final String remoteId;
  final String safeName;
  final DateTime fetchedAt;
}

final class Binding {
  const Binding({
    required this.environmentId,
    required this.resourceId,
    required this.role,
  });

  final EnvironmentId environmentId;
  final ResourceId resourceId;
  final String role;
}

/// A resource as reported by a provider.
final class RemoteResource {
  const RemoteResource({
    required this.kind,
    required this.remoteId,
    required this.safeName,
  });

  final String kind;
  final String remoteId;
  final String safeName;
}
