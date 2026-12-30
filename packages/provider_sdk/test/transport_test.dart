import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:devdock_core/devdock_core.dart';
import 'package:devdock_provider_sdk/devdock_provider_sdk.dart';
import 'package:devdock_provider_sdk/fake.dart';
import 'package:devdock_provider_sdk/transport.dart';
import 'package:devdock_provider_testing/devdock_provider_testing.dart';
import 'package:dio/dio.dart'
    show HttpClientAdapter, RequestOptions, ResponseBody;
import 'package:dio/io.dart';
import 'package:test/test.dart';

final origin = Uri.parse('https://fake.devdock.invalid');

Matcher failsWith(ProviderErrorKind kind, {Duration? retryAfter}) => throwsA(
  isA<ProviderFailure>()
      .having((e) => e.kind, 'kind', kind)
      .having((e) => e.retryAfter, 'retryAfter', retryAfter),
);

/// Sends https requests of the transport to a local plain HTTP server.
class _Local implements HttpClientAdapter {
  _Local(this.port);

  final int port;
  final _io = IOHttpClientAdapter();

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) => _io.fetch(
    options.copyWith(
      path:
          'http://127.0.0.1:$port${options.uri.path}'
          '${options.uri.hasQuery ? '?${options.uri.query}' : ''}',
      queryParameters: const {},
    ),
    requestStream,
    cancelFuture,
  );

  @override
  void close({bool force = false}) => _io.close(force: force);
}

/// Answers with a link, and with a text behind it.
class _Linked implements HttpClientAdapter {
  final List<RequestOptions> requests = [];
  String location = '';
  int status = 200;
  String body = '';

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    final headers = {
      'location': [location],
    };
    return options.uri.host == origin.host
        ? ResponseBody.fromString('', 302, headers: headers)
        : ResponseBody.fromString(body, status, headers: headers);
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  late FaultInjector http;
  late TestClock clock;
  late TestSecrets secrets;
  late RequestScope scope;
  late ProviderTransport transport;

  ProviderTransport build(
    HttpClientAdapter adapter, {
    TransportLimits limits = const TransportLimits(
      attemptTimeout: Duration(milliseconds: 200),
      maxParallel: 2,
      maxResponseBytes: 1000,
    ),
  }) => ProviderTransport(
    TransportDeps(
      secrets: secrets,
      clock: clock,
      http: adapter,
      limits: limits,
      sleep: clock.sleep,
    ),
    providerId: 'fake',
    origin: origin,
  );

  setUp(() {
    http = FaultInjector(FakeCloud());
    clock = TestClock();
    secrets = TestSecrets();
    scope = RequestScope();
    transport = build(http);
  });

  RequestContext context({
    String account = 'c1',
    RequestScope? within,
    Duration timeLeft = const Duration(minutes: 5),
    bool fresh = false,
  }) => RequestContext(
    session: SessionRef.of(ConnectionId(account)),
    workspaceId: const WorkspaceId('w1'),
    scope: within ?? scope,
    deadline: clock.now().add(timeLeft),
    fresh: fresh,
  );

  Future<ApiResponse> me([RequestContext? c]) =>
      transport.read(c ?? context(), ['me']);

  group('origin', () {
    test('only a plain https origin is accepted', () {
      for (final bad in [
        'http://api.example.com',
        'https://api.example.com/v1',
        'https://user@api.example.com',
      ]) {
        expect(
          () => ProviderTransport(
            TransportDeps(secrets: secrets),
            providerId: 'x',
            origin: Uri.parse(bad),
          ),
          throwsArgumentError,
        );
      }
    });

    test('an ID cannot leave its path', () async {
      await expectLater(
        transport.read(context(), ['resources', '..', 'me']),
        failsWith(ProviderErrorKind.rejected),
      );
      expect(http.requests, isEmpty);
      await expectLater(
        transport.read(context(), ['resources', '//evil.invalid/../me?x=1#y']),
        failsWith(ProviderErrorKind.notFound),
      );
      final uri = http.requests.single.uri;
      expect(uri.host, origin.host);
      expect(uri.pathSegments, hasLength(2));
      expect(uri.hasQuery, isFalse);
    });

    test('a redirect stays on the origin, with the token', () async {
      http.next.add(const Fault.status(301, headers: {'location': '/me'}));
      expect((await transport.read(context(), ['old'])).status, HttpStatus.ok);
      expect(http.requests.last.uri, origin.replace(path: '/me'));
      expect(http.requests.last.headers['authorization'], 'Bearer $sentinel');
    });

    for (final location in [
      'https://elsewhere.invalid/me',
      '//elsewhere.invalid/me',
      'http://fake.devdock.invalid/me',
      'https://fake.devdock.invalid:444/me',
      'https://x@fake.devdock.invalid/me',
    ]) {
      test('a redirect to $location is blocked', () async {
        http.next.add(Fault.status(302, headers: {'location': location}));
        await expectLater(me(), failsWith(ProviderErrorKind.blockedOrigin));
        expect(http.requests, hasLength(1));
      });
    }

    test('a redirect loop ends', () async {
      http.always = const Fault.status(302, headers: {'location': '/me'});
      await expectLater(me(), failsWith(ProviderErrorKind.invalidResponse));
      expect(http.requests, hasLength(4));
    });
  });

  group('links', () {
    const hosts = ['logs.invalid'];
    final linked = _Linked();
    late ProviderTransport links;

    setUp(() {
      linked
        ..requests.clear()
        ..location = 'https://a.logs.invalid/file?sig=x'
        ..status = 200
        ..body = 'one\ntwo';
      links = build(linked);
    });

    Future<ApiResponse> read({int maxBytes = 100}) =>
        links.readLinked(context(), ['log'], hosts: hosts, maxBytes: maxBytes);

    test('are opened without the token', () async {
      expect((await read()).text, 'one\ntwo');
      expect(linked.requests, hasLength(2));
      expect(linked.requests.first.headers['authorization'], isNotNull);
      final link = linked.requests.last;
      expect(
        link.headers.keys.map((k) => k.toLowerCase()),
        isNot(contains('authorization')),
      );
      expect('${link.headers}', isNot(contains(sentinel)));
    });

    test('keep only the end of a long text', () async {
      linked.body = '${'x' * 5000}end';
      final response = await read(maxBytes: 10);
      expect(response.text, 'xxxxxxxend');
      expect(response.isTruncated, isTrue);
    });

    for (final location in [
      'https://logs.invalid.evil.invalid/file',
      'https://evillogs.invalid/file',
      'http://a.logs.invalid/file',
      'https://user@a.logs.invalid/file',
      'https://a.logs.invalid:8443/file',
    ]) {
      test('do not lead to $location', () async {
        linked.location = location;
        await expectLater(read(), failsWith(ProviderErrorKind.blockedOrigin));
        expect(linked.requests, hasLength(1));
      });
    }

    test('that fail are asked for again, and blame no account', () async {
      linked.status = 403;
      await expectLater(read(), failsWith(ProviderErrorKind.unavailable));
      expect(
        [for (final r in linked.requests) r.uri.host],
        [
          for (var i = 0; i < 3; i++) ...[origin.host, 'a.logs.invalid'],
        ],
      );
    });

    test('are not followed a second time', () async {
      linked.status = 302;
      await expectLater(read(), failsWith(ProviderErrorKind.unavailable));
    });
  });

  group('retry', () {
    test('a read recovers and backs off with a growing limit', () async {
      http.next.addAll(const [Fault.status(503), Fault.dropped()]);
      expect((await me()).status, 200);
      expect(http.requests, hasLength(3));
      expect(clock.sleeps, hasLength(2));
      expect(clock.sleeps[0], lessThan(const Duration(milliseconds: 500)));
      expect(clock.sleeps[1], lessThan(const Duration(seconds: 1)));
    });

    test('a read that never answers ends as a timeout', () async {
      http.always = const Fault.hang();
      await expectLater(me(), failsWith(ProviderErrorKind.timeout));
      expect(http.requests, hasLength(3));
    });

    test('offline is reported at once', () async {
      http.always = const Fault.offline();
      await expectLater(me(), failsWith(ProviderErrorKind.offline));
      expect(http.requests, hasLength(1));
    });

    test('the deadline ends a slow read', () async {
      http.gate = Completer<void>().future;
      await expectLater(
        me(context(timeLeft: const Duration(milliseconds: 20))),
        failsWith(ProviderErrorKind.timeout),
      );
    });
  });

  group('session', () {
    test('a 401 renews once and repeats the read', () async {
      secrets.renewed = 'second';
      http.next.add(const Fault.status(401));
      expect((await me()).status, 200);
      expect(http.requests.last.headers['authorization'], 'Bearer second');
      expect(secrets.renewals, 1);
    });

    test('a second 401 gives up', () async {
      secrets.renewed = 'second';
      http.always = const Fault.status(401);
      await expectLater(me(), failsWith(ProviderErrorKind.unauthorized));
      expect(http.requests, hasLength(2));
      expect(secrets.renewals, 1);
    });

    test('parallel 401s share one renewal', () async {
      secrets.renewed = 'second';
      http.next.addAll(const [Fault.status(401), Fault.status(401)]);
      await Future.wait([
        me(),
        transport.read(context(), ['resources']),
      ]);
      expect(secrets.renewals, 1);
    });

    test('nothing is sent without a usable secret', () async {
      for (final bad in [null, '', 'line\nbreak', 'ünicode']) {
        secrets.secret = bad;
        await expectLater(me(), failsWith(ProviderErrorKind.noSecret));
      }
      expect(http.requests, isEmpty);
    });
  });

  group('quota', () {
    test('all reads of the account wait, other accounts do not', () async {
      http.next.add(const Fault.status(429, headers: {'retry-after': '20'}));
      expect((await me()).status, 200);
      expect(clock.sleeps, [const Duration(seconds: 20)]);

      http.always = const Fault.status(429, headers: {'retry-after': '120'});
      await expectLater(
        me(),
        failsWith(
          ProviderErrorKind.rateLimited,
          retryAfter: const Duration(seconds: 120),
        ),
      );
      http.always = null;
      final sent = http.requests.length;
      await expectLater(
        transport.read(context(), ['resources']),
        failsWith(
          ProviderErrorKind.rateLimited,
          retryAfter: const Duration(seconds: 120),
        ),
      );
      expect(http.requests, hasLength(sent));
      expect((await me(context(account: 'c2'))).status, 200);
      clock.time = clock.time.add(const Duration(seconds: 121));
      expect((await me()).status, 200);
    });

    test('a 403 is a quota only when its headers say so', () async {
      final reset =
          clock.now().add(const Duration(minutes: 9)).millisecondsSinceEpoch ~/
          1000;
      http.next.add(
        Fault.status(
          403,
          headers: {
            'x-ratelimit-remaining': '0',
            'x-ratelimit-reset': '$reset',
          },
        ),
      );
      await expectLater(
        me(),
        failsWith(
          ProviderErrorKind.rateLimited,
          retryAfter: const Duration(minutes: 9),
        ),
      );
      http.next.add(
        const Fault.status(403, headers: {'x-ratelimit-remaining': '12'}),
      );
      await expectLater(
        me(context(account: 'c2')),
        failsWith(ProviderErrorKind.forbidden),
      );
    });

    for (final (value, wait) in [
      ('Wed, 30 Dec 2026 03:35:00 GMT', const Duration(minutes: 10)),
      ('99999999', const Duration(hours: 1)),
      ('soon', const Duration(minutes: 1)),
    ]) {
      test('Retry-After "$value"', () async {
        http.next.add(Fault.status(429, headers: {'retry-after': value}));
        await expectLater(
          me(),
          failsWith(ProviderErrorKind.rateLimited, retryAfter: wait),
        );
      });
    }
  });

  group('sharing', () {
    test('the same read by two callers is sent once', () async {
      final both = await Future.wait([me(), me()]);
      expect(both.first, same(both.last));
      expect(http.requests, hasLength(1));
      await me();
      expect(http.requests, hasLength(2));
    });

    test('accounts and fresh reads never share', () async {
      await Future.wait([
        me(),
        me(context(account: 'c2')),
        me(context(fresh: true)),
      ]);
      expect(http.requests, hasLength(3));
    });

    test('one caller leaving does not disturb the other', () async {
      final gate = Completer<void>();
      http.gate = gate.future;
      final leaving = RequestScope();
      final left = me(context(within: leaving));
      final kept = me();
      final expectation = expectLater(
        left,
        failsWith(ProviderErrorKind.canceled),
      );
      await pumpEventQueue();
      leaving.cancel();
      await expectation;
      gate.complete();
      expect((await kept).status, 200);
      expect(http.requests, hasLength(1));
    });

    test('an abandoned read is not joined and not retried', () async {
      final gate = Completer<void>();
      http.gate = gate.future;
      http.next.add(const Fault.status(503));
      final old = expectLater(me(), failsWith(ProviderErrorKind.canceled));
      await pumpEventQueue();
      scope.cancel();
      await old;
      gate.complete();
      await pumpEventQueue();
      expect(http.requests, hasLength(1));
      expect((await me(context(within: RequestScope()))).status, 200);
    });

    test('an account runs a limited number of requests at once', () async {
      final gate = Completer<void>();
      http.gate = gate.future;
      final all = [
        for (final id in ['101', '102', '103'])
          transport.read(context(), ['resources', id]),
      ];
      await pumpEventQueue();
      expect(http.requests, hasLength(2));
      gate.complete();
      await Future.wait(all);
      expect(http.requests, hasLength(3));
    });
  });

  test('an unchanged response comes from memory', () async {
    http.next.addAll(const [
      Fault.status(200, headers: {'etag': '"v1"'}, body: '{"a":1}'),
      Fault.status(304),
    ]);
    await transport.read(context(), ['me'], useEtag: true);
    final again = await transport.read(context(), ['me'], useEtag: true);
    expect(again.json, {'a': 1});
    expect(http.requests.last.headers['if-none-match'], '"v1"');
    // The other account must not see it.
    await transport.read(context(account: 'c2'), ['me'], useEtag: true);
    expect(http.requests.last.headers, isNot(contains('if-none-match')));
  });

  test('a response that is too large is refused', () async {
    http.always = Fault.status(200, body: 'x' * 1001);
    await expectLater(me(), failsWith(ProviderErrorKind.invalidResponse));
  });

  group('pages', () {
    Page<int> page(List<int> items, [String? next]) =>
        Page(items: items, nextCursor: next, fetchedAt: clock.now());

    test('a later failure keeps the pages but is not complete', () async {
      final result = await collectPages<int>(
        (q) async => q.cursor == null
            ? page([1, 2], 'b')
            : throw const ProviderFailure(ProviderErrorKind.unavailable),
        idOf: (i) => i,
      );
      expect(result.items, [1, 2]);
      expect(result.isComplete, isFalse);
      expect(result.failure!.kind, ProviderErrorKind.unavailable);
    });

    test('endless cursors stop at the page limit', () async {
      var next = 0;
      final result = await collectPages<int>(
        (_) async => page([1], '${next++}'),
        idOf: (i) => i,
        maxPages: 5,
      );
      expect((result.end, next), (PagesEnd.pageLimit, 5));
      expect(result.items, [1]);
    });
  });

  test('the registry refuses the same provider twice', () {
    final fake = FakeProvider(TransportDeps(secrets: secrets, http: http));
    expect(ProviderRegistry([fake])['fake'], same(fake));
    expect(ProviderRegistry()['fake'], isNull);
    expect(() => ProviderRegistry([fake, fake]), throwsArgumentError);
  });

  group('real sockets', () {
    late HttpServer server;
    late List<String> received;

    /// Handles a request after its body has arrived.
    late Future<void> Function(HttpRequest request) handle;

    setUp(() async {
      received = [];
      server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      server.listen((request) async {
        await request.drain<void>();
        received.add('${request.method} ${request.uri}');
        await handle(request);
      });
      transport = build(_Local(server.port));
    });

    tearDown(() async {
      transport.close();
      await server.close(force: true);
    });

    Future<ActionOutcome> write() async {
      final adapter = FakeProvider(
        TransportDeps(secrets: secrets, clock: clock, http: http),
      );
      final runner = ActionRunner(
        conditions: TestConditions(adapter, clock),
        log: TestActionLog(),
        clock: clock,
      );
      final intent = await runner.prepare(
        ActionRequest(
          operation: FakeProvider.edit,
          target: const ActionTarget(
            providerId: 'fake',
            connectionId: ConnectionId('c1'),
            workspaceId: WorkspaceId('w1'),
            kind: 'project',
            remoteId: '101',
            name: 'aoyami-web',
          ),
          scope: scope,
          values: const {'note': 'changed'},
        ),
      );
      return runner.confirm(intent, _TransportPort(transport));
    }

    test('a body, status and header arrive', () async {
      handle = (request) async {
        request.response.headers.set('x-request-id', 'r1');
        request.response.write('{"ok":true}');
        await request.response.close();
      };
      final response = await me();
      expect(response.json, {'ok': true});
      expect(response.header('x-request-id'), 'r1');
    });

    test('a write whose connection breaks is sent once', () async {
      // First a normal answer, so the write uses a kept connection.
      handle = (request) async {
        if (request.method == 'GET') {
          request.response.write('{}');
          await request.response.close();
        } else {
          (await request.response.detachSocket(writeHeaders: false)).destroy();
        }
      };
      await me();
      final outcome = await write();
      expect(outcome.result, ActionResult.unknown);
      expect(received, ['GET /me', 'POST /things']);
    });

    test('a write to a closed port certainly failed', () async {
      await server.close(force: true);
      final outcome = await write();
      expect(outcome.result, ActionResult.failed);
      expect(outcome.error, ProviderErrorKind.offline);
      expect(received, isEmpty);
    });

    test('a write that hangs is unknown', () async {
      handle = (_) => Completer<void>().future;
      final outcome = await write();
      expect(outcome.result, ActionResult.unknown);
      expect(received, ['POST /things']);
    });
  });
}

class _TransportPort implements MutationPort {
  _TransportPort(this._transport);

  final ProviderTransport _transport;

  @override
  Future<ActionReceipt> execute(ApprovedIntent intent) async {
    await _transport.write(intent, 'POST', ['things'], body: intent.values);
    return const ActionReceipt();
  }
}
