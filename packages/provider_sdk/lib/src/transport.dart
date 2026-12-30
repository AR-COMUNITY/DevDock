import 'dart:async';
import 'dart:collection';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:devdock_core/devdock_core.dart';
import 'package:devdock_provider_sdk/src/models.dart';
import 'package:devdock_provider_sdk/src/secret_resolver.dart';
import 'package:dio/dio.dart';
import 'package:dio/io.dart';

final class TransportLimits {
  const TransportLimits({
    this.connectTimeout = const Duration(seconds: 10),
    this.attemptTimeout = const Duration(seconds: 20),
    this.maxRetries = 2,
    this.maxRedirects = 3,
    this.maxParallel = 4,
    this.maxResponseBytes = 5 * 1024 * 1024,
    this.maxQuotaWait = const Duration(seconds: 30),
    this.firstBackoff = const Duration(milliseconds: 500),
  });

  final Duration connectTimeout;

  /// For one request, including its body.
  final Duration attemptTimeout;

  /// Extra attempts of a read. Writes are never repeated.
  final int maxRetries;
  final int maxRedirects;

  /// Requests at the same time, per account.
  final int maxParallel;
  final int maxResponseBytes;

  /// A read waits this long for its quota. Beyond that it fails at once and
  /// reports when to try again.
  final Duration maxQuotaWait;
  final Duration firstBackoff;
}

/// What every adapter gets from the composition root.
final class TransportDeps {
  TransportDeps({
    required this.secrets,
    this.clock = const SystemClock(),
    this.limits = const TransportLimits(),
    this.http,
    this.sleep = Future<void>.delayed,
    Random? random,
  }) : random = random ?? Random();

  final SecretResolver secrets;
  final Clock clock;
  final TransportLimits limits;

  /// Replaces the network. Used by the demo and by tests.
  final HttpClientAdapter? http;
  final Future<void> Function(Duration duration) sleep;
  final Random random;
}

final class ApiResponse {
  const ApiResponse._(
    this.status,
    this._headers,
    this._body, {
    this.isTruncated = false,
  });

  final int status;
  final Map<String, List<String>> _headers;
  final Uint8List _body;

  /// Only the end of a long text, see [ProviderTransport.readLinked].
  final bool isTruncated;

  /// [name] in lower case.
  String? header(String name) => _headers[name]?.firstOrNull;

  /// Not sanitized. Never log it.
  String get text => utf8.decode(_body, allowMalformed: true);

  Object? get json {
    try {
      return jsonDecode(text);
    } on FormatException {
      throw const ProviderFailure(ProviderErrorKind.invalidResponse);
    }
  }
}

/// HTTP client of one provider, bound to one origin.
///
/// Paths are lists of segments, so an ID can never point somewhere else.
/// Nothing is logged, and failures carry only a [ProviderErrorKind].
class ProviderTransport {
  ProviderTransport(
    this._deps, {
    required this.providerId,
    required this.origin,
    this._headers = const {},
  }) {
    if (!origin.isScheme('https') || origin != Uri.parse(origin.origin)) {
      throw ArgumentError.value(
        origin,
        'origin',
        'must be a plain https origin',
      );
    }
    _dio.httpClientAdapter = _deps.http ?? IOHttpClientAdapter();
  }

  final TransportDeps _deps;
  final String providerId;
  final Uri origin;
  final Map<String, String> _headers;

  final _dio = Dio();
  final Map<SessionRef, _Account> _accounts = {};
  final Map<String, _SharedRead> _reads = {};
  final _etags = _EtagCache();

  TransportLimits get _limits => _deps.limits;

  /// Reads with retries. The same read by several callers is sent once.
  ///
  /// With [useEtag] the last small response is kept in memory and asked for
  /// again only when it changed. Do not use it for sensitive responses.
  Future<ApiResponse> read(
    RequestContext context,
    List<String> path, {
    Map<String, String> query = const {},
    Map<String, String> headers = const {},
    bool useEtag = false,
  }) async {
    context.scope.ensureActive();
    final uri = _uri(path, query);
    final key = jsonEncode([context.session.value, '$uri', headers]);

    final known = context.fresh ? null : _reads[key];
    final _SharedRead shared;
    if (known != null) {
      shared = known;
    } else {
      shared = _reads[key] = _SharedRead();
      shared.start(
        _read(
          context.session,
          uri,
          headers,
          etagKey: useEtag ? key : null,
          work: shared,
        ).whenComplete(() => _forget(key, shared)),
      );
    }
    return shared.join(
      context.scope,
      context.deadline.difference(_deps.clock.now()),
      onUnused: () => _forget(key, shared),
    );
  }

  /// Reads a text that the provider hands out through a link to another host,
  /// such as a log file. Of a long text only the last [maxBytes] are kept.
  ///
  /// The link may only lead to one of [hosts] or below it. It is followed once,
  /// without the token and without any header of the provider.
  Future<ApiResponse> readLinked(
    RequestContext context,
    List<String> path, {
    required List<String> hosts,
    int maxBytes = 1024 * 1024,
  }) {
    context.scope.ensureActive();
    final work = _SharedRead();
    work.start(
      _read(
        context.session,
        _uri(path, const {}),
        const {},
        etagKey: null,
        work: work,
        link: (hosts: hosts, maxBytes: maxBytes),
      ),
    );
    return work.join(
      context.scope,
      context.deadline.difference(_deps.clock.now()),
      onUnused: () {},
    );
  }

  /// Sends one write, exactly once, for the account and the permission in
  /// [intent]. A redirect is never followed.
  Future<ApiResponse> write(
    ApprovedIntent intent,
    String method,
    List<String> path, {
    Map<String, String> query = const {},
    Object? body,
  }) async {
    final session = SessionRef.of(intent.target.connectionId);
    final uri = _uri(path, query);
    final account = _account(session);
    return account.lane.run(() async {
      final wait = account.quotaWait(_deps.clock.now());
      if (wait > Duration.zero) {
        throw ProviderFailure(ProviderErrorKind.rateLimited, retryAfter: wait);
      }
      final secret = await _secret(session);
      intent.claim(providerId: providerId);
      final ApiResponse response;
      try {
        response = await _send(method, uri, secret, body: body);
      } on _SendFailure catch (e) {
        if (!e.maybeSent) intent.markNotApplied();
        throw ProviderFailure(e.kind);
      }
      if (_isSuccess(response.status)) return response;
      final failure = _failureOf(account, response);
      // A 408 or 5xx may come from a gateway after the change was made.
      if (response.status < 500 && response.status != 408) {
        intent.markNotApplied();
      }
      throw failure;
    });
  }

  void close() {
    for (final read in _reads.values) {
      read.abort();
    }
    _dio.close(force: true);
  }

  void _forget(String key, _SharedRead read) {
    if (identical(_reads[key], read)) _reads.remove(key);
  }

  _Account _account(SessionRef session) =>
      _accounts[session] ??= _Account(_limits.maxParallel);

  Uri _uri(List<String> path, Map<String, String> query) {
    // Uri would resolve dots and so leave the intended path.
    if (path.any((s) => s.isEmpty || s == '.' || s == '..')) {
      throw const ProviderFailure(ProviderErrorKind.rejected);
    }
    return origin.replace(
      pathSegments: path,
      queryParameters: query.isEmpty ? null : query,
    );
  }

  Future<ApiResponse> _read(
    SessionRef session,
    Uri start,
    Map<String, String> headers, {
    required String? etagKey,
    required _SharedRead work,
    _Link? link,
  }) async {
    final account = _account(session);
    final cached = etagKey == null ? null : _etags[etagKey];
    var uri = start;
    var retries = 0;
    var redirects = 0;
    var renewed = false;
    var isLinked = false;
    var secret = await _secret(session);

    Future<void> retryAfter(ProviderFailure failure, Duration wait) async {
      if (retries >= _limits.maxRetries) throw failure;
      retries++;
      if (wait > Duration.zero) await work.unlessAborted(_deps.sleep(wait));
    }

    while (true) {
      final ApiResponse response;
      try {
        response = await account.lane.run(() async {
          await _waitForQuota(account, work);
          return isLinked
              ? _send('GET', uri, null, work: work, tail: link!.maxBytes)
              : _send(
                  'GET',
                  uri,
                  secret,
                  headers: {
                    ...headers,
                    if (cached != null) 'if-none-match': cached.header('etag')!,
                  },
                  work: work,
                );
        });
      } on _SendFailure catch (e) {
        final failure = ProviderFailure(e.kind);
        final again =
            e.kind == ProviderErrorKind.timeout ||
            e.kind == ProviderErrorKind.unavailable;
        if (!again) throw failure;
        await retryAfter(failure, _backoff(retries));
        (uri, isLinked) = (start, false);
        continue;
      }

      final status = response.status;
      if (_isSuccess(status)) {
        if (etagKey != null) _etags.keep(etagKey, response);
        return response;
      }
      if (isLinked) {
        // The link has run out, or the other host has a problem. Neither says
        // anything about the account.
        const failure = ProviderFailure(ProviderErrorKind.unavailable);
        await retryAfter(failure, _backoff(retries));
        (uri, isLinked) = (start, false);
        continue;
      }
      if (status == HttpStatus.notModified && cached != null) return cached;
      if (_isRedirect(status)) {
        if (link != null) {
          final target = _linkTarget(uri, response, link.hosts);
          if (target != null) {
            (uri, isLinked) = (target, true);
            continue;
          }
        }
        uri = _redirect(uri, response, ++redirects);
        continue;
      }
      final failure = _failureOf(account, response);
      switch (failure.kind) {
        case ProviderErrorKind.unauthorized when !renewed:
          renewed = true;
          secret = await _renew(account, session, secret) ?? (throw failure);
        case ProviderErrorKind.rateLimited:
          // The wait itself happens in _waitForQuota, for the whole account.
          await retryAfter(failure, Duration.zero);
        case ProviderErrorKind.timeout || ProviderErrorKind.unavailable:
          await retryAfter(failure, _backoff(retries));
        default:
          throw failure;
      }
    }
  }

  Future<void> _waitForQuota(_Account account, _SharedRead work) async {
    while (true) {
      final wait = account.quotaWait(_deps.clock.now());
      if (wait <= Duration.zero) return;
      if (wait > _limits.maxQuotaWait) {
        throw ProviderFailure(ProviderErrorKind.rateLimited, retryAfter: wait);
      }
      await work.unlessAborted(_deps.sleep(wait));
    }
  }

  /// Full jitter, so several accounts do not retry in step.
  Duration _backoff(int retry) =>
      _limits.firstBackoff * (1 << retry) * _deps.random.nextDouble();

  Uri _redirect(Uri from, ApiResponse response, int count) {
    final location = Uri.tryParse(response.header('location') ?? '');
    if (location == null || count > _limits.maxRedirects) {
      throw const ProviderFailure(ProviderErrorKind.invalidResponse);
    }
    final target = from.resolveUri(location);
    if (!target.isScheme('https') ||
        target.userInfo.isNotEmpty ||
        target.origin != origin.origin) {
      throw const ProviderFailure(ProviderErrorKind.blockedOrigin);
    }
    return target;
  }

  /// Null for a redirect within the origin, which is followed as usual.
  Uri? _linkTarget(Uri from, ApiResponse response, List<String> hosts) {
    final location = Uri.tryParse(response.header('location') ?? '');
    if (location == null) return null;
    final target = from.resolveUri(location);
    final isAllowed =
        target.isScheme('https') &&
        target.userInfo.isEmpty &&
        target.port == 443 &&
        target.origin != origin.origin &&
        hosts.any((h) => target.host == h || target.host.endsWith('.$h'));
    return isAllowed ? target : null;
  }

  Future<String> _secret(SessionRef session) async {
    String? secret;
    try {
      secret = await _deps.secrets.resolve(session);
    } catch (_) {
      secret = null;
    }
    // Anything else cannot be sent in a header, and the error would quote it.
    if (secret == null || !_headerSafe.hasMatch(secret)) {
      throw const ProviderFailure(ProviderErrorKind.noSecret);
    }
    return secret;
  }

  /// One renewal at a time per account, because a renewal token may work only
  /// once.
  Future<String?> _renew(
    _Account account,
    SessionRef session,
    String rejected,
  ) => account.renewal ??= () async {
    try {
      final current = await _secret(session);
      if (current != rejected) return current;
      final next = await _deps.secrets.renew(session);
      return next != null && _headerSafe.hasMatch(next) ? next : null;
    } catch (_) {
      return null;
    } finally {
      account.renewal = null;
    }
  }();

  Future<ApiResponse> _send(
    String method,
    Uri uri,
    String? secret, {
    Map<String, String> headers = const {},
    Object? body,
    _SharedRead? work,
    int? tail,
  }) async {
    final cancel = CancelToken();
    var timedOut = false;
    final timer = Timer(_limits.attemptTimeout, () {
      timedOut = true;
      cancel.cancel();
    });
    work?.onAbort = cancel.cancel;
    try {
      if (work?.isAborted ?? false) {
        throw const ProviderFailure(ProviderErrorKind.canceled);
      }
      final response = await _dio.requestUri<ResponseBody>(
        uri,
        data: body == null ? null : jsonEncode(body),
        cancelToken: cancel,
        options: Options(
          method: method,
          responseType: ResponseType.stream,
          followRedirects: false,
          validateStatus: (_) => true,
          connectTimeout: _limits.connectTimeout,
          contentType: body == null ? null : Headers.jsonContentType,
          headers: {
            'user-agent': 'DevDock',
            if (secret == null)
              'accept': '*/*'
            else ...{
              'accept': 'application/json',
              ..._headers,
              ...headers,
              'authorization': 'Bearer $secret',
            },
          },
        ),
      );
      final status = response.statusCode ?? 0;
      final (bytes, isTruncated) = await _readBody(
        response.data!.stream,
        tail: tail,
      );
      return ApiResponse._(
        status,
        {
          for (final MapEntry(:key, :value) in response.headers.map.entries)
            key.toLowerCase(): value,
        },
        bytes,
        isTruncated: isTruncated,
      );
    } on _SendFailure {
      rethrow;
    } catch (e) {
      // The original error may quote the URL, headers or body. Drop it here.
      if (timedOut) throw const _SendFailure(ProviderErrorKind.timeout);
      if (work?.isAborted ?? false) {
        throw const ProviderFailure(ProviderErrorKind.canceled);
      }
      throw _sendFailure(e);
    } finally {
      timer.cancel();
      work?.onAbort = null;
    }
  }

  /// Everything, or only the last [tail] bytes of a text of any size.
  Future<(Uint8List, bool)> _readBody(
    Stream<Uint8List> stream, {
    int? tail,
  }) async {
    final chunks = Queue<Uint8List>();
    var kept = 0;
    var total = 0;
    final limit = tail == null ? _limits.maxResponseBytes : _maxLinkedBytes;
    await for (final chunk in stream) {
      total += chunk.length;
      if (total > limit) {
        throw const _SendFailure(ProviderErrorKind.invalidResponse);
      }
      chunks.add(chunk);
      kept += chunk.length;
      while (tail != null && kept - chunks.first.length >= tail) {
        kept -= chunks.removeFirst().length;
      }
    }
    final builder = BytesBuilder(copy: false);
    chunks.forEach(builder.add);
    var bytes = builder.takeBytes();
    if (tail != null && bytes.length > tail) {
      bytes = Uint8List.sublistView(bytes, bytes.length - tail);
    }
    return (bytes, bytes.length < total);
  }

  ProviderFailure _failureOf(_Account account, ApiResponse response) {
    final wait = _quotaWait(response, _deps.clock.now());
    final kind = switch (response.status) {
      401 => ProviderErrorKind.unauthorized,
      429 => ProviderErrorKind.rateLimited,
      403 when wait != null => ProviderErrorKind.rateLimited,
      402 || 403 => ProviderErrorKind.forbidden,
      404 || 410 => ProviderErrorKind.notFound,
      408 => ProviderErrorKind.timeout,
      409 || 412 => ProviderErrorKind.conflict,
      >= 400 && < 500 => ProviderErrorKind.rejected,
      >= 500 => ProviderErrorKind.unavailable,
      _ => ProviderErrorKind.invalidResponse,
    };
    if (kind != ProviderErrorKind.rateLimited) return ProviderFailure(kind);
    account.blockFor(wait ?? _defaultQuotaWait, _deps.clock.now());
    return ProviderFailure(
      kind,
      retryAfter: account.quotaWait(_deps.clock.now()),
    );
  }
}

final _headerSafe = RegExp(r'^[\x21-\x7E]+$');

typedef _Link = ({List<String> hosts, int maxBytes});

const _maxLinkedBytes = 64 * 1024 * 1024;
const _defaultQuotaWait = Duration(minutes: 1);
const _longestQuotaWait = Duration(hours: 1);

bool _isSuccess(int status) => status >= 200 && status < 300;

bool _isRedirect(int status) =>
    const {301, 302, 303, 307, 308}.contains(status);

/// Null when the response does not speak about a quota.
Duration? _quotaWait(ApiResponse response, DateTime now) {
  final retryAfter = response.header('retry-after');
  if (retryAfter != null) {
    final seconds = int.tryParse(retryAfter);
    if (seconds != null) return _positive(Duration(seconds: seconds));
    try {
      return _positive(HttpDate.parse(retryAfter).difference(now));
    } on Exception {
      return _defaultQuotaWait;
    }
  }
  if (response.header('x-ratelimit-remaining') != '0') return null;
  final reset = int.tryParse(response.header('x-ratelimit-reset') ?? '');
  if (reset == null) return _defaultQuotaWait;
  return _positive(
    DateTime.fromMillisecondsSinceEpoch(
      reset * 1000,
      isUtc: true,
    ).difference(now),
  );
}

/// Between one second and [_longestQuotaWait], so a broken header can neither
/// cause a busy loop nor block an account forever.
Duration _positive(Duration wait) => wait < const Duration(seconds: 1)
    ? const Duration(seconds: 1)
    : wait > _longestQuotaWait
    ? _longestQuotaWait
    : wait;

/// No usable answer came back.
final class _SendFailure implements Exception {
  const _SendFailure(this.kind, {this.maybeSent = true});

  final ProviderErrorKind kind;
  final bool maybeSent;
}

/// Only an error while connecting proves that nothing was sent. Dio also
/// reports a connection that broke later as a connection error.
_SendFailure _sendFailure(Object error) {
  if (error is! DioException) {
    return const _SendFailure(ProviderErrorKind.unavailable);
  }
  final cause = error.error;
  return switch (error.type) {
    DioExceptionType.connectionTimeout => const _SendFailure(
      ProviderErrorKind.timeout,
      maybeSent: false,
    ),
    DioExceptionType.connectionError when cause is SocketException =>
      const _SendFailure(ProviderErrorKind.offline, maybeSent: false),
    _ when cause is HandshakeException => const _SendFailure(
      ProviderErrorKind.untrusted,
      maybeSent: false,
    ),
    _ => const _SendFailure(ProviderErrorKind.unavailable),
  };
}

/// Shared by all requests of one account.
class _Account {
  _Account(int maxParallel) : lane = _Lane(maxParallel);

  final _Lane lane;
  Future<String?>? renewal;
  DateTime? _blockedUntil;

  void blockFor(Duration wait, DateTime now) {
    final until = now.add(wait);
    final current = _blockedUntil;
    if (current == null || until.isAfter(current)) _blockedUntil = until;
  }

  Duration quotaWait(DateTime now) =>
      _blockedUntil?.difference(now) ?? Duration.zero;
}

/// Runs a limited number of tasks at once, in order of arrival.
class _Lane {
  _Lane(this._free);

  int _free;
  final Queue<Completer<void>> _waiting = Queue();

  Future<T> run<T>(Future<T> Function() task) async {
    if (_free > 0) {
      _free--;
    } else {
      final turn = Completer<void>();
      _waiting.add(turn);
      await turn.future;
    }
    try {
      return await task();
    } finally {
      if (_waiting.isEmpty) {
        _free++;
      } else {
        _waiting.removeFirst().complete();
      }
    }
  }
}

/// One read that several callers wait for. It is aborted when the last caller
/// has left.
class _SharedRead {
  final _aborted = Completer<Never>();
  late final Future<ApiResponse> _result;
  int _callers = 0;
  void Function()? onAbort;

  bool get isAborted => _aborted.isCompleted;

  void start(Future<ApiResponse> work) {
    _result = work..ignore();
    _aborted.future.ignore();
  }

  void abort() {
    if (isAborted) return;
    _aborted.completeError(const ProviderFailure(ProviderErrorKind.canceled));
    onAbort?.call();
  }

  Future<T> unlessAborted<T>(Future<T> work) =>
      Future.any([work, _aborted.future]);

  Future<ApiResponse> join(
    RequestScope scope,
    Duration timeLeft, {
    required void Function() onUnused,
  }) {
    _callers++;
    final done = Completer<ApiResponse>();
    void finish(void Function() complete) {
      if (done.isCompleted) return;
      complete();
      if (--_callers == 0) {
        onUnused();
        abort();
      }
    }

    void fail(ProviderErrorKind kind) =>
        finish(() => done.completeError(ProviderFailure(kind)));
    final timer = Timer(timeLeft, () => fail(ProviderErrorKind.timeout));
    final detach = scope.onCancel(() => fail(ProviderErrorKind.canceled));
    _result.then(
      (response) => finish(() => done.complete(response)),
      onError: (Object e) => finish(() => done.completeError(e)),
    );
    return done.future.whenComplete(() {
      timer.cancel();
      detach();
    });
  }
}

/// Small responses with an ETag, the most recently used last.
class _EtagCache {
  static const _maxEntries = 64;
  static const _maxBytes = 256 * 1024;

  final Map<String, ApiResponse> _entries = {};

  ApiResponse? operator [](String key) {
    final entry = _entries.remove(key);
    return entry == null ? null : _entries[key] = entry;
  }

  void keep(String key, ApiResponse response) {
    _entries.remove(key);
    if (response.header('etag') == null || response._body.length > _maxBytes) {
      return;
    }
    _entries[key] = response;
    if (_entries.length > _maxEntries) _entries.remove(_entries.keys.first);
  }
}
