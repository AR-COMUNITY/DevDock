import 'dart:async';

import 'package:devdock/app/providers.dart';
import 'package:devdock/features/actions/application/action_providers.dart';
import 'package:devdock/features/projects/application/workspace_providers.dart';
import 'package:devdock_core/devdock_core.dart';
import 'package:devdock_provider_sdk/devdock_provider_sdk.dart';
import 'package:devdock_storage/devdock_storage.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// One resource at a provider, as seen from one workspace.
typedef RemoteKey = ({
  WorkspaceId workspace,
  ConnectionId connection,
  String kind,
  String id,
});

RemoteKey remoteKey(WorkspaceId workspace, Resource resource) => (
  workspace: workspace,
  connection: resource.connectionId,
  kind: resource.kind,
  id: resource.remoteId,
);

/// An answer of a provider and its age.
final class Synced<T> {
  const Synced(this.value, this.fetchedAt, {this.isOffline = false});

  final T value;
  final DateTime fetchedAt;

  /// The provider could not be reached, so this is the last known answer.
  final bool isOffline;
}

bool isOfflineError(Object? error) =>
    error is ProviderFailure && error.kind == ProviderErrorKind.offline;

/// Everything known about an account on this device, linked or not.
final knownResourcesProvider = FutureProvider.autoDispose
    .family<List<Resource>, ConnectionId>(
      (ref, id) => ref.watch(resourceRepositoryProvider).of(id),
    );

final connectionProvider = Provider.autoDispose
    .family<Connection?, (WorkspaceId, ConnectionId)>((ref, key) {
      final (workspace, id) = key;
      return ref.watch(
        workspaceDataProvider(workspace).select(
          (data) =>
              data.value?.connections.where((c) => c.id == id).firstOrNull,
        ),
      );
    });

/// Reads from providers on behalf of the screens. Writes go through the
/// action runner instead.
final remoteProvider = Provider<Remote>(Remote._);

class Remote {
  Remote._(this._ref);

  static const _timeout = Duration(minutes: 1);

  final Ref _ref;

  ProviderRegistry get _providers =>
      _ref.read(appEnvironmentProvider).providers;

  /// The adapter of [providerId] as [T], for example `DnsReader`. Null when it
  /// cannot do that.
  T? adapter<T>(String providerId) => switch (_providers[providerId]) {
    final T adapter => adapter,
    _ => null,
  };

  T _need<T>(String providerId) =>
      adapter<T>(providerId) ??
      (throw const ProviderFailure(ProviderErrorKind.rejected));

  RequestContext context(
    WorkspaceId workspace,
    ConnectionId connection, {
    String scopeId = '',
    RequestScope? scope,
    bool fresh = false,
  }) => RequestContext(
    session: SessionRef.of(connection),
    workspaceId: workspace,
    scopeId: scopeId,
    scope: scope ?? _ref.read(requestScopeProvider(workspace)),
    deadline: const SystemClock().now().add(_timeout),
    fresh: fresh,
  );

  /// Everything the account offers, page by page.
  Future<List<RemoteResource>> discover(
    WorkspaceId workspace,
    Connection? connection,
  ) => read<ProviderAdapter, List<RemoteResource>>(
    workspace,
    connection,
    (adapter, context) => _allPages(
      (query) => adapter.discover(context, query),
      idOf: (resource) => '${resource.kind}/${resource.remoteId}',
    ),
  );

  /// Throws when the account cannot be used right now.
  Future<T> read<A, T>(
    WorkspaceId workspace,
    Connection? connection,
    Future<T> Function(A adapter, RequestContext context) request, {
    RequestScope? scope,
    bool fresh = false,
  }) {
    if (connection == null || connection.state != LinkState.connected) {
      throw const ProviderFailure(ProviderErrorKind.noSecret);
    }
    return request(
      _need<A>(connection.provider),
      context(
        workspace,
        connection.id,
        scopeId: connection.scopeId,
        scope: scope,
        fresh: fresh,
      ),
    );
  }
}

/// Every page, or a failure: a list with silent gaps would mislead.
Future<List<T>> _allPages<T>(
  Future<Page<T>> Function(PageQuery query) fetch, {
  required Object Function(T item) idOf,
}) async {
  final result = await collectPages(fetch, idOf: idOf, limit: 100);
  if (result.failure case final failure?) throw failure;
  return result.items;
}

/// Reads a resource and keeps the answer for the next time without a
/// connection.
Future<Synced<T>> _cached<A, T>(
  Ref ref,
  RemoteKey key,
  String name, {
  required Future<T> Function(A adapter, RequestContext context) request,
  required Object? Function(T value) encode,
  required T Function(Object? json) decode,
}) async {
  final snapshots = SnapshotRepository(
    ref.watch(databaseProvider),
    ref.watch(clockProvider),
  );
  final connection = ref.watch(
    connectionProvider((key.workspace, key.connection)),
  );
  final slot = SnapshotRepository.key(key.connection, [name, key.kind, key.id]);
  final scope = ref.watch(requestScopeProvider(key.workspace));
  try {
    final value = await ref
        .read(remoteProvider)
        .read<A, T>(key.workspace, connection, request, fresh: true);
    scope.ensureActive();
    return Synced(value, await snapshots.write(slot, encode(value)));
  } on ProviderFailure catch (e) {
    if (e.kind != ProviderErrorKind.offline) rethrow;
    final known = await snapshots.read(slot);
    if (known == null) rethrow;
    return Synced(decode(known.payload), known.fetchedAt, isOffline: true);
  }
}

final resourceStatusProvider = FutureProvider.autoDispose
    .family<Synced<RemoteStatus>, RemoteKey>(
      (ref, key) => _cached<ProviderAdapter, RemoteStatus>(
        ref,
        key,
        'status',
        request: (adapter, context) async => (await adapter.refresh(
          context,
          ResourceRef(kind: key.kind, remoteId: key.id),
        )).status,
        encode: (status) => status.name,
        decode: (json) =>
            RemoteStatus.values.asNameMap()[json] ?? RemoteStatus.unknown,
      ),
    );

final dnsRecordsProvider = FutureProvider.autoDispose
    .family<Synced<List<DnsRecord>>, RemoteKey>(
      (ref, key) => _cached<DnsReader, List<DnsRecord>>(
        ref,
        key,
        'dns',
        request: (adapter, context) => _allPages(
          (query) => adapter.records(
            context,
            ResourceRef(kind: key.kind, remoteId: key.id),
            query,
          ),
          idOf: (record) => record.id,
        ),
        encode: (records) => [
          for (final record in records) {'id': record.id, ...record.fields},
        ],
        decode: (json) => [
          for (final record
              in (json! as List<Object?>).cast<Map<String, Object?>>())
            DnsRecord(
              id: record['id']! as String,
              type: record['type']! as String,
              name: record['name']! as String,
              content: record['content']! as String,
              ttl: int.parse(record['ttl']! as String),
              isProxied: record['proxied'] == 'true',
            ),
        ],
      ),
    );

/// Never stored: a log can hold anything. [status] is part of the key, so a
/// finished build is read again.
typedef LogKey = ({RemoteKey resource, String build, RemoteStatus status});

final buildLogProvider = FutureProvider.autoDispose
    .family<List<LogChunk>, LogKey>((ref, key) {
      final RemoteKey(:workspace, :connection, :kind, :id) = key.resource;
      return ref
          .read(remoteProvider)
          .read<DeploymentReader, List<LogChunk>>(
            workspace,
            ref.watch(connectionProvider((workspace, connection))),
            (adapter, context) => adapter
                .logs(
                  context,
                  BuildRef(
                    resource: ResourceRef(kind: kind, remoteId: id),
                    remoteId: key.build,
                  ),
                )
                .toList(),
          );
    });

final variableNamesProvider = FutureProvider.autoDispose
    .family<List<String>, RemoteKey>(
      (ref, key) => ref
          .read(remoteProvider)
          .read<VariableReader, List<String>>(
            key.workspace,
            ref.watch(connectionProvider((key.workspace, key.connection))),
            (adapter, context) => adapter.variableNames(
              context,
              ResourceRef(kind: key.kind, remoteId: key.id),
            ),
            fresh: true,
          ),
    );

final responseTimesProvider = FutureProvider.autoDispose
    .family<List<MetricPoint>, (RemoteKey, Duration)>((ref, query) {
      final (key, range) = query;
      return ref
          .read(remoteProvider)
          .read<ResponseTimeReader, List<MetricPoint>>(
            key.workspace,
            ref.watch(connectionProvider((key.workspace, key.connection))),
            (adapter, context) => adapter.responseTimes(
              context,
              ResourceRef(kind: key.kind, remoteId: key.id),
              range,
            ),
          );
    });

final class SyncState {
  const SyncState({this.lastSynced, this.failure, this.isRunning = false});

  final DateTime? lastSynced;

  /// Why the last refresh was not complete.
  final ProviderErrorKind? failure;
  final bool isRunning;

  bool get isOffline => failure == ProviderErrorKind.offline;
}

/// Brings the builds of a workspace up to date. Runs once when the workspace
/// opens, and again when asked.
final syncProvider = NotifierProvider.autoDispose
    .family<SyncController, SyncState, WorkspaceId>(SyncController.new);

class SyncController extends Notifier<SyncState> {
  SyncController(this._workspace);

  static const _maxParallel = 6;
  static const _maxFollows = 12;

  final WorkspaceId _workspace;
  Timer? _next;

  SnapshotRepository get _snapshots =>
      SnapshotRepository(ref.read(databaseProvider), ref.read(clockProvider));
  String get _slot => SnapshotRepository.key(const ConnectionId(''), [
    'sync',
    _workspace.value,
  ]);

  @override
  SyncState build() {
    // Ends with the workspace and starts again after unlocking.
    ref
      ..watch(refreshCoordinatorProvider(_workspace))
      ..onDispose(() => _next?.cancel());
    Future.microtask(() async {
      if (!ref.mounted) return;
      final known = await _snapshots.read(_slot);
      if (!ref.mounted) return;
      state = SyncState(lastSynced: known?.fetchedAt);
      await refresh();
    }).ignore();
    return const SyncState();
  }

  /// Refreshes until the newest build of [resource] is finished, with growing
  /// pauses. For use after starting a build.
  Future<void> follow(ResourceId resource, [int round = 0]) async {
    _next?.cancel();
    await refresh();
    if (!ref.mounted || state.failure != null || round >= _maxFollows) return;
    final data = await ref.read(workspaceDataProvider(_workspace).future);
    if (!ref.mounted) return;
    final isBuilding = data.active.any(
      (project) => project.environments.any(
        (environment) =>
            environment.buildLink?.resource.id == resource &&
            environment.latest?.status == RemoteStatus.building,
      ),
    );
    if (!isBuilding) return;
    _next = Timer(
      Duration(seconds: round < 4 ? 2 << round : 60),
      () => follow(resource, round + 1).ignore(),
    );
  }

  /// Reads the newest builds of every linked resource once.
  Future<void> refresh() async {
    final data = await ref.read(workspaceDataProvider(_workspace).future);
    if (!ref.mounted) return;
    final links = {
      for (final project in data.active)
        for (final environment in project.environments)
          if (environment.buildLink case final link?)
            if (link.connection.state == LinkState.connected)
              link.resource.id: link,
    }.values.toList();
    if (links.isEmpty) return;

    state = SyncState(lastSynced: state.lastSynced, isRunning: true);
    final deployments = DeploymentRepository(
      ref.read(databaseProvider),
      ref.read(clockProvider),
    );
    final remote = ref.read(remoteProvider);
    ProviderErrorKind? failure;
    final done = await ref
        .read(refreshCoordinatorProvider(_workspace))
        .run(
          'builds',
          load: (scope) async {
            final results = <(ResourceLink, List<SyncedBuild>)>[];
            final queue = [...links];
            Future<void> worker() async {
              while (queue.isNotEmpty) {
                final link = queue.removeAt(0);
                try {
                  results.add((link, await _builds(remote, link, scope)));
                } on ProviderFailure catch (e) {
                  if (e.kind == ProviderErrorKind.canceled) return;
                  // One failing account must not hide the others.
                  failure = e.kind;
                }
              }
            }

            await Future.wait([
              for (var i = 0; i < _maxParallel; i++) worker(),
            ]);
            return results;
          },
          commit: (results) async {
            for (final (link, builds) in results) {
              await deployments.sync(
                link.resource.id,
                provider: link.connection.provider,
                builds: builds,
              );
            }
          },
        );
    if (!done || !ref.mounted) return;
    final last = failure == null
        ? await _snapshots.write(_slot, null)
        : state.lastSynced;
    if (ref.mounted) state = SyncState(lastSynced: last, failure: failure);
  }

  Future<List<SyncedBuild>> _builds(
    Remote remote,
    ResourceLink link,
    RequestScope scope,
  ) => remote.read<DeploymentReader, List<SyncedBuild>>(
    _workspace,
    link.connection,
    (adapter, context) async {
      final page = await adapter.history(
        context,
        ResourceRef(kind: link.resource.kind, remoteId: link.resource.remoteId),
        const PageQuery(),
      );
      return [
        for (final build in page.items)
          // Without these a build cannot be placed in a list.
          if ((build.environment, build.startedAt) case (
            final environment?,
            final startedAt?,
          ))
            SyncedBuild(
              remoteId: build.remoteId,
              environment: environment,
              status: build.status,
              startedAt: startedAt,
              isLive: build.isLive ?? false,
              ref: build.ref,
              sha: build.sha,
              message: build.message,
              duration: build.duration,
            ),
      ];
    },
    scope: scope,
    fresh: true,
  );
}
