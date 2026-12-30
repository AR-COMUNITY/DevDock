enum ProviderErrorKind {
  /// 401. The account must be connected again.
  unauthorized,

  /// 403. The token lacks a scope, or the plan does not include this.
  forbidden,

  /// 404 or 410. May also mean that the token cannot see it.
  notFound,

  /// 409 or 412. Reload and review again.
  conflict,

  /// 429, or a 403 that carries rate limit headers.
  rateLimited,

  /// Another 4xx: the provider did not accept the request.
  rejected,

  /// 5xx.
  unavailable,
  timeout,
  offline,
  canceled,

  /// The response could not be understood, or was too large.
  invalidResponse,

  /// A redirect pointed to another origin.
  blockedOrigin,

  /// The certificate of the provider could not be verified.
  untrusted,

  /// The secret could not be read from the vault.
  noSecret,
}

/// Carries only codes. Provider messages, URLs and headers are dropped at the
/// transport, because they may repeat a token or private data.
final class ProviderFailure implements Exception {
  const ProviderFailure(this.kind, {this.retryAfter});

  final ProviderErrorKind kind;
  final Duration? retryAfter;

  @override
  String toString() => 'ProviderFailure(${kind.name})';
}
