import 'package:devdock_core/devdock_core.dart';
import 'package:devdock_provider_github/src/job_log.dart';
import 'package:devdock_provider_sdk/devdock_provider_sdk.dart';
import 'package:devdock_provider_sdk/transport.dart';

/// Endpoints, permissions and limits are described in
/// `docs/providers/github.md`.
class GitHubProvider
    implements ProviderAdapter, DeploymentReader, RepositoryReader {
  GitHubProvider(TransportDeps deps)
    : _clock = deps.clock,
      _transport = ProviderTransport(
        deps,
        providerId: id,
        origin: origin,
        headers: const {
          'accept': 'application/vnd.github+json',
          'x-github-api-version': '2026-03-10',
        },
      );

  static const id = 'github';
  static final origin = Uri.parse('https://api.github.com');

  /// Opens the form for a new token with the permissions this adapter uses.
  static final newTokenPage = Uri.https(
    'github.com',
    '/settings/personal-access-tokens/new',
    {
      'name': 'DevDock',
      'description': 'Read-only access for DevDock',
      'contents': 'read',
      'actions': 'read',
      'pull_requests': 'read',
    },
  );

  static const _kind = 'repository';

  /// Where GitHub keeps log files.
  static const _logHosts = [
    'actions.githubusercontent.com',
    'blob.core.windows.net',
  ];
  static const _maxLogs = 3;

  final ProviderTransport _transport;
  final Clock _clock;

  @override
  String get providerId => id;

  @override
  Future<AccountInfo> identify(RequestContext context) async {
    final user = Json((await _transport.read(context, ['user'])).json);
    final id = user.id('id');
    return AccountInfo(externalAccountId: id, name: user.text('login') ?? id);
  }

  /// GitHub does not tell what a fine-grained token may do, so a missing
  /// permission only shows when something is read.
  @override
  Future<Capabilities> capabilities(RequestContext context) async {
    context.scope.ensureActive();
    return const Capabilities({
      Capability.readResources,
      Capability.readDeployments,
      Capability.readLogs,
    });
  }

  /// Personal and organization repositories that the token can see. With a
  /// scope only those of that owner, so a page can be shorter than asked for.
  @override
  Future<Page<RemoteResource>> discover(
    RequestContext context,
    PageQuery query,
  ) async {
    final page = await _page(
      context,
      ['user', 'repos'],
      query,
      // By name, because this order does not change between two pages.
      parameters: {'sort': 'full_name'},
    );
    final scope = context.scopeId;
    return Page(
      items: [
        for (final repo in page.items.map(_resource))
          if (scope.isEmpty || repo.ownerId == scope) repo,
      ],
      nextCursor: page.nextCursor,
      fetchedAt: page.fetchedAt,
    );
  }

  @override
  Future<ResourceSnapshot> refresh(
    RequestContext context,
    ResourceRef target,
  ) async {
    final repo = await _repository(context, target);
    return ResourceSnapshot(
      resource: _resource(repo),
      // Being able to read it is all this says.
      status: RemoteStatus.ready,
      fields: {
        'branch': ?repo.text('default_branch'),
        'private': '${repo.flag('private') ?? true}',
        'archived': '${repo.flag('archived') ?? false}',
      },
      fetchedAt: _clock.now(),
    );
  }

  @override
  Future<RepositoryOverview> repository(
    RequestContext context,
    ResourceRef target,
  ) async {
    final repo = await _repository(context, target);
    final root = _pathOf(repo);
    final branch = repo.id('default_branch');
    final denied = <RepositoryPart>{};
    var isEmpty = false;

    Future<List<Json>> part(
      RepositoryPart part,
      List<String> path,
      Map<String, String> parameters,
    ) async {
      try {
        final page = await _page(
          context,
          [...root, ...path],
          const PageQuery(limit: 30),
          parameters: parameters,
        );
        return page.items;
      } on ProviderFailure catch (e) {
        switch (e.kind) {
          // For a private repository a 404 can also mean "not allowed", and
          // the repository itself was just read.
          case ProviderErrorKind.forbidden || ProviderErrorKind.notFound:
            denied.add(part);
          case ProviderErrorKind.conflict when part == RepositoryPart.commits:
            isEmpty = true;
          default:
            rethrow;
        }
        return const [];
      }
    }

    final [commits, pushes, open, closed] = await Future.wait([
      part(RepositoryPart.commits, ['commits'], {'sha': branch}),
      part(RepositoryPart.commits, ['activity'], {'ref': branch}),
      part(RepositoryPart.pullRequests, ['pulls'], {'state': 'open'}),
      part(
        RepositoryPart.pullRequests,
        ['pulls'],
        {'state': 'closed', 'sort': 'updated', 'direction': 'desc'},
      ),
    ]);
    final events = <RepositoryEvent>[
      for (final push in pushes)
        if (const {'push', 'force_push'}.contains(push.text('activity_type')))
          if (push.time('timestamp') case final time?)
            PushEvent(
              'push/${push.id('id')}',
              time,
              branch: branch,
              sha: _short(push.id('after')),
            ),
      for (final pull in closed)
        if (_pullRequest(pull)
            case PullRequest(:final number, :final mergedAt?) && final request)
          MergeEvent('merge/$number', mergedAt, pullRequest: request),
    ]..sort((a, b) => b.time.compareTo(a.time));
    return RepositoryOverview(
      resource: _resource(repo),
      defaultBranch: branch,
      // When in doubt it is treated as private.
      isPrivate: repo.flag('private') ?? true,
      isArchived: repo.flag('archived') ?? false,
      isEmpty: isEmpty,
      head: commits.isEmpty ? null : _commit(commits.first),
      openPullRequests: [for (final pull in open) _pullRequest(pull)],
      events: events,
      denied: denied,
      fetchedAt: _clock.now(),
    );
  }

  /// Workflow runs on the default branch. A successful one is only
  /// [RemoteStatus.passed]: GitHub does not know what visitors see.
  @override
  Future<Page<Build>> history(
    RequestContext context,
    ResourceRef target,
    PageQuery query,
  ) async {
    final repo = await _repository(context, target);
    final page = await _page(
      context,
      [..._pathOf(repo), 'actions', 'runs'],
      query,
      list: 'workflow_runs',
      parameters: {
        'branch': repo.id('default_branch'),
        'exclude_pull_requests': 'true',
      },
    );
    return Page(
      items: [
        for (final run in page.items)
          if (!_isFromFork(run, repo.id('id'))) _build(run),
      ],
      nextCursor: page.nextCursor,
      fetchedAt: page.fetchedAt,
    );
  }

  /// A fork can have a branch with the same name.
  static bool _isFromFork(Json run, String repository) =>
      switch (run['head_repository']) {
        final Map<String, Object?> head => Json(head).id('id') != repository,
        _ => false,
      };

  static Build _build(Json run) {
    final started = run.time('run_started_at') ?? run.time('created_at');
    final isDone = run.text('status') == 'completed';
    final ended = isDone ? run.time('updated_at') : null;
    return Build(
      remoteId: run.id('id'),
      status: _status(run),
      name: run.text('name') ?? 'Actions',
      ref: run.text('head_branch'),
      sha: _short(run.id('head_sha')),
      startedAt: started,
      duration: started == null || ended == null || ended.isBefore(started)
          ? null
          : ended.difference(started),
      message: _firstLine(run.text('display_title')),
    );
  }

  static RemoteStatus _status(Json run) => switch (run.text('status')) {
    'queued' ||
    'in_progress' ||
    'requested' ||
    'waiting' ||
    'pending' => RemoteStatus.building,
    'completed' => switch (run.text('conclusion')) {
      'success' || 'neutral' => RemoteStatus.passed,
      'failure' || 'timed_out' || 'startup_failure' => RemoteStatus.failed,
      'cancelled' || 'skipped' => RemoteStatus.canceled,
      _ => RemoteStatus.unknown,
    },
    _ => RemoteStatus.unknown,
  };

  /// The failed jobs, or all jobs when none failed.
  @override
  Stream<LogChunk> logs(RequestContext context, BuildRef build) async* {
    final repo = await _repository(context, build.resource);
    final page = await _page(
      context,
      [..._pathOf(repo), 'actions', 'runs', build.remoteId, 'jobs'],
      const PageQuery(limit: 100),
      list: 'jobs',
      parameters: {'filter': 'latest'},
    );
    final done = [
      for (final job in page.items)
        if (job.text('status') == 'completed' &&
            job.text('conclusion') != 'skipped')
          job,
    ];
    final failed = [
      for (final job in done)
        if (const {'failure', 'timed_out'}.contains(job.text('conclusion')))
          job,
    ];
    final jobs = failed.isEmpty ? done : failed;
    for (final job in jobs.take(_maxLogs)) {
      yield LogChunk(
        'Job: ${job.text('name') ?? job.id('id')}',
        time: job.time('started_at'),
      );
      final log = await _transport.readLinked(context, [
        ..._pathOf(repo),
        'actions',
        'jobs',
        job.id('id'),
        'logs',
      ], hosts: _logHosts);
      yield* Stream.fromIterable(
        parseJobLog(log.text, isTruncated: log.isTruncated),
      );
    }
    if (jobs.length > _maxLogs) {
      yield LogChunk('${jobs.length - _maxLogs} more jobs are not shown.');
    }
  }

  /// GitHub documents no way to read a repository by its ID. The last known
  /// name is tried first; after a rename GitHub redirects it. When the name now
  /// belongs to another repository, the ID is looked up in the whole list.
  Future<Json> _repository(RequestContext context, ResourceRef target) async {
    final name = target.name?.split('/');
    if (name != null && name.length == 2) {
      final repo = await _read(context, ['repos', ...name]);
      if (repo.id('id') == target.remoteId) return repo;
    }
    final all = await collectPages(
      (query) => _page(
        context,
        ['user', 'repos'],
        query,
        parameters: {'sort': 'full_name'},
      ),
      idOf: (repo) => repo.id('id'),
      limit: 100,
    );
    for (final repo in all.items) {
      if (repo.id('id') == target.remoteId) return repo;
    }
    throw all.failure ?? const ProviderFailure(ProviderErrorKind.notFound);
  }

  Future<Json> _read(RequestContext context, List<String> path) async =>
      Json((await _transport.read(context, path, useEtag: true)).json);

  static List<String> _pathOf(Json repo) {
    final parts = repo.id('full_name').split('/');
    return parts.length == 2
        ? ['repos', ...parts]
        : throw const ProviderFailure(ProviderErrorKind.invalidResponse);
  }

  Future<Page<Json>> _page(
    RequestContext context,
    List<String> path,
    PageQuery query, {
    Map<String, String> parameters = const {},
    String? list,
  }) async {
    final response = await _transport.read(
      context,
      path,
      query: {
        ...parameters,
        'per_page': '${query.limit.clamp(1, 100)}',
        'page': ?query.cursor,
      },
      useEtag: true,
    );
    final json = response.json;
    return Page(
      items: Json.listOf(list == null ? json : Json(json)[list]),
      nextCursor: _nextPage(response.header('link')),
      fetchedAt: _clock.now(),
    );
  }

  /// The page number behind `rel="next"`. Only the number is used, so the
  /// header cannot lead anywhere else.
  static String? _nextPage(String? link) {
    final next = _next.firstMatch(link ?? '')?[1];
    final page = Uri.tryParse(next ?? '')?.queryParameters['page'];
    return page != null && int.tryParse(page) != null ? page : null;
  }

  static final _next = RegExp(r'<([^>]*)>\s*;[^,]*\brel="next"');

  static RemoteResource _resource(Json repo) {
    final owner = repo['owner'];
    final json = owner is Map<String, Object?> ? Json(owner) : null;
    return RemoteResource(
      kind: _kind,
      remoteId: repo.id('id'),
      safeName: repo.id('full_name'),
      ownerId: json?.id('id'),
      ownerName: json?.text('login'),
    );
  }

  static Commit _commit(Json json) {
    final details = json['commit'];
    final commit = details is Map<String, Object?> ? Json(details) : null;
    final committer = commit?['committer'];
    return Commit(
      sha: _short(json.id('sha')),
      message: _firstLine(commit?.text('message')),
      time: committer is Map<String, Object?>
          ? Json(committer).time('date')
          : null,
    );
  }

  static PullRequest _pullRequest(Json json) => PullRequest(
    number:
        json.integer('number') ??
        (throw const ProviderFailure(ProviderErrorKind.invalidResponse)),
    title: _firstLine(json.text('title')) ?? '',
    mergedAt: json.time('merged_at'),
  );

  static String _short(String sha) =>
      sha.length > 7 ? sha.substring(0, 7) : sha;

  static String? _firstLine(String? text) => text?.split('\n').first.trim();
}
