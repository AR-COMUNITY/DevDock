import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';

/// In-memory server of the fake provider. The same requests always get the
/// same answers. Every instance has its own state.
class FakeCloud implements HttpClientAdapter {
  FakeCloud({List<Map<String, Object?>>? resources})
    : _resources = [
        for (final resource in resources ?? _defaults) {...resource},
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
            'id': 7,
            'name': 'Demo account',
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
        if (_find(id) == null) return missing;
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
      case ('GET', ['builds', _, 'logs']):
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
