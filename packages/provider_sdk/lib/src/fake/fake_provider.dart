import 'package:devdock_core/devdock_core.dart';
import 'package:devdock_provider_sdk/devdock_provider_sdk.dart';
import 'package:devdock_provider_sdk/transport.dart';

/// Adapter for [FakeCloud]. It uses the real transport, so the demo and the
/// tests take the same path as a real provider.
class FakeProvider
    implements
        ProviderAdapter,
        DeploymentReader,
        DnsReader,
        VariableReader,
        ResponseTimeReader,
        MutationPort {
  /// In the demo it stands in for the provider named [providerId].
  FakeProvider(TransportDeps deps, {this.providerId = id})
    : _clock = deps.clock,
      _transport = ProviderTransport(
        deps,
        providerId: providerId,
        // .invalid never resolves, so nothing can leave the device.
        origin: Uri.parse('https://$providerId.devdock.invalid'),
      );

  static const id = 'fake';

  static const edit = ActionOperation(
    'fake.edit',
    capability: Capability.writeEnvironment,
  );

  static const _writes = {
    Capability.writeEnvironment,
    Capability.redeploy,
    Capability.writeDns,
  };
  static const _buildKind = 'build';

  final ProviderTransport _transport;
  final Clock _clock;

  @override
  final String providerId;

  @override
  Future<AccountInfo> identify(RequestContext context) async {
    final me = Json((await _transport.read(context, ['me'])).json);
    return AccountInfo(
      externalAccountId: me.id('id'),
      name: me.text('name') ?? '',
      scopes: [
        for (final team in Json.listOf(me['teams']))
          AccountScope(id: team.id('id'), name: team.text('name') ?? ''),
      ],
    );
  }

  @override
  Future<Capabilities> capabilities(RequestContext context) async {
    final me = Json((await _transport.read(context, ['me'])).json);
    final permissions = me['permissions'];
    final canWrite =
        permissions is List<Object?> && permissions.contains('write');
    return Capabilities(
      {
        Capability.readResources,
        Capability.readDeployments,
        Capability.readLogs,
        Capability.readDns,
        if (canWrite) ..._writes,
      },
      limits: {
        if (!canWrite)
          for (final write in _writes) write: CapabilityLimit.permission,
      },
    );
  }

  @override
  Future<Page<RemoteResource>> discover(
    RequestContext context,
    PageQuery query,
  ) => _page(context, ['resources'], query, _resource);

  @override
  Future<ResourceSnapshot> refresh(
    RequestContext context,
    ResourceRef target,
  ) async {
    if (target.parentId case final parent?) {
      return _refreshChild(context, target, parent);
    }
    final json = Json(
      (await _transport.read(context, ['resources', target.remoteId])).json,
    );
    final fields = json['fields'];
    return ResourceSnapshot(
      resource: _resource(json),
      status: _status(json.text('state')),
      fields: {
        if (fields is Map<String, Object?>)
          for (final name in const ['region', 'note'])
            if (fields[name] case final String value) name: value,
      },
      fetchedAt: _clock.now(),
    );
  }

  Future<ResourceSnapshot> _refreshChild(
    RequestContext context,
    ResourceRef target,
    String parent,
  ) async {
    final isRecord = target.kind == DnsRecord.kind;
    final json = Json(
      (await _transport.read(context, [
        'resources',
        parent,
        isRecord ? 'records' : 'builds',
        target.remoteId,
      ])).json,
    );
    return ResourceSnapshot(
      resource: RemoteResource(
        kind: isRecord ? DnsRecord.kind : _buildKind,
        remoteId: json.id('id'),
        safeName: json.text('name') ?? json.id('id'),
      ),
      status: _status(json.text('state')),
      fields: isRecord
          ? _record(json).fields
          : {'commit': ?json.text('sha'), 'branch': ?json.text('ref')},
      fetchedAt: _clock.now(),
    );
  }

  @override
  Future<Page<DnsRecord>> records(
    RequestContext context,
    ResourceRef zone,
    PageQuery query,
  ) => _page(context, ['resources', zone.remoteId, 'records'], query, _record);

  DnsRecord _record(Json json) => DnsRecord(
    id: json.id('id'),
    type: json.id('type'),
    name: json.id('name'),
    content: json.text('content') ?? '',
    ttl: json.integer('ttl') ?? DnsRecord.automaticTtl,
    isProxied: json.flag('proxied') ?? false,
  );

  @override
  Future<List<String>> variableNames(
    RequestContext context,
    ResourceRef target,
  ) async {
    final names = Json(
      (await _transport.read(context, [
        'resources',
        target.remoteId,
        'variables',
      ])).json,
    )['names'];
    return names is List<Object?> ? [...names.whereType<String>()] : const [];
  }

  @override
  Future<List<MetricPoint>> responseTimes(
    RequestContext context,
    ResourceRef target,
    Duration range,
  ) async {
    final json = Json(
      (await _transport.read(
        context,
        ['resources', target.remoteId, 'response-times'],
        query: {'hours': '${range.inHours}'},
      )).json,
    );
    return [
      for (final point in Json.listOf(json['points']))
        if ((point.time('time'), point.integer('ms')) case (
          final time?,
          final value?,
        ))
          MetricPoint(time, value.toDouble()),
    ];
  }

  @override
  Future<Page<Build>> history(
    RequestContext context,
    ResourceRef target,
    PageQuery query,
  ) => _page(context, ['resources', target.remoteId, 'builds'], query, (json) {
    final duration = json.integer('durationMs');
    return Build(
      remoteId: json.id('id'),
      status: _status(json.text('state')),
      isLive: json.flag('live'),
      ref: json.text('ref'),
      sha: json.text('sha'),
      startedAt: json.time('startedAt'),
      duration: duration == null ? null : Duration(milliseconds: duration),
      message: json.text('message'),
      environment: switch (json.text('environment')) {
        final name? => EnvironmentKind.values.asNameMap()[name],
        null => null,
      },
    );
  });

  @override
  Stream<LogChunk> logs(RequestContext context, BuildRef build) async* {
    final json = Json(
      (await _transport.read(context, ['builds', build.remoteId, 'logs'])).json,
    );
    for (final line in Json.listOf(json['lines'])) {
      yield LogChunk(line.text('text') ?? '', time: line.time('time'));
    }
  }

  @override
  Future<ActionReceipt> execute(ApprovedIntent intent) async {
    final target = intent.target;
    final resource = ['resources', target.parentId ?? target.remoteId];
    final (method, path, body) = switch (intent.operation) {
      Operations.redeploy => (
        'POST',
        [...resource, 'builds', target.remoteId, 'redeploy'],
        null,
      ),
      Operations.setVariable => (
        'PATCH',
        [...resource, 'variables'],
        intent.values,
      ),
      Operations.createRecord => (
        'POST',
        [...resource, 'records'],
        _recordBody(intent.values),
      ),
      Operations.updateRecord => (
        'PATCH',
        [...resource, 'records', target.remoteId],
        _recordBody(intent.values),
      ),
      Operations.deleteRecord => (
        'DELETE',
        [...resource, 'records', target.remoteId],
        null,
      ),
      _ => ('PATCH', resource, intent.values),
    };
    final response = await _transport.write(intent, method, path, body: body);
    return ActionReceipt(providerRequestId: response.header('x-request-id'));
  }

  static Map<String, Object?> _recordBody(Map<String, String> values) => {
    for (final MapEntry(:key, :value) in values.entries)
      key: switch (key) {
        'proxied' => value == 'true',
        'ttl' => int.parse(value),
        _ => value,
      },
  };

  Future<Page<T>> _page<T>(
    RequestContext context,
    List<String> path,
    PageQuery query,
    T Function(Json) map,
  ) async {
    final response = await _transport.read(
      context,
      path,
      query: {'limit': '${query.limit}', 'cursor': ?query.cursor},
    );
    final json = Json(response.json);
    return Page(
      items: [for (final item in Json.listOf(json['items'])) map(item)],
      nextCursor: json.text('next'),
      fetchedAt: _clock.now(),
    );
  }

  RemoteResource _resource(Json json) => RemoteResource(
    kind: json.text('kind') ?? 'project',
    remoteId: json.id('id'),
    safeName: json.text('name') ?? json.id('id'),
  );

  RemoteStatus _status(String? state) => switch (state) {
    'READY' => RemoteStatus.ready,
    'BUILDING' => RemoteStatus.building,
    'ERROR' => RemoteStatus.failed,
    'CANCELED' => RemoteStatus.canceled,
    _ => RemoteStatus.unknown,
  };
}
