import 'dart:convert';
import 'dart:typed_data';

import 'package:devdock_core/demo.dart';
import 'package:devdock_core/devdock_core.dart';
import 'package:dio/dio.dart';

/// In-memory server of the fake provider. The same requests always get the
/// same answers. Every instance has its own state.
class FakeCloud implements HttpClientAdapter {
  FakeCloud({List<Map<String, Object?>>? resources})
    : _resources = [
        for (final resource in resources ?? _defaults) {...resource},
      ];

  /// The server of one demo account at [provider].
  factory FakeCloud.demo(DemoData data, String provider, String account) {
    final cloud = FakeCloud(
      resources: [
        for (final resource in data.resourcesOf(provider, account))
          _demoResource(resource),
      ],
    );
    return cloud
      .._now = data.now
      .._account = {'id': account, 'name': DemoData.accounts[account]};
  }

  static Map<String, Object?> _demoResource(DemoResource resource) => {
    'id': resource.id,
    'kind': resource.kind,
    'name': resource.name,
    'state': 'READY',
    'fields': <String, Object?>{},
    'responseMs': resource.responseMs,
    'variables': [...resource.variables],
    'required': resource.requiredVariables,
    'records': [
      for (final (index, record) in resource.records.indexed)
        <String, Object?>{
          'id': 'rec-${index + 1}',
          'type': record.type,
          'name': record.name,
          'content': record.content,
          'proxied': record.proxied,
          'ttl': 1,
        },
    ],
    'builds': [
      for (final build in resource.builds)
        {
          'id': build.id,
          'environment': build.environment.name,
          'state': _states[build.status],
          'live': build.isLive,
          'ref': build.ref,
          'sha': build.sha,
          'message': build.message,
          'startedAt': build.startedAt.toIso8601String(),
          'durationMs': build.duration?.inMilliseconds,
          'logs': _logs(build.logs),
        },
    ],
  };

  static const _states = {
    RemoteStatus.ready: 'READY',
    RemoteStatus.building: 'BUILDING',
    RemoteStatus.failed: 'ERROR',
    RemoteStatus.canceled: 'CANCELED',
  };

  static List<Map<String, Object?>> _logs(List<DemoLogLine> lines) => [
    for (final line in lines)
      {'time': line.time.toIso8601String(), 'text': line.text},
  ];

  static const _defaults = <Map<String, Object?>>[
    {
      'id': 101,
      'kind': 'project',
      'name': 'aoyami-web',
      'state': 'READY',
      'fields': {'region': 'sin1', 'note': 'first'},
    },
    {
      'id': 102,
      'kind': 'project',
      'name': 'ar-api',
      'state': 'BUILDING',
      'fields': {'region': 'fra1', 'note': 'second'},
    },
    {
      'id': 103,
      'kind': 'project',
      'name': 'youra-app',
      'state': 'ERROR',
      'fields': {'region': 'sin1', 'note': 'third'},
    },
  ];

  final List<Map<String, Object?>> _resources;

  DateTime _now = DateTime.utc(2026, 12, 30, 3, 25);
  Map<String, Object?> _account = const {'id': 7, 'name': 'Demo account'};
  int _created = 0;

  /// What the token may do, as the server reports it.
  Set<String> permissions = {'read', 'write'};

  Map<String, Object?>? _find(String id) =>
      _resources.where((r) => '${r['id']}' == id).firstOrNull;

  /// A change made by somebody else.
  void edit(String id, String field, String value) => (_find(id)!)['fields'] = {
    ..._find(id)!['fields']! as Map<String, Object?>,
    field: value,
  };

  String? fieldOf(String id, String field) =>
      (_find(id)?['fields'] as Map<String, Object?>?)?[field] as String?;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final body = requestStream == null
        ? null
        : jsonDecode(await utf8.decodeStream(requestStream));
    final (status, answer) = _answer(options.method, options.uri, body);
    return ResponseBody.fromString(
      jsonEncode(answer),
      status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  (int, Object?) _answer(String method, Uri uri, Object? body) {
    const missing = (404, {'error': 'not found'});
    switch ((method, uri.pathSegments)) {
      case ('GET', ['me']):
        return (
          200,
          {
            ..._account,
            'permissions': [...permissions],
            'teams': [
              {'id': 'team-1', 'name': 'AR Projects'},
            ],
          },
        );
      case ('GET', ['resources']):
        return (200, _page(_resources, uri));
      case ('GET', ['resources', final id]):
        final resource = _find(id);
        return resource == null ? missing : (200, resource);
      case ('PATCH', ['resources', final id]):
        final resource = _find(id);
        if (resource == null) return missing;
        if (!permissions.contains('write')) {
          return (403, {'error': 'forbidden'});
        }
        final changes = (body! as Map<String, Object?>).cast<String, String>();
        changes.forEach((field, value) => edit(id, field, value));
        return (200, _find(id));
      case ('GET', ['resources', final id, 'builds']):
        final resource = _find(id);
        if (resource == null) return missing;
        if (resource['builds'] case final List<Map<String, Object?>> builds) {
          return (200, _page(_advance(resource, builds), uri));
        }
        return (
          200,
          _page([
            {
              'id': '$id-b2',
              'state': 'ERROR',
              'live': false,
              'ref': 'main',
              'sha': '7fe91da',
              'startedAt': '2026-12-30T03:20:00Z',
              'durationMs': 41000,
            },
            {
              'id': '$id-b1',
              'state': 'READY',
              'live': true,
              'ref': 'main',
              'sha': '2bd9e81',
              'startedAt': '2026-12-30T01:10:00Z',
              'durationMs': 63000,
            },
          ], uri),
        );
      case ('GET', ['resources', final id, 'builds', final build]):
        final found = _child(id, 'builds', build);
        return found == null ? missing : (200, found);
      case ('POST', ['resources', final id, 'builds', final build, 'redeploy']):
        final source = _child(id, 'builds', build);
        if (source == null) return missing;
        return _write(() {
          _children(id, 'builds')!.insert(0, {
            ...source,
            'id': '$build-r${++_created}',
            'state': 'BUILDING',
            'live': false,
            'startedAt': _now.toIso8601String(),
            'durationMs': null,
            'logs': _logs(demoLog(RemoteStatus.building, _now, null)),
            'polls': 0,
          });
          return const {};
        });
      case ('GET', ['resources', final id, 'variables']):
        final names = _find(id)?['variables'];
        return names == null ? missing : (200, {'names': names});
      case ('PATCH', ['resources', final id, 'variables']):
        final resource = _find(id);
        if (resource == null) return missing;
        // Keeps the names only. The values are dropped right here.
        return _write(() {
          resource['variables'] = {
            ...(resource['variables']! as List<Object?>),
            ...(body! as Map<String, Object?>).keys,
          }.toList();
          return const {};
        });
      case ('GET', ['resources', final id, 'records']):
        final records = _children(id, 'records');
        return records == null ? missing : (200, _page(records, uri));
      case ('GET', ['resources', final id, 'records', final record]):
        final found = _child(id, 'records', record);
        return found == null ? missing : (200, found);
      case ('POST', ['resources', final id, 'records']):
        final records = _children(id, 'records');
        if (records == null) return missing;
        return _write(() {
          final created = <String, Object?>{
            ...(body! as Map<String, Object?>),
            'id': 'rec-new-${++_created}',
          };
          records.add(created);
          return created;
        });
      case ('PATCH', ['resources', final id, 'records', final record]):
        final found = _child(id, 'records', record);
        if (found == null) return missing;
        return _write(() => found..addAll(body! as Map<String, Object?>));
      case ('DELETE', ['resources', final id, 'records', final record]):
        final found = _child(id, 'records', record);
        if (found == null) return missing;
        return _write(() {
          _children(id, 'records')!.remove(found);
          return const {};
        });
      case ('GET', ['resources', final id, 'response-times']):
        final current = _find(id)?['responseMs'] as int?;
        if (current == null) return missing;
        final hours = int.parse(uri.queryParameters['hours']!);
        return (200, {'points': _responseTimes(current, hours)});
      case ('GET', ['builds', final id, 'logs']):
        for (final resource in _resources) {
          final build = _child('${resource['id']}', 'builds', id);
          if (build != null) return (200, {'lines': build['logs']});
        }
        return (
          200,
          {
            'lines': [
              {'time': '2026-12-30T03:20:01Z', 'text': 'Installing packages'},
              {'time': '2026-12-30T03:20:40Z', 'text': 'Build finished'},
            ],
          },
        );
    }
    return missing;
  }

  (int, Object?) _write(Object? Function() change) =>
      permissions.contains('write')
      ? (200, change())
      : (403, {'error': 'forbidden'});

  List<Map<String, Object?>>? _children(String id, String list) =>
      _find(id)?[list] as List<Map<String, Object?>>?;

  Map<String, Object?>? _child(String id, String list, String child) =>
      _children(id, list)?.where((c) => c['id'] == child).firstOrNull;

  /// A new build is seen as building once, and finished after that.
  List<Map<String, Object?>> _advance(
    Map<String, Object?> resource,
    List<Map<String, Object?>> builds,
  ) {
    for (final build in builds) {
      final polls = build['polls'] as int?;
      if (polls == null || build['state'] != 'BUILDING') continue;
      build['polls'] = polls + 1;
      if (polls == 0) continue;
      final variables = resource['variables']! as List<Object?>;
      final missing = (resource['required']! as List<String>)
          .where((name) => !variables.contains(name))
          .firstOrNull;
      final status = missing == null ? RemoteStatus.ready : RemoteStatus.failed;
      const duration = Duration(seconds: 31);
      if (missing == null) {
        for (final other in builds) {
          if (other['environment'] == build['environment']) {
            other['live'] = false;
          }
        }
      }
      build.addAll({
        'state': _states[status],
        'live': missing == null,
        'durationMs': duration.inMilliseconds,
        'logs': _logs(
          demoLog(
            status,
            _now,
            duration,
            lines: missing == null
                ? null
                : [
                    'Starting build',
                    'Installing dependencies',
                    'Error: $missing is required',
                    'Exited with code 1',
                  ],
          ),
        ),
      });
    }
    return builds;
  }

  /// A calm line with one bump, ending at [current].
  List<Map<String, Object?>> _responseTimes(int current, int hours) {
    const count = 49;
    const wave = [0, 3, 1, 5, 2, -2, 1, -4, -1, 4, 6, 2, -3];
    return [
      for (var i = 0; i < count; i++)
        {
          'time': _now
              .subtract(
                Duration(minutes: hours * 60 * (count - 1 - i) ~/ (count - 1)),
              )
              .toIso8601String(),
          'ms': i == count - 1
              ? current
              : current -
                    6 +
                    wave[(i + hours) % wave.length] +
                    (i == 31
                        ? 26
                        : i == 30 || i == 32
                        ? 12
                        : 0),
        },
    ];
  }

  Map<String, Object?> _page(List<Map<String, Object?>> all, Uri uri) {
    final start = int.tryParse(uri.queryParameters['cursor'] ?? '') ?? 0;
    final limit = int.tryParse(uri.queryParameters['limit'] ?? '') ?? 50;
    final end = start + limit;
    return {
      'items': all.skip(start).take(limit).toList(),
      'next': end < all.length ? '$end' : null,
    };
  }

  @override
  void close({bool force = false}) {}
}
