import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';

/// Permissions of a fine-grained token.
enum FakePermission { contents, pullRequests, actions }

final class FakeRun {
  const FakeRun(
    this.id, {
    required this.sha,
    required this.startedAt,
    this.workflow = 'CI',
    this.status = 'completed',
    this.conclusion = 'success',
    this.title = 'Update',
    this.seconds = 90,
    this.headRepository,
    this.log = const ['Run tests', 'All tests passed'],
  });

  final int id;
  final String sha;
  final DateTime startedAt;
  final String workflow;
  final String status;
  final String? conclusion;
  final String title;
  final int seconds;

  /// Another repository ID when the run comes from a fork.
  final int? headRepository;
  final List<String> log;
}

final class FakePull {
  const FakePull(this.number, this.title, {this.mergedAt, this.isOpen = false});

  final int number;
  final String title;
  final DateTime? mergedAt;
  final bool isOpen;
}

final class FakeRepository {
  FakeRepository(
    this.id,
    this.owner,
    this.name, {
    required this.ownerId,
    this.isPrivate = false,
    this.isArchived = false,
    this.branch = 'main',
    this.commits = const [],
    this.pushes = const [],
    this.pulls = const [],
    this.runs = const [],
  });

  final int id;
  final int ownerId;
  String owner;
  String name;
  bool isPrivate;
  bool isArchived;
  String branch;

  /// SHA, message and time, newest first. An empty repository has none.
  List<(String, String, DateTime)> commits;

  /// ID, SHA and time, newest first.
  List<(int, String, DateTime)> pushes;
  List<FakePull> pulls;
  List<FakeRun> runs;

  String get fullName => '$owner/$name';
}

final class FakeAccount {
  FakeAccount(
    this.id,
    this.login, {
    required this.repositories,
    Set<FakePermission>? permissions,
  }) : permissions = permissions ?? {...FakePermission.values};

  final int id;
  final String login;

  /// IDs of the repositories the token can see.
  final Set<int> repositories;
  final Set<FakePermission> permissions;
}

/// Answers like the documented endpoints of GitHub, from memory.
class FakeGitHub implements HttpClientAdapter {
  FakeGitHub({required this.accounts, required this.repositories});

  static const logHost = 'fakelogs.blob.core.windows.net';

  /// By token. Remove one to revoke it.
  final Map<String, FakeAccount> accounts;
  final List<FakeRepository> repositories;

  /// Old names that still lead to a repository.
  final Map<String, int> _moved = {};

  void rename(int id, String name) {
    final repo = repositories.singleWhere((r) => r.id == id);
    _moved[repo.fullName] = id;
    repo.name = name;
  }

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final uri = options.uri;
    if (options.method != 'GET') return _error(404);
    if (uri.host == logHost) return _log(uri);
    if (options.headers['x-github-api-version'] != '2026-03-10') {
      return _error(400);
    }
    final account =
        accounts['${options.headers['authorization']}'.split(' ').last];
    if (account == null) return _error(401);
    final page = int.parse(uri.queryParameters['page'] ?? '1');
    final size = int.parse(uri.queryParameters['per_page'] ?? '30');

    ResponseBody list(List<Object?> items, {String? key}) {
      final from = (page - 1) * size;
      final body = items.skip(from).take(size).toList();
      return _json(
        options,
        key == null ? body : {'total_count': items.length, key: body},
        next: from + size < items.length
            ? uri.replace(
                queryParameters: {
                  ...uri.queryParameters,
                  'page': '${page + 1}',
                },
              )
            : null,
      );
    }

    FakeRepository? visible(int? id) => repositories
        .where((r) => r.id == id)
        .where((r) => account.repositories.contains(r.id) || !r.isPrivate)
        .firstOrNull;

    ResponseBody? denied(FakeRepository repo, FakePermission permission) =>
        repo.isPrivate && !account.permissions.contains(permission)
        ? _error(403)
        : null;

    switch (uri.pathSegments) {
      case ['user']:
        return _json(options, {'id': account.id, 'login': account.login});
      case ['user', 'repos']:
        return list([
          for (final repo in [
            ...repositories,
          ]..sort((a, b) => a.fullName.compareTo(b.fullName)))
            if (account.repositories.contains(repo.id)) _repository(repo),
        ]);
      // Where a renamed repository redirects to. Not documented for clients.
      case ['repositories', final id]:
        final repo = visible(int.parse(id));
        return repo == null ? _error(404) : _json(options, _repository(repo));
      case ['repos', final owner, final name, ...final rest]:
        final named = repositories
            .where((r) => r.fullName == '$owner/$name')
            .firstOrNull;
        final repo = visible(named?.id ?? _moved['$owner/$name']);
        if (repo == null) return _error(404);
        if (named == null) {
          return ResponseBody.fromString(
            '{"message":"Moved Permanently"}',
            301,
            headers: {
              'location': [
                uri
                    .replace(
                      pathSegments: ['repositories', '${repo.id}', ...rest],
                    )
                    .toString(),
              ],
            },
          );
        }
        switch (rest) {
          case []:
            return _json(options, _repository(repo));
          case ['commits']:
            return denied(repo, FakePermission.contents) ??
                (repo.commits.isEmpty
                    ? _error(409)
                    : list([
                        for (final (sha, message, time) in repo.commits)
                          {
                            'sha': sha,
                            'commit': {
                              'message': message,
                              'committer': {'date': time.toIso8601String()},
                            },
                          },
                      ]));
          case ['activity']:
            return denied(repo, FakePermission.contents) ??
                list([
                  for (final (id, sha, time) in repo.pushes)
                    {
                      'id': id,
                      'before': '0' * 40,
                      'after': sha,
                      'ref': 'refs/heads/${repo.branch}',
                      'timestamp': time.toIso8601String(),
                      'activity_type': 'push',
                    },
                ]);
          case ['pulls']:
            final isOpen = uri.queryParameters['state'] == 'open';
            return denied(repo, FakePermission.pullRequests) ??
                list([
                  for (final pull in repo.pulls)
                    if (pull.isOpen == isOpen)
                      {
                        'id': pull.number * 1000,
                        'number': pull.number,
                        'title': pull.title,
                        'merged_at': pull.mergedAt?.toIso8601String(),
                      },
                ]);
          case ['actions', 'runs']:
            return denied(repo, FakePermission.actions) ??
                list([
                  for (final run in repo.runs) _run(repo, run),
                ], key: 'workflow_runs');
          case ['actions', 'runs', final id, 'jobs']:
            final run = repo.runs.where((r) => '${r.id}' == id).firstOrNull;
            return denied(repo, FakePermission.actions) ??
                (run == null
                    ? _error(404)
                    : list([
                        {
                          'id': run.id * 10,
                          'name': 'test',
                          'status': run.status,
                          'conclusion': run.conclusion,
                          'started_at': run.startedAt.toIso8601String(),
                        },
                      ], key: 'jobs'));
          case ['actions', 'jobs', final id, 'logs']:
            return denied(repo, FakePermission.actions) ??
                ResponseBody.fromString(
                  '',
                  302,
                  headers: {
                    'location': [
                      'https://$logHost/${repo.id}/$id?sig=short-lived',
                    ],
                  },
                );
        }
    }
    return _error(404);
  }

  Map<String, Object?> _repository(FakeRepository repo) => {
    'id': repo.id,
    'name': repo.name,
    'full_name': repo.fullName,
    'owner': {'id': repo.ownerId, 'login': repo.owner},
    'private': repo.isPrivate,
    'archived': repo.isArchived,
    'default_branch': repo.branch,
  };

  Map<String, Object?> _run(FakeRepository repo, FakeRun run) => {
    'id': run.id,
    'name': run.workflow,
    'head_branch': repo.branch,
    'head_sha': run.sha,
    'display_title': run.title,
    'event': run.headRepository == null ? 'push' : 'pull_request',
    'status': run.status,
    'conclusion': run.status == 'completed' ? run.conclusion : null,
    'created_at': run.startedAt.toIso8601String(),
    'run_started_at': run.startedAt.toIso8601String(),
    'updated_at': run.startedAt
        .add(Duration(seconds: run.seconds))
        .toIso8601String(),
    'head_repository': {'id': run.headRepository ?? repo.id},
  };

  ResponseBody _log(Uri uri) {
    final [repo, job] = uri.pathSegments;
    final run = repositories
        .singleWhere((r) => '${r.id}' == repo)
        .runs
        .singleWhere((r) => '${r.id * 10}' == job);
    return ResponseBody.fromString(
      [
        for (final (index, line) in run.log.indexed)
          '${run.startedAt.add(Duration(seconds: index)).toIso8601String()} '
              '$line\n',
      ].join(),
      200,
      headers: const {
        'content-type': ['text/plain'],
      },
    );
  }

  static ResponseBody _json(RequestOptions request, Object? body, {Uri? next}) {
    final text = jsonEncode(body);
    final etag = 'W/"${text.hashCode}"';
    final isKnown = request.headers['if-none-match'] == etag;
    return ResponseBody.fromString(
      isKnown ? '' : text,
      isKnown ? 304 : 200,
      headers: {
        'content-type': const ['application/json'],
        'etag': [etag],
        if (next != null) 'link': ['<$next>; rel="next", <$next>; rel="last"'],
      },
    );
  }

  static ResponseBody _error(int status) => ResponseBody.fromString(
    '{"message":"Error"}',
    status,
    headers: const {
      'x-ratelimit-remaining': ['4999'],
    },
  );
}
