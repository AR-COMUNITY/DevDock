/// One thing an adapter may be able to do.
enum Capability {
  readResources,
  readDeployments,
  readLogs,
  readDns,
  readDomains,
  readEnvironment,
  redeploy(isWrite: true),
  writeDns(isWrite: true),
  purgeCache(isWrite: true),
  writeEnvironment(isWrite: true);

  const Capability({this.isWrite = false});

  final bool isWrite;
}

/// Why something is not available, so the UI can explain it.
enum CapabilityLimit { notSupported, plan, permission, platform, readOnly }

/// What is possible right now. Anything not listed is not allowed.
final class Capabilities {
  const Capabilities(this.allowed, {this.limits = const {}});

  static const none = Capabilities({});

  final Set<Capability> allowed;
  final Map<Capability, CapabilityLimit> limits;

  bool has(Capability capability) => allowed.contains(capability);

  /// Null when [capability] is allowed.
  CapabilityLimit? limitOf(Capability capability) => has(capability)
      ? null
      : limits[capability] ?? CapabilityLimit.notSupported;

  /// Allows only what both sides allow.
  Capabilities intersect(Capabilities other) => Capabilities(
    allowed.intersection(other.allowed),
    limits: {...other.limits, ...limits},
  );

  /// Without any write, for read-only mode.
  Capabilities get readOnly => Capabilities(
    {...allowed.where((c) => !c.isWrite)},
    limits: {
      ...limits,
      for (final c in allowed)
        if (c.isWrite) c: CapabilityLimit.readOnly,
    },
  );
}
