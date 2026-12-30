import 'dart:convert';

import 'package:devdock_core/src/entities.dart';

final class DemoLogLine {
  const DemoLogLine(this.time, this.text);

  final DateTime time;
  final String text;
}

final class DemoBuild {
  const DemoBuild({
    required this.id,
    required this.environment,
    required this.status,
    required this.isLive,
    required this.sha,
    required this.ref,
    required this.startedAt,
    required this.logs,
    this.message,
    this.duration,
  });

  final String id;
  final EnvironmentKind environment;
  final RemoteStatus status;
  final bool isLive;
  final String sha;
  final String ref;
  final DateTime startedAt;
  final List<DemoLogLine> logs;
  final String? message;
  final Duration? duration;
}

final class DemoRecord {
  const DemoRecord(this.type, this.name, this.content, {this.proxied = false});

  final String type;
  final String name;
  final String content;
  final bool proxied;
}

final class DemoResource {
  const DemoResource({
    required this.provider,
    required this.kind,
    required this.id,
    required this.name,
    this.builds = const [],
    this.records = const [],
    this.variables = const [],
    this.requiredVariables = const [],
    this.responseMs,
  });

  final String provider;
  final String kind;

  /// ID at the fake provider.
  final String id;
  final String name;
  final List<DemoBuild> builds;
  final List<DemoRecord> records;
  final List<String> variables;

  /// A build fails while one of these is missing.
  final List<String> requiredVariables;
  final int? responseMs;
}

final class DemoLink {
  const DemoLink(
    this.resource,
    this.role, {
    this.environments = const {EnvironmentKind.production},
  });

  final DemoResource resource;
  final String role;
  final Set<EnvironmentKind> environments;
}

final class DemoProject {
  const DemoProject({
    required this.id,
    required this.name,
    required this.icon,
    required this.color,
    this.domain,
    this.isPinned = false,
    this.links = const [],
  });

  final String id;
  final String name;
  final String icon;
  final int color;
  final String? domain;
  final bool isPinned;
  final List<DemoLink> links;
}

final class DemoWorkspace {
  const DemoWorkspace(this.name, this.projects);

  final String name;
  final List<DemoProject> projects;
}

final class DemoEvent {
  const DemoEvent({
    required this.title,
    required this.subtitle,
    required this.time,
    required this.project,
    required this.resource,
    this.isAlert = false,
  });

  final String title;
  final String subtitle;
  final DateTime time;
  final DemoProject project;
  final DemoResource resource;
  final bool isAlert;
}

/// Everything in the demo, built from `fixtures/demo.json`. What the fixture
/// leaves open is filled in by fixed rules, so every run looks the same.
class DemoData {
  DemoData(String fixture)
    : this._(jsonDecode(fixture) as Map<String, Object?>);

  DemoData._(this._json)
    : now = DateTime.parse(_json['clock']! as String).toUtc(),
      utcOffset = _offset(_json['clock']! as String) {
    final projects = [
      for (final project in (_json['projects']! as List<Object?>))
        _project(project! as Map<String, Object?>),
    ];
    workspaces = [
      DemoWorkspace(_json['workspace']! as String, projects),
      for (final MapEntry(:key, :value)
          in (_json['otherWorkspaces']! as Map<String, Object?>).entries)
        DemoWorkspace(key, [
          for (final name in (value! as List<Object?>).cast<String>())
            DemoProject(
              id: name.toLowerCase().replaceAll(' ', '-'),
              name: name,
              icon: name[0],
              color: 0xFFB4B4B8,
            ),
        ]),
    ];
  }

  /// The demo offers the same two accounts for every provider.
  static const accounts = {'main': 'ar-projects', 'client': 'client-team'};

  static const environmentNames = {
    EnvironmentKind.production: 'Production',
    EnvironmentKind.preview: 'Preview',
    EnvironmentKind.staging: 'Staging',
    EnvironmentKind.development: 'Development',
  };

  /// Several projects share this server.
  static const server = DemoResource(
    provider: 'ssh',
    kind: 'server',
    id: 'srv-01',
    name: 'vps-01',
  );

  final Map<String, Object?> _json;
  final DateTime now;

  /// Of the fixture clock, so times look the same in every time zone.
  final Duration utcOffset;
  late final List<DemoWorkspace> workspaces;

  Iterable<DemoResource> get _linked => {
    for (final workspace in workspaces)
      for (final project in workspace.projects)
        for (final link in project.links) link.resource,
  };

  /// What [account] can see at [provider]. The two accounts hold resources
  /// with equal names and different IDs.
  List<DemoResource> resourcesOf(String provider, String account) =>
      account == 'main'
      ? [
          for (final resource in _linked)
            if (resource.provider == provider) resource,
          ..._extra(provider, 'main', const ['docs-site', 'status-page']),
        ]
      : _extra(provider, 'client', const ['aoyami', 'luxe-ft', 'miko-store']);

  List<DemoEvent> get events {
    final aoyami = workspaces.first.projects.first;
    DemoResource of(String role) =>
        aoyami.links.firstWhere((link) => link.role == role).resource;
    DemoEvent event(
      String title,
      String role,
      DateTime time, {
      String? subtitle,
      bool isAlert = false,
    }) {
      final resource = of(role);
      return DemoEvent(
        title: title,
        subtitle:
            '${providerNames[resource.provider]} • '
            '${subtitle ?? resource.name}',
        time: time,
        project: aoyami,
        resource: resource,
        isAlert: isAlert,
      );
    }

    return [
      event('Push to main', 'source', _ago(minutes: 3)),
      event('Database backup completed', 'database', _ago(hours: 1)),
      event(
        'TLS certificate expiring soon',
        'dns',
        _ago(hours: 3),
        isAlert: true,
      ),
      event('DNS record updated', 'dns', _ago(hours: 4)),
      event('Deployment succeeded', 'hosting', _ago(hours: 20, minutes: 11)),
      event(
        'Pull request merged',
        'source',
        _ago(hours: 23, minutes: 18),
        subtitle: '${of('source').name} #128',
      ),
    ];
  }

  static const providerNames = {
    'vercel': 'Vercel',
    'cloudflare': 'Cloudflare',
    'supabase': 'Supabase',
    'github': 'GitHub',
    'ssh': 'SSH',
  };

  DateTime _ago({int hours = 0, int minutes = 0}) =>
      now.subtract(Duration(hours: hours, minutes: minutes));

  static Duration _offset(String clock) {
    final match = RegExp(r'([+-])(\d\d):(\d\d)$').firstMatch(clock);
    if (match == null) return Duration.zero;
    final offset = Duration(
      hours: int.parse(match[2]!),
      minutes: int.parse(match[3]!),
    );
    return match[1] == '-' ? -offset : offset;
  }

  static List<DemoResource> _extra(
    String provider,
    String account,
    List<String> names,
  ) => switch (provider) {
    'ssh' => const [],
    _ => [
      for (final name in names)
        DemoResource(
          provider: provider,
          kind: switch (provider) {
            'github' => 'repository',
            'supabase' => 'database',
            'cloudflare' => 'zone',
            _ => 'project',
          },
          id: '$provider-$account-$name',
          name: provider == 'cloudflare' ? '$name.example' : name,
          records: provider == 'cloudflare'
              ? const [DemoRecord('A', '@', '192.0.2.30', proxied: true)]
              : const [],
        ),
    ],
  };

  DemoProject _project(Map<String, Object?> json) {
    final key = json['id']! as String;
    final details = _json[key] as Map<String, Object?>? ?? const {};
    final host = (json['provider']! as String).toLowerCase();
    final builds = _builds(key, json, details);
    // Without a separate host, the builds run in the repository.
    final hosted = host != 'github';
    final repository = DemoResource(
      provider: 'github',
      kind: 'repository',
      id: 'repo-$key',
      name: json['repository']! as String,
      builds: hosted ? const [] : builds,
    );
    final domain = json['domain']! as String;
    final linked = {
      for (final name in (details['resources'] as List<Object?>? ?? const []))
        (name! as String).toLowerCase(),
      // Not in the fixture, but shown in the references.
      if (key == 'youra') ...{'cloudflare', 'supabase'},
      if (key == 'ar-api') ...{'supabase', 'vps'},
    };
    const deployed = {
      EnvironmentKind.production,
      EnvironmentKind.preview,
      EnvironmentKind.staging,
    };
    return DemoProject(
      id: key,
      name: json['name']! as String,
      icon: json['icon']! as String,
      color:
          0xFF000000 |
          int.parse((json['color']! as String).substring(1), radix: 16),
      domain: domain,
      isPinned: key == 'aoyami' || key == 'ar-api',
      links: [
        if (hosted)
          DemoLink(
            DemoResource(
              provider: host,
              kind: 'project',
              id: 'prj-$key',
              name: '$key-web',
              builds: builds,
              variables: const ['DATABASE_URL', 'SITE_URL'],
              requiredVariables: key == 'youra' ? const ['API_URL'] : const [],
              responseMs: details['responseMs'] as int? ?? 90 + _hash(key) % 80,
            ),
            'hosting',
            environments: deployed,
          ),
        if (linked.contains('cloudflare') || host == 'cloudflare')
          DemoLink(
            DemoResource(
              provider: 'cloudflare',
              kind: 'zone',
              id: 'zone-$key',
              name: domain,
              records: [
                for (final record
                    in (details['dns'] as List<Object?>? ??
                        [
                          ['A', '@', '192.0.2.10', true],
                          ['CNAME', 'www', domain, true],
                        ]))
                  if (record case [
                    final String type,
                    final String name,
                    final String content,
                    final bool proxied,
                  ])
                    DemoRecord(type, name, content, proxied: proxied),
              ],
            ),
            'dns',
          ),
        if (linked.contains('supabase'))
          DemoLink(
            DemoResource(
              provider: 'supabase',
              kind: 'database',
              id: 'db-$key',
              name: '$key-db',
            ),
            'database',
          ),
        DemoLink(repository, 'source', environments: deployed),
        if (linked.contains('vps')) const DemoLink(server, 'server'),
      ],
    );
  }

  List<DemoBuild> _builds(
    String key,
    Map<String, Object?> json,
    Map<String, Object?> details,
  ) {
    final history = (details['history'] as List<Object?>?)
        ?.cast<List<Object?>>();
    final live = details['live'] as String?;
    final production = [
      if (history != null)
        for (final (index, [sha, state, minutes]) in history.indexed)
          _build(
            key,
            index,
            sha: sha! as String,
            status: RemoteStatus.values.byName(
              (state! as String).toLowerCase(),
            ),
            minutes: minutes! as int,
            isLive: sha == live,
            message: index == 0 ? json['message'] as String? : null,
            seconds: index == 0 ? details['durationSeconds'] as int? : null,
            logs: index == 0
                ? (details['logs'] as List<Object?>?)?.cast<String>()
                : null,
          )
      else
        for (var index = 0; index < 12; index++)
          _build(
            key,
            index,
            sha: index == 0 ? live : null,
            status: index == 0
                ? RemoteStatus.values.byName(
                    (json['latestStatus']! as String).toLowerCase(),
                  )
                : RemoteStatus.ready,
            // The latest from the fixture, then about two per day.
            minutes: index == 0
                ? json['minutesAgo']! as int
                : index * 11 * 60 + _hash('$key-$index') % 240,
            isLive: index == (json['latestStatus'] == 'Building' ? 1 : 0),
            message: index == 0 ? json['message'] as String? : null,
            seconds: index == 0 ? details['durationSeconds'] as int? : null,
          ),
    ];
    return [
      ...production,
      for (final (index, (environment, ref, days)) in const [
        (EnvironmentKind.preview, 'feat/search', 2),
        (EnvironmentKind.preview, 'fix/header', 3),
        (EnvironmentKind.staging, 'develop', 2),
      ].indexed)
        _build(
          key,
          20 + index,
          environment: environment,
          ref: ref,
          status: RemoteStatus.ready,
          minutes: days * 24 * 60 + _hash('$key-$ref') % 600,
          isLive: index != 1,
        ),
    ];
  }

  DemoBuild _build(
    String key,
    int index, {
    required RemoteStatus status,
    required int minutes,
    required bool isLive,
    EnvironmentKind environment = EnvironmentKind.production,
    String ref = 'main',
    String? sha,
    String? message,
    int? seconds,
    List<String>? logs,
  }) {
    final start = _ago(minutes: minutes);
    final duration = status == RemoteStatus.building
        ? null
        : Duration(
            seconds:
                seconds ??
                (status == RemoteStatus.canceled
                    ? 12
                    // One slower build, so the trend is not flat.
                    : 38 + _hash('$key/$index') % 7 + (index == 3 ? 11 : 0)),
          );
    return DemoBuild(
      id: '$key-$index',
      environment: environment,
      status: status,
      isLive: isLive,
      sha:
          sha ??
          _hash('$key#$index')
              .toRadixString(16)
              .padLeft(7, '0')
              .substring(0, 7),
      ref: ref,
      message: message,
      startedAt: start,
      duration: duration,
      logs: demoLog(status, start, duration, lines: logs),
    );
  }
}

/// The log of a build with [status], spread over its duration.
List<DemoLogLine> demoLog(
  RemoteStatus status,
  DateTime start,
  Duration? duration, {
  List<String>? lines,
}) {
  final text =
      lines ??
      switch (status) {
        RemoteStatus.ready => [
          'Starting build',
          'Installing dependencies',
          'Running build',
          'Optimizing assets',
          'Creating deployment',
          'Deployment ready (${duration!.inSeconds}s)',
        ],
        RemoteStatus.canceled => ['Starting build', 'Canceled'],
        _ => ['Starting build', 'Installing dependencies', 'Running build'],
      };
  final seconds = duration?.inSeconds ?? 40;
  return [
    for (final (index, line) in text.indexed)
      DemoLogLine(
        start.add(Duration(seconds: seconds * index ~/ (text.length - 1))),
        line,
      ),
  ];
}

/// FNV-1a, because `String.hashCode` differs between platforms.
int _hash(String text) {
  var hash = 0x811c9dc5;
  for (final unit in text.codeUnits) {
    hash = ((hash ^ unit) * 0x01000193) & 0xFFFFFFFF;
  }
  return hash;
}
