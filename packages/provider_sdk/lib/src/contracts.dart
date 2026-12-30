import 'package:devdock_core/devdock_core.dart';
import 'package:devdock_provider_sdk/src/models.dart';

/// Reader side of one provider. Failures are always a [ProviderFailure].
///
/// Optional features are separate interfaces, such as [DeploymentReader] and
/// [MutationPort], so that a missing feature cannot be called.
abstract interface class ProviderAdapter {
  String get providerId;

  Future<AccountInfo> identify(RequestContext context);

  /// What the adapter, the plan and the token allow together.
  Future<Capabilities> capabilities(RequestContext context);

  Future<Page<RemoteResource>> discover(
    RequestContext context,
    PageQuery query,
  );

  Future<ResourceSnapshot> refresh(RequestContext context, ResourceRef target);
}

abstract interface class DeploymentReader {
  Future<Page<Build>> history(
    RequestContext context,
    ResourceRef target,
    PageQuery query,
  );

  Stream<LogChunk> logs(RequestContext context, BuildRef build);
}

abstract interface class RepositoryReader {
  /// A part that the token may not read is listed in
  /// [RepositoryOverview.denied]; the rest is still returned.
  Future<RepositoryOverview> repository(
    RequestContext context,
    ResourceRef target,
  );
}

abstract interface class DnsReader {
  Future<Page<DnsRecord>> records(
    RequestContext context,
    ResourceRef zone,
    PageQuery query,
  );
}

abstract interface class VariableReader {
  /// Names only. Values are never read.
  Future<List<String>> variableNames(
    RequestContext context,
    ResourceRef target,
  );
}

abstract interface class ResponseTimeReader {
  /// Milliseconds, oldest first.
  Future<List<MetricPoint>> responseTimes(
    RequestContext context,
    ResourceRef target,
    Duration range,
  );
}

/// Writes that several providers share. An adapter executes the ones it knows.
abstract final class Operations {
  /// Targets a build of a linked resource.
  static const redeploy = ActionOperation(
    'deployment.redeploy',
    capability: Capability.redeploy,
  );

  /// The value travels as a secret value, by variable name.
  static const setVariable = ActionOperation(
    'variable.set',
    capability: Capability.writeEnvironment,
  );
  static const createRecord = ActionOperation(
    'dns.create',
    capability: Capability.writeDns,
  );
  static const updateRecord = ActionOperation(
    'dns.update',
    capability: Capability.writeDns,
  );
  static const deleteRecord = ActionOperation(
    'dns.delete',
    capability: Capability.writeDns,
    risk: ActionRisk.destructive,
  );
}
