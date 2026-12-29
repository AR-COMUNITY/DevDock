import 'package:devdock_core/devdock_core.dart';
import 'package:devdock_storage/src/database.dart';
import 'package:devdock_storage/src/failures.dart';

/// Trimmed name, or a failure when it is empty or longer than [max].
String validName(String name, {required int max}) {
  final trimmed = name.trim();
  if (trimmed.isEmpty || trimmed.length > max) {
    throw const StorageFailure(StorageError.invalidName);
  }
  return trimmed;
}

/// Unknown names come from newer versions or edited files.
T enumByName<T extends Enum>(List<T> values, String name, T fallback) =>
    values.where((v) => v.name == name).firstOrNull ?? fallback;

extension WorkspaceRowMapping on WorkspaceRow {
  Workspace toEntity() => Workspace(id: WorkspaceId(id), name: name);
}

extension ProjectRowMapping on ProjectRow {
  Project toEntity() => Project(
    id: ProjectId(id),
    workspaceId: WorkspaceId(workspaceId),
    slug: slug,
    name: name,
    iconKey: iconKey,
    color: color,
    pinned: pinned,
    domain: domain,
    archivedAt: archivedAt,
    defaultEnvironmentId: defaultEnvId == null
        ? null
        : EnvironmentId(defaultEnvId!),
  );
}

extension EnvironmentRowMapping on EnvironmentRow {
  Environment toEntity() => Environment(
    id: EnvironmentId(id),
    projectId: ProjectId(projectId),
    name: name,
    kind: enumByName(EnvironmentKind.values, kind, EnvironmentKind.custom),
    remoteRef: remoteRef,
  );
}

extension ConnectionRowMapping on ConnectionRow {
  Connection toEntity() => Connection(
    id: ConnectionId(id),
    provider: provider,
    externalAccountId: externalAccountId,
    scopeId: scopeId,
    label: label,
    state: enumByName(LinkState.values, state, LinkState.needsRelink),
  );
}

extension ResourceRowMapping on ResourceRow {
  Resource toEntity() => Resource(
    id: ResourceId(id),
    connectionId: ConnectionId(connectionId),
    kind: kind,
    remoteId: remoteId,
    safeName: safeName,
    fetchedAt: fetchedAt,
  );
}
