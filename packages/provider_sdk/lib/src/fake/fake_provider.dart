import 'package:devdock_core/devdock_core.dart';
import 'package:devdock_provider_sdk/devdock_provider_sdk.dart';
import 'package:devdock_provider_sdk/transport.dart';

/// Adapter for [FakeCloud]. It uses the real transport, so the demo and the
/// tests take the same path as a real provider.
class FakeProvider implements ProviderAdapter, DeploymentReader, MutationPort {
  FakeProvider(TransportDeps deps)
    : _clock = deps.clock,
      _transport = ProviderTransport(
        deps,
        providerId: id,
        // .invalid never resolves, so nothing can leave the device.
        origin: Uri.parse('https://fake.devdock.invalid'),
      );

  static const id = 'fake';

  static const edit = ActionOperation(
    'fake.edit',
    capability: Capability.writeEnvironment,
  );

  final ProviderTransport _transport;
  final Clock _clock;

  @override
  String get providerId => id;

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
        if (canWrite) Capability.writeEnvironment,
      },
      limits: {
        if (!canWrite) Capability.writeEnvironment: CapabilityLimit.permission,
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
    final response = await _transport.write(intent, 'PATCH', [
      'resources',
      intent.target.remoteId,
    ], body: intent.values);
    return ActionReceipt(providerRequestId: response.header('x-request-id'));
  }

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
