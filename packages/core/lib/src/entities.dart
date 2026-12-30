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

  /// Address or name of this environment at the provider.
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

  /// By value, so that reading the same row again does not count as a change
  /// and start new requests.
  @override
  bool operator ==(Object other) =>
      other is Connection &&
      other.id == id &&
      other.provider == provider &&
      other.externalAccountId == externalAccountId &&
      other.scopeId == scopeId &&
      other.label == label &&
      other.state == state;

  @override
  int get hashCode =>
      Object.hash(id, provider, externalAccountId, scopeId, label, state);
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
    this.ownerId,
    this.ownerName,
  });

  final String kind;
  final String remoteId;
  final String safeName;

  /// Person or organization it belongs to, when one account can see several.
  final String? ownerId;
  final String? ownerName;
}

enum RemoteStatus {
  ready,

  /// All checks succeeded. Says nothing about what visitors see.
  passed,
  building,
  failed,
  canceled,
  unknown,
}

/// One build of a resource, as last seen.
final class Deployment {
  const Deployment({
    required this.resourceId,
    required this.remoteId,
    required this.status,
    required this.isLive,
    required this.startedAt,
    this.name,
    this.ref,
    this.sha,
    this.message,
    this.duration,
  });

  final ResourceId resourceId;
  final String remoteId;
  final RemoteStatus status;

  /// Serves visitors now. The latest build can be another one.
  final bool isLive;
  final DateTime startedAt;

  /// What ran, when one commit starts several, such as a workflow.
  final String? name;
  final String? ref;
  final String? sha;
  final String? message;
  final Duration? duration;
}
