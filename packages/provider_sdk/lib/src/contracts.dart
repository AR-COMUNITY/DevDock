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
