import 'package:devdock_core/devdock_core.dart';

/// Everything a read needs to know about who asks, and how long it may take.
final class RequestContext {
  const RequestContext({
    required this.session,
    required this.workspaceId,
    required this.scope,
    required this.deadline,
    this.scopeId = '',
    this.environmentId,
    this.fresh = false,
  });

  final SessionRef session;
  final WorkspaceId workspaceId;
  final EnvironmentId? environmentId;

  /// Team or organization within the account, or empty.
  final String scopeId;

  /// Cancels the work when the person leaves.
  final RequestScope scope;
  final DateTime deadline;

  /// Never join a read that was started earlier. Needed around writes.
  final bool fresh;
}

final class PageQuery {
  const PageQuery({this.cursor, this.limit = 50});

  /// Taken from [Page.nextCursor]. Only the adapter knows what it means.
  final String? cursor;
  final int limit;
}

final class Page<T> {
  const Page({required this.items, required this.fetchedAt, this.nextCursor});

  final List<T> items;
  final String? nextCursor;
  final DateTime fetchedAt;
}

final class AccountScope {
  const AccountScope({required this.id, required this.name});

  final String id;
  final String name;
}

final class AccountInfo {
  const AccountInfo({
    required this.externalAccountId,
    required this.name,
    this.scopes = const [],
  });

  /// Stable ID at the provider. Never a name, because names can change.
  final String externalAccountId;
  final String name;

  /// Teams or organizations that can be chosen.
  final List<AccountScope> scopes;
}

final class ResourceRef {
  const ResourceRef({required this.kind, required this.remoteId});

  final String kind;
  final String remoteId;
}

enum RemoteStatus { ready, building, failed, canceled, unknown }

final class ResourceSnapshot {
  const ResourceSnapshot({
    required this.resource,
    required this.fetchedAt,
    this.status = RemoteStatus.unknown,
    this.fields = const {},
  });

  final RemoteResource resource;
  final RemoteStatus status;

  /// Fields the app may show, compare and store. Never a secret.
  final Map<String, String> fields;
  final DateTime fetchedAt;

  RemoteState get state =>
      RemoteState(remoteId: resource.remoteId, fields: fields);
}

final class BuildRef {
  const BuildRef({required this.resource, required this.remoteId});

  final ResourceRef resource;
  final String remoteId;
}

final class Build {
  const Build({
    required this.remoteId,
    required this.status,
    this.isLive,
    this.ref,
    this.sha,
    this.startedAt,
    this.duration,
  });

  final String remoteId;
  final RemoteStatus status;

  /// Null when the provider does not tell which build is live.
  final bool? isLive;
  final String? ref;
  final String? sha;
  final DateTime? startedAt;
  final Duration? duration;
}

/// Untrusted text. Show it as plain text only.
final class LogChunk {
  const LogChunk(this.text, {this.time});

  final String text;
  final DateTime? time;
}
