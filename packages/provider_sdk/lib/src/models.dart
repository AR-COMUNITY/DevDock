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
  const ResourceRef({
    required this.kind,
    required this.remoteId,
    this.parentId,
    this.name,
  });

  final String kind;
  final String remoteId;

  /// Remote ID of the resource that holds this one, if any.
  final String? parentId;

  /// Last known name, for providers that cannot look up an ID. Only a hint:
  /// the adapter must check that the answer has [remoteId].
  final String? name;
}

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
    this.name,
    this.isLive,
    this.ref,
    this.sha,
    this.startedAt,
    this.duration,
    this.message,
    this.environment,
  });

  final String remoteId;
  final RemoteStatus status;

  /// What ran, when one commit starts several, such as a workflow.
  final String? name;

  /// Null when the provider does not tell which build is live.
  final bool? isLive;
  final String? ref;
  final String? sha;
  final DateTime? startedAt;
  final Duration? duration;

  /// Commit message. Untrusted text.
  final String? message;

  /// Null when the provider does not tell.
  final EnvironmentKind? environment;
}

final class Commit {
  const Commit({required this.sha, this.message, this.time});

  final String sha;

  /// First line. Untrusted text.
  final String? message;
  final DateTime? time;
}

final class PullRequest {
  const PullRequest({required this.number, required this.title, this.mergedAt});

  final int number;

  /// Untrusted text.
  final String title;
  final DateTime? mergedAt;
}

/// Something that happened in a repository.
sealed class RepositoryEvent {
  const RepositoryEvent(this.id, this.time);

  /// Unique within the repository, so an event is recorded once.
  final String id;
  final DateTime time;
}

final class PushEvent extends RepositoryEvent {
  const PushEvent(
    super.id,
    super.time, {
    required this.branch,
    required this.sha,
  });

  final String branch;
  final String sha;
}

final class MergeEvent extends RepositoryEvent {
  const MergeEvent(super.id, super.time, {required this.pullRequest});

  final PullRequest pullRequest;
}

/// Parts that a token may not be allowed to read.
enum RepositoryPart { commits, pullRequests }

final class RepositoryOverview {
  const RepositoryOverview({
    required this.resource,
    required this.defaultBranch,
    required this.isPrivate,
    required this.fetchedAt,
    this.isArchived = false,
    this.isEmpty = false,
    this.head,
    this.openPullRequests = const [],
    this.events = const [],
    this.denied = const {},
  });

  /// With the current name.
  final RemoteResource resource;
  final String defaultBranch;
  final bool isPrivate;
  final bool isArchived;

  /// Has no commit yet.
  final bool isEmpty;

  /// Newest commit on [defaultBranch].
  final Commit? head;

  /// Newest first, one page.
  final List<PullRequest> openPullRequests;
  final List<RepositoryEvent> events;
  final Set<RepositoryPart> denied;
  final DateTime fetchedAt;
}

final class DnsRecord {
  const DnsRecord({
    required this.id,
    required this.type,
    required this.name,
    required this.content,
    required this.ttl,
    this.isProxied = false,
  });

  /// Kind of a record as the target of an action.
  static const kind = 'dns_record';
  static const automaticTtl = 1;

  final String id;
  final String type;

  /// Relative to the zone; `@` is the zone itself.
  final String name;
  final String content;

  /// Seconds, or [automaticTtl].
  final int ttl;
  final bool isProxied;

  /// As compared and reviewed by an action.
  Map<String, String> get fields => {
    'type': type,
    'name': name,
    'content': content,
    'proxied': '$isProxied',
    'ttl': '$ttl',
  };
}

final class MetricPoint {
  const MetricPoint(this.time, this.value);

  final DateTime time;
  final double value;
}

/// Untrusted text. Show it as plain text only.
final class LogChunk {
  const LogChunk(this.text, {this.time});

  final String text;
  final DateTime? time;
}
