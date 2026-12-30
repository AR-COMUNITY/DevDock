import 'dart:io';

import 'package:devdock/app/app_environment.dart';
import 'package:devdock/app/demo_environment.dart';
import 'package:devdock/features/deployments/domain/log_text.dart';
import 'package:devdock/features/dns/domain/record_draft.dart';
import 'package:devdock/features/projects/presentation/project_form.dart';
import 'package:devdock/features/services/presentation/import_projects.dart';
import 'package:devdock/ui/format.dart';
import 'package:devdock/ui/widgets/project_card.dart';
import 'package:devdock/ui/widgets/timeline.dart';
import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers.dart';

const _home = '/w/demo-ws-1/home';
const _projects = '/w/demo-ws-1/projects';
const _aoyami = '$_projects/demo-p-aoyami/e/demo-p-aoyami-production';
const _youra = '$_projects/demo-p-youra/e/demo-p-youra-production';
const _cloudflare = '/w/demo-ws-1/services/demo-c-cloudflare';
const _zone = '$_cloudflare/dns/demo-r-zone-aoyami';

/// Records the traffic to the fake servers and can cut the connection.
class Network implements HttpClientAdapter {
  Network(this._server);

  final HttpClientAdapter _server;
  final List<RequestOptions> requests = [];
  bool isOffline = false;

  /// The answer to the next write gets lost after it was applied.
  bool loseNextAnswer = false;

  Iterable<RequestOptions> get writes =>
      requests.where((r) => r.method != 'GET');

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    if (isOffline) {
      throw DioException(
        requestOptions: options,
        type: DioExceptionType.connectionError,
        error: const SocketException('offline'),
      );
    }
    requests.add(options);
    final answer = await _server.fetch(options, requestStream, cancelFuture);
    if (loseNextAnswer && options.method != 'GET') {
      loseNextAnswer = false;
      throw DioException.receiveTimeout(
        timeout: Duration.zero,
        requestOptions: options,
      );
    }
    return answer;
  }

  @override
  void close({bool force = false}) {}
}

late Network network;
late AppEnvironment environment;

Future<void> open(
  WidgetTester tester,
  String location, {
  Size size = const Size(390, 844),
}) async {
  setWindow(tester, size);
  environment = await createDemoEnvironment(
    wrapHttp: (server) => network = Network(server),
  );
  await pumpHost(tester, environment: environment, location: location);
}

Future<void> tap(WidgetTester tester, Object target) async {
  final finder = switch (target) {
    final String text => find.text(text),
    final Finder finder => finder,
    _ => throw ArgumentError.value(target),
  };
  await tester.ensureVisible(finder.last);
  await tester.pumpAndSettle();
  await tester.tap(finder.last);
  await tester.pumpAndSettle();
}

Finder field(String label) => find.descendant(
  of: find.ancestor(
    of: find.text(label),
    matching: find.byType(MergeSemantics),
  ),
  matching: find.byType(TextField),
);

Finder menuOf(String name) => find.byTooltip('Actions for $name');

List<String> cards(WidgetTester tester) => [
  for (final card in tester.widgetList<ProjectCard>(find.byType(ProjectCard)))
    card.project.name,
];

void main() {
  const desktop = Size(1440, 900);

  group('scenario', () {
    testWidgets('A: the failed project leads to the failing log', (
      tester,
    ) async {
      await open(tester, _projects);
      await tap(tester, find.textContaining('Failed  1'));
      expect(cards(tester), ['Youra']);
      await tap(tester, 'Youra');
      expect(find.text('Current production'), findsOneWidget);
      // Visitors still get the older build.
      expect(find.text('2bd9e81'), findsOneWidget);
      expect(find.textContaining('7fe91da'), findsOneWidget);
      await tap(tester, 'View logs');
      expect(find.text('7fe91da'), findsOneWidget);
      expect(find.text('Error: API_URL is required'), findsOneWidget);
    });

    testWidgets('B: switching during a refresh shows only its own projects', (
      tester,
    ) async {
      await open(tester, _projects, size: desktop);
      expect(cards(tester), hasLength(6));
      // Starts a refresh and leaves before it is done.
      await tester.drag(
        find.byType(CustomScrollView).last,
        const Offset(0, 400),
      );
      await tester.pump();
      await tap(tester, find.text('AR Projects').first);
      await tap(tester, 'Personal');
      expect(cards(tester), ['Notes', 'Home Server']);
      await tap(tester, find.text('Personal').first);
      await tap(tester, 'AR Projects');
      expect(cards(tester), hasLength(6));
    });

    testWidgets('C: importing twice creates nothing twice', (tester) async {
      await open(tester, _projects);
      await connectClientAccount(tester, 'Vercel');
      await tap(tester, 'Import projects');
      // Same name as in the first account, but another resource.
      await tap(tester, 'aoyami');
      await tap(tester, 'Preview (1)');
      await tap(tester, 'Import 1 project');
      expect(find.text('1 project imported'), findsOneWidget);
      await tap(tester, 'Import projects');
      expect(find.text('Imported'), findsOneWidget);
      expect(network.writes, isEmpty);
    });

    testWidgets('D: unlinking a shared server keeps the other project', (
      tester,
    ) async {
      await open(tester, '$_aoyami/resources');
      await tap(tester, menuOf('vps-01'));
      await tap(tester, 'Unlink');
      expect(find.textContaining('AR API keeps the link'), findsOneWidget);
      await tap(tester, 'Unlink');
      expect(find.textContaining('vps-01'), findsOneWidget); // the message
      expect(find.text('4 resources'), findsOneWidget);
      goTo(
        tester,
        '$_projects/demo-p-ar-api/e/demo-p-ar-api-production/overview',
      );
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('SSH'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(network.writes, isEmpty);
    });

    testWidgets('E: neither cancel nor read-only mode writes', (tester) async {
      await open(tester, _zone, size: desktop);
      Future<void> review() async {
        await tap(tester, '192.0.2.20');
        await tester.enterText(field('IPv4 address'), '192.0.2.21');
        await tap(tester, 'Review changes');
      }

      await review();
      expect(find.text('− 192.0.2.20'), findsOneWidget);
      expect(find.text('+ 192.0.2.21'), findsOneWidget);
      expect(find.text('Affects Aoyami'), findsOneWidget);
      await tap(tester, 'Cancel');
      expect(find.text('Affects Aoyami'), findsNothing);

      goTo(tester, '/w/demo-ws-1/settings');
      await tester.pumpAndSettle();
      await tap(tester, 'Read-only mode');
      goTo(tester, _zone);
      await tester.pumpAndSettle();
      await review();
      expect(find.textContaining('Read-only mode is on'), findsOneWidget);
      expect(find.text('Save changes'), findsNothing);
      expect(network.writes, isEmpty);
    });

    testWidgets('F: a lost answer stays unknown and is not sent again', (
      tester,
    ) async {
      await open(tester, _zone, size: desktop);
      await tap(tester, '192.0.2.20');
      await tester.enterText(field('IPv4 address'), '192.0.2.21');
      await tap(tester, 'Review changes');
      network.loseNextAnswer = true;
      final save = find.text('Save changes');
      await tester.tap(save);
      await tester.tap(save, warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(find.textContaining('Unknown.'), findsOneWidget);
      expect(network.writes, hasLength(1));
      await tap(tester, 'Check status');
      expect(find.text('Record updated'), findsOneWidget);
      expect(find.text('192.0.2.21'), findsOneWidget);
      expect(network.writes, hasLength(1));
    });

    testWidgets('G: offline shows the age, coming back refreshes', (
      tester,
    ) async {
      final clock = ManualClock();
      setWindow(tester, const Size(390, 844));
      environment = await createDemoEnvironment(
        wrapHttp: (server) => network = Network(server),
        clock: clock,
      );
      await pumpHost(tester, environment: environment, location: _projects);
      goTo(tester, _zone);
      await tester.pumpAndSettle();
      expect(find.text('192.0.2.10'), findsOneWidget);

      network.isOffline = true;
      clock.time = clock.time.add(const Duration(minutes: 5));
      await tester.pumpWidget(const SizedBox());
      await pumpHost(
        tester,
        environment: await environment.reload(),
        location: _zone,
      );
      expect(find.text('Offline. Last synced 5 min ago.'), findsOneWidget);
      expect(find.text('192.0.2.10'), findsOneWidget);
      expect(
        tester
            .widget<FilledButton>(
              find.ancestor(
                of: find.text('Add record'),
                matching: find.bySubtype<FilledButton>(),
              ),
            )
            .onPressed,
        isNull,
      );

      goTo(tester, _projects);
      await tester.pumpAndSettle();
      expect(
        find.textContaining('You are offline. Last synced 5 min ago.'),
        findsOneWidget,
      );
      expect(cards(tester), isNotEmpty);
      network.isOffline = false;
      await tap(tester, 'Retry');
      expect(find.textContaining('You are offline'), findsNothing);
    });
  });

  group('projects', () {
    testWidgets('counts, filters, search and clear', (tester) async {
      await open(tester, _projects, size: desktop);
      for (final text in ['6', '4']) {
        expect(find.text(text), findsOneWidget);
      }
      expect(find.text('1'), findsNWidgets(2));
      await tester.tap(find.text('4'));
      await tester.pumpAndSettle();
      expect(cards(tester), hasLength(4));
      await tester.enterText(find.byType(TextField), 'zzz');
      await tester.pumpAndSettle();
      expect(find.text('No matching projects'), findsOneWidget);
      await tap(tester, 'Clear filters');
      expect(cards(tester), hasLength(6));
      // Repository names are searched too.
      await tester.enterText(find.byType(TextField), 'subforge/');
      await tester.pumpAndSettle();
      expect(cards(tester), ['SubForge']);
    });

    testWidgets('sort, provider and view stay after a restart', (tester) async {
      await open(tester, _projects, size: desktop);
      await tap(tester, 'Default order');
      await tap(tester, 'Last updated');
      expect(cards(tester), [
        'Aoyami',
        'AR API',
        'SnapVolt',
        'Youra',
        'SubForge',
        'Portfolio',
      ]);
      await tap(tester, 'All providers');
      await tap(tester, 'Supabase');
      await tap(tester, find.byIcon(LucideIcons.list));
      await tester.pumpWidget(const SizedBox());
      await pumpHost(
        tester,
        environment: await environment.reload(),
        location: _projects,
      );
      expect(find.byType(ProjectRow), findsWidgets);
      expect(find.text('Last updated'), findsOneWidget);
      expect(find.text('Supabase'), findsOneWidget);
      // Another width has its own view.
      setWindow(tester, const Size(390, 844));
      await tester.pumpAndSettle();
      expect(find.byType(ProjectCard), findsWidgets);
    });

    testWidgets('create, rename, pin, archive, restore and delete', (
      tester,
    ) async {
      await open(tester, _projects, size: const Size(1440, 1200));
      await tap(tester, 'New project');
      await tap(tester, 'Create project');
      expect(find.textContaining('not empty'), findsOneWidget);
      await tester.enterText(field('Name'), 'Shop');
      await tester.enterText(field('Domain (optional)'), 'https://Shop.dev/');
      await tap(tester, 'Staging');
      await tap(tester, 'Create project');
      expect(currentPath(tester), contains('/overview'));
      expect(find.text('shop.dev'), findsOneWidget);
      expect(find.text('No resources yet'), findsOneWidget);

      goTo(tester, _projects);
      await tester.pumpAndSettle();
      expect(cards(tester).last, 'Shop');
      await tap(tester, menuOf('Shop'));
      await tap(tester, 'Rename');
      await tester.enterText(field('Name'), 'Store');
      await tap(tester, 'Save');
      expect(cards(tester).last, 'Store');

      await tap(tester, menuOf('Store'));
      await tap(tester, 'Archive');
      expect(cards(tester), hasLength(6));
      await tap(tester, 'Archived (1)');
      expect(cards(tester), ['Store']);
      await tap(tester, menuOf('Store'));
      await tap(tester, 'Restore');
      await tap(tester, 'Show active');
      expect(cards(tester), hasLength(7));

      await tap(tester, menuOf('Store'));
      await tap(tester, 'Delete');
      await tap(tester, 'Delete project'); // Disabled until the name matches.
      expect(find.text('Delete Store?'), findsOneWidget);
      await tester.enterText(field('Type Store to confirm'), 'Store');
      await tester.pump();
      await tap(tester, 'Delete project');
      expect(cards(tester), hasLength(6));
    });

    testWidgets('a pin shows up on Home', (tester) async {
      await open(tester, _home);
      expect(find.text('Youra'), findsNothing);
      goTo(tester, '$_youra/overview');
      await tester.pumpAndSettle();
      await tap(tester, menuOf('Youra'));
      await tap(tester, 'Pin');
      goTo(tester, _home);
      await tester.pumpAndSettle();
      expect(find.text('Youra'), findsOneWidget);
    });

    testWidgets('returns to the same place in the list', (tester) async {
      await open(tester, _projects);
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -300));
      await tester.pumpAndSettle();
      double offset() => tester
          .widget<CustomScrollView>(find.byType(CustomScrollView))
          .controller!
          .offset;
      await tester.ensureVisible(find.text('AR API'));
      await tester.pumpAndSettle();
      final before = offset();
      expect(before, greaterThan(100));
      await tap(tester, 'AR API');
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(currentPath(tester), _projects);
      expect(offset(), before);
    });
  });

  group('environments', () {
    testWidgets('switch keeps the tab and never mixes builds', (tester) async {
      await open(tester, '$_youra/deployments');
      expect(find.text('7fe91da'), findsOneWidget);
      await tap(tester, 'Production');
      expect(find.textContaining('preview.youra.site'), findsOneWidget);
      await tap(tester, 'Preview');
      expect(currentPath(tester), endsWith('youra-preview/deployments'));
      expect(find.text('7fe91da'), findsNothing);
      expect(find.text('2bd9e81'), findsNothing);
      await tap(tester, 'Preview');
      await tap(tester, 'Development');
      expect(find.text('No deployment'), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(currentPath(tester), _projects);
    });

    testWidgets('add, rename and remove', (tester) async {
      await open(tester, '$_youra/settings', size: desktop);
      await tap(tester, 'Manage environments');
      await tap(tester, 'Add environment');
      await tester.enterText(field('Name'), 'QA');
      await tap(tester, 'Add');
      await tap(tester, menuOf('QA'));
      await tap(tester, 'Rename');
      await tester.enterText(field('Name'), 'Test');
      await tap(tester, 'Save');
      await tap(tester, menuOf('Test'));
      await tap(tester, 'Remove');
      await tap(tester, 'Remove');
      expect(menuOf('Test'), findsNothing);
      expect(menuOf('Staging'), findsOneWidget);
    });

    testWidgets('links from another workspace lead nowhere', (tester) async {
      await open(
        tester,
        '/w/demo-ws-2/projects/demo-p-youra/e/demo-p-youra-production/overview',
      );
      expect(find.text('Project not found'), findsOneWidget);
    });
  });

  group('deployments', () {
    testWidgets('a redeploy fails until the variable is set', (tester) async {
      await open(tester, '$_youra/deployments', size: desktop);
      expect(find.text('Failed because API_URL is missing.'), findsOneWidget);

      Future<void> redeploy() async {
        await tap(tester, 'Redeploy');
        await tap(tester, 'Redeploy');
        expect(find.text('Building'), findsWidgets);
        await tester.pump(const Duration(seconds: 2));
        await tester.pumpAndSettle();
        expect(find.text('Building'), findsNothing);
      }

      await redeploy();
      expect(find.text('Failed because API_URL is missing.'), findsOneWidget);
      expect(find.text('5 deployments'), findsOneWidget);

      await tap(tester, 'Edit variables');
      await tester.enterText(field('Value'), sentinel);
      await tap(tester, 'Review changes');
      expect(find.text('New value, hidden'), findsOneWidget);
      expect(find.textContaining(sentinel), findsNothing);
      await tap(tester, 'Save variable');

      await redeploy();
      expect(find.text('Build ready'), findsOneWidget);
      expect(find.text('Live'), findsOneWidget);
      expect(find.text('Failed because API_URL is missing.'), findsNothing);

      // The value went to the provider and nowhere else.
      final tables = environment.database.allTables;
      for (final table in tables) {
        final rows = await environment.database.select(table).get();
        expect('$rows', isNot(contains(sentinel)));
      }
    });

    testWidgets('the selected build and the live build are independent', (
      tester,
    ) async {
      await open(tester, '$_youra/deployments', size: desktop);
      await tap(tester, '9c4a2de');
      expect(find.text('Build ready'), findsOneWidget);
      expect(find.text('Live'), findsOneWidget);
      // The list and the details show it, the live one only the list.
      expect(find.text('9c4a2de'), findsNWidgets(3));
      expect(find.text('2bd9e81'), findsOneWidget);
    });
  });

  group('services', () {
    testWidgets('connect a second account, disconnect and reconnect', (
      tester,
    ) async {
      await open(tester, '/w/demo-ws-1/services');
      await connectClientAccount(tester, 'GitHub');
      expect(find.text('client-team'), findsOneWidget);
      await tap(tester, menuOf('GitHub'));
      await tap(tester, 'Disconnect');
      await tap(tester, 'Disconnect');
      expect(find.text('Disconnected'), findsOneWidget);
      await tap(tester, 'Reconnect');
      await tap(tester, 'ar-projects');
      expect(find.textContaining('another account'), findsOneWidget);
      await tap(tester, 'client-team');
      await tap(tester, 'Connect');
      expect(find.text('Connected'), findsOneWidget);
      expect(network.writes, isEmpty);
    });

    testWidgets('the live app has no pretend services', (tester) async {
      setWindow(tester, const Size(390, 844));
      final device = FakeDevice();
      await device.workspaces.create('Work');
      await pumpHost(tester, environment: await device.start());
      await tap(tester, 'Services');
      expect(find.text('No services yet'), findsOneWidget);
      await tap(tester, 'Connect service');
      expect(find.text('No services available yet'), findsOneWidget);
    });

    testWidgets('add and delete a DNS record on a phone', (tester) async {
      await open(tester, _zone);
      await tap(tester, 'Add record');
      await tester.enterText(field('Name'), 'blog');
      await tester.enterText(field('IPv4 address'), '300.1.1.1');
      await tap(tester, 'Review changes');
      expect(find.textContaining('Enter an IPv4 address'), findsOneWidget);
      expect(network.writes, isEmpty);
      await tester.enterText(field('IPv4 address'), '192.0.2.30');
      await tap(tester, 'Review changes');
      await tap(tester, 'Add record');
      expect(currentPath(tester), _zone);
      expect(find.text('192.0.2.30'), findsOneWidget);

      await tap(tester, menuOf('A blog'));
      await tap(tester, 'Delete');
      await tester.enterText(
        field('Type blog.aoyami.dev to confirm'),
        'blog.aoyami.dev',
      );
      await tester.pump();
      await tap(tester, 'Delete record');
      expect(find.text('192.0.2.30'), findsNothing);
      expect(network.writes, hasLength(2));
    });
  });

  testWidgets('activity filters and opens what it is about', (tester) async {
    await open(tester, '/w/demo-ws-1/activity');
    await tap(tester, 'Alerts');
    expect(find.text('Aoyami deployed'), findsNothing);
    await tap(tester, 'Youra build failed');
    expect(currentPath(tester), startsWith('$_youra/deployments/'));
    expect(find.text('Build logs'), findsWidgets);
    goTo(tester, _home);
    await tester.pumpAndSettle();
    await tap(tester, find.byTooltip('Notifications'));
    await tap(tester, 'TLS certificate expiring soon');
    expect(currentPath(tester), _zone);
  });

  testWidgets('a workspace can be renamed, and the last one deleted', (
    tester,
  ) async {
    setWindow(tester, const Size(390, 844));
    final device = FakeDevice();
    await device.workspaces.create('Work');
    await pumpHost(tester, environment: await device.start());
    await tap(tester, 'Projects');
    await tap(tester, 'Work');
    await tap(tester, 'Manage workspaces');
    await tap(tester, menuOf('Work'));
    await tap(tester, 'Rename');
    await tester.enterText(field('Name'), 'Job');
    await tap(tester, 'Save');
    await tap(tester, menuOf('Job'));
    await tap(tester, 'Delete');
    await tester.enterText(field('Type Job to confirm'), 'Job');
    await tester.pump();
    await tap(tester, 'Delete workspace');
    expect(currentPath(tester), '/start');
  });

  testWidgets('search finds projects', (tester) async {
    await open(tester, _home, size: desktop);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.control);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyK);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.control);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'youra');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    expect(currentPath(tester), '$_youra/overview');
  });

  testWidgets('resizing keeps what was typed and sends nothing', (
    tester,
  ) async {
    await open(tester, _zone, size: desktop);
    await tap(tester, '192.0.2.20');
    await tester.enterText(field('IPv4 address'), '192.0.2.99');
    final before = network.requests.length;
    for (final size in [const Size(390, 844), const Size(768, 1024), desktop]) {
      setWindow(tester, size);
      await tester.pumpAndSettle();
      expect(find.text('192.0.2.99'), findsOneWidget);
    }
    expect(network.requests, hasLength(before));
  });

  testWidgets('Home orders its highlights by time', (tester) async {
    await open(tester, _home);
    final entries = tester
        .widget<ActivityTimeline>(find.byType(ActivityTimeline))
        .entries;
    expect(
      [for (final e in entries) e.time],
      ['2 min ago', '3 min ago', '3 min ago'],
    );
  });

  group('rules', () {
    test('log text cannot control the screen or show a secret', () {
      expect(cleanLogText('\u001b[31mError\u001b[0m\u202e x'), 'Error x');
      expect(cleanLogText('\u001b]8;;https://evil\u0007link'), 'link');
      for (final line in [
        'API_TOKEN=$sentinel',
        'password: $sentinel',
        'Authorization: Bearer $sentinel',
        'postgres://user:$sentinel@db/x',
        'using ghp_${'a' * 36}',
      ]) {
        expect(cleanLogText(line), contains('••••••'));
        expect(cleanLogText(line), isNot(contains(sentinel)));
        expect(cleanLogText(line), isNot(contains('ghp_')));
      }
      expect(cleanLogText('Installing 12 packages'), 'Installing 12 packages');
      expect(missingVariable(['x', 'Error: API_URL is required']), 'API_URL');
    });

    test('record values are checked by type', () {
      RecordDraft draft(String type, String content, {bool proxied = false}) =>
          RecordDraft(
            type: type,
            name: 'WWW',
            content: content,
            isProxied: proxied,
            ttl: 300,
          );
      expect(draft('A', '192.0.2.1').contentError, isNull);
      expect(draft('A', '::1').contentError, isNotNull);
      expect(draft('AAAA', '2001:db8::1').contentError, isNull);
      expect(draft('AAAA', '1.2.3.4').contentError, isNotNull);
      expect(draft('CNAME', 'a b').contentError, isNotNull);
      expect(draft('MX', 'mail.example.com.').contentError, isNull);
      expect(draft('TXT', '').contentError, isNotNull);
      expect(draft('A', '192.0.2.1', proxied: true).fields['ttl'], '1');
      expect(draft('MX', 'a.b', proxied: true).fields['proxied'], 'false');
      expect(draft('A', '192.0.2.1').fields['name'], 'www');
    });

    test('domains and names', () {
      expect(parseDomain('https://Example.com/'), 'example.com');
      expect(parseDomain('localhost'), isNull);
      expect(parseDomain('a..b.com'), isNull);
      expect(projectNameOf('arifzyn/my-shop_web'), 'My Shop Web');
    });

    test('times follow the time zone', () {
      final time = TimeFormat(
        DateTime.utc(2026, 12, 30, 3, 25),
        offset: const Duration(hours: 7),
      );
      DateTime ago(Duration age) => time.now.subtract(age);
      expect(time.ago(ago(const Duration(seconds: 20))), 'Just now');
      expect(time.ago(ago(const Duration(minutes: 59))), '59 min ago');
      expect(time.ago(ago(const Duration(hours: 23))), '23 h ago');
      expect(time.ago(ago(const Duration(hours: 24))), 'Yesterday');
      expect(time.ago(ago(const Duration(hours: 60))), '3 days ago');
      // 00:30 local, although it is another day in UTC.
      expect(time.day(DateTime.utc(2026, 12, 29, 17, 30)), 'Today');
      expect(time.day(DateTime.utc(2026, 12, 29, 16, 30)), 'Yesterday');
      expect(time.clock(DateTime.utc(2026, 12, 29, 16, 30)), '11:30 PM');
    });
  });
}

/// Connects the second demo account and lands on its page.
Future<void> connectClientAccount(WidgetTester tester, String provider) async {
  goTo(tester, '/w/demo-ws-1/services');
  await tester.pumpAndSettle();
  await tap(tester, 'Connect service');
  await tap(tester, provider);
  await tap(tester, 'client-team');
  expect(find.text('Read and write'), findsOneWidget);
  await tap(tester, 'Connect');
}
