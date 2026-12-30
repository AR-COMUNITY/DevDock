import 'package:devdock/features/projects/application/workspace_providers.dart';
import 'package:devdock/features/remote/application/remote.dart';
import 'package:devdock/ui/widgets/project_card.dart';
import 'package:devdock_core/devdock_core.dart';
import 'package:devdock_provider_github/fake.dart';
import 'package:devdock_provider_sdk/fake.dart';
import 'package:devdock_storage/devdock_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import 'github_world.dart';
import 'helpers.dart';

late GitHubWorld world;

Future<void> open(
  WidgetTester tester,
  String path, {
  Size size = const Size(390, 844),
}) async {
  setWindow(tester, size);
  await pumpHost(
    tester,
    environment: await world.start(),
    location: world.at(path),
  );
}

/// With accounts and projects that exist before the app starts.
Future<void> openWith(
  WidgetTester tester,
  Future<void> Function() prepare, {
  String path = 'projects',
  Size size = const Size(390, 844),
}) async {
  setWindow(tester, size);
  await world.start();
  await prepare();
  await pumpHost(
    tester,
    environment: await world.reopen(),
    location: world.at(path),
  );
}

Future<void> refresh(WidgetTester tester) => during(
  tester,
  containerOf(tester).read(syncProvider(world.workspace.id).notifier).refresh(),
);

/// Lets time pass until [work] is done. The database and requests use timers.
Future<T> during<T>(WidgetTester tester, Future<T> work) async {
  var isDone = false;
  void finish() => isDone = true;
  work.whenComplete(finish).ignore();
  for (var i = 0; i < 100 && !isDone; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
  expect(isDone, isTrue, reason: 'still waiting');
  await tester.pumpAndSettle();
  return work;
}

Future<List<ActivityEvent>> activity(WidgetTester tester) async {
  final events = containerOf(tester)
      .listen(activityProvider(world.workspace.id), (_, _) {});
  await during(tester, Future<void>.delayed(const Duration(seconds: 1)));
  final found = events.read().requireValue;
  events.close();
  return found;
}

Future<WorkspaceData> data(WidgetTester tester, [WorkspaceId? workspace]) =>
    during(tester, world.data(workspace));

/// From the Services page to the summary of the account.
Future<void> signIn(WidgetTester tester, String token) async {
  await tap(tester, 'Connect service');
  await tap(tester, 'GitHub');
  await tester.enterText(field('Token'), token);
  await tap(tester, 'Continue');
}

Map<String, String> statuses(WidgetTester tester) => {
  for (final card in tester.widgetList<ProjectCard>(find.byType(ProjectCard)))
    card.project.name: card.project.status,
};

Future<String> storedText() async {
  final database = world.device.database;
  final out = StringBuffer();
  for (final table in database.allTables) {
    final rows = await database
        .customSelect('SELECT * FROM "${table.actualTableName}"')
        .get();
    out.writeln(rows.map((row) => row.data));
  }
  return '$out';
}

void main() {
  setUp(() => world = GitHubWorld());

  group('connect', () {
    testWidgets('a token is checked, saved in the vault and nowhere else', (
      tester,
    ) async {
      await open(tester, 'services');
      await tap(tester, 'Connect service');
      expect(find.text('Vercel'), findsNothing);
      await tap(tester, 'GitHub');
      await tap(tester, 'Create token on GitHub');
      expect(world.device.links.single.host, 'github.com');

      await tap(tester, 'Continue');
      expect(find.text('Paste a token first.'), findsOneWidget);
      await tester.enterText(field('Token'), 'wrong');
      await tap(tester, 'Continue');
      expect(find.textContaining('This token does not work'), findsOneWidget);
      expect(await world.device.vault.refs(), isEmpty);

      await tester.enterText(field('Token'), sentinel);
      await tap(tester, 'Continue');
      expect(find.text('arifzyn'), findsWidgets);
      expect(find.text('Read only'), findsOneWidget);
      expect(await world.device.vault.refs(), isEmpty);

      await tap(tester, 'Connect');
      expect(find.text('arifzyn connected'), findsOneWidget);
      expect(find.text('arifzyn/shop'), findsOneWidget);
      expect(await world.device.vault.refs(), hasLength(1));
      expect(await storedText(), isNot(contains(sentinel)));
      expect(world.http.writes, 0);
    });

    testWidgets('leaving early keeps nothing', (tester) async {
      await open(tester, 'services');
      await signIn(tester, sentinel);
      expect(find.text('Read only'), findsOneWidget);
      await tap(tester, 'Cancel');
      expect(find.text('No services yet'), findsOneWidget);
      expect(await world.device.vault.refs(), isEmpty);
      expect((await data(tester)).connections, isEmpty);
    });

    testWidgets('one person can add an organization next to their own', (
      tester,
    ) async {
      await open(tester, 'services');
      await signIn(tester, sentinel);
      await tap(tester, 'Connect');
      await tap(tester, find.byTooltip('Back'));
      await signIn(tester, teamToken);
      // Named after the organization, because the person is the same.
      expect(find.text('dock-team'), findsWidgets);
      await tap(tester, 'Connect');
      final connections = (await data(tester)).connections;
      expect(connections.map((c) => (c.externalAccountId, c.scopeId)), [
        ('1', ''),
        ('1', '30'),
      ]);
      expect(await world.device.vault.refs(), hasLength(2));
    });

    testWidgets('a token with several owners can be narrowed', (tester) async {
      await open(tester, 'services');
      await signIn(tester, otherToken);
      expect(find.text('2'), findsOneWidget);
      await tap(tester, 'dock-team');
      expect(find.text('1'), findsOneWidget);
      await tap(tester, 'Connect');
      expect(find.text('dock-team/api'), findsOneWidget);
      expect(find.text('aoyami/shop'), findsNothing);
      expect((await data(tester)).connections.single.scopeId, '30');
    });

    testWidgets('disconnecting deletes the token and keeps the projects', (
      tester,
    ) async {
      late Connection connection;
      await openWith(tester, () async {
        connection = await world.connect(sentinel, projects: {101: 'Shop'});
      });
      goTo(tester, world.at('services/${connection.id.value}'));
      await tester.pumpAndSettle();
      await tap(tester, menuOf('GitHub'));
      await tap(tester, 'Disconnect');
      await tap(tester, 'Disconnect');
      expect(await world.device.vault.refs(), isEmpty);
      expect((await data(tester)).projects, hasLength(1));
      world.http.requests.clear();
      await refresh(tester);
      expect(world.http.requests, isEmpty);
    });
  });

  group('import', () {
    testWidgets('previews, creates projects and reads their state', (
      tester,
    ) async {
      await openWith(tester, () => world.connect(sentinel));
      await tap(tester, 'Import project');
      await tap(tester, 'arifzyn/shop');
      await tap(tester, 'arifzyn/notes');
      await tap(tester, 'Preview (2)');
      expect(find.text('Production • Repository arifzyn/shop'), findsOneWidget);
      await tap(tester, 'Import 2 projects');
      expect(statuses(tester), {'Shop': 'CI passed', 'Notes': 'No CI runs'});

      final titles = [for (final e in await activity(tester)) e.title];
      expect(
        titles,
        containsAll(['Shop CI passed', 'Push to main', 'Pull request merged']),
      );
      // Not twice.
      final count = titles.length;
      await refresh(tester);
      expect(await activity(tester), hasLength(count));

      await tap(tester, 'Import project');
      expect(find.text('Imported'), findsNWidgets(2));
    });

    testWidgets('two repositories named alike stay two projects', (
      tester,
    ) async {
      await openWith(tester, () async {
        await world.connect(sentinel);
        await world.connect(otherToken);
      });
      await tap(tester, 'Import project');
      await tap(tester, 'arifzyn/shop');
      await tap(tester, 'GitHub • aoyami');
      await tap(tester, 'aoyami/shop');
      await tap(tester, 'Preview (2)');
      expect(find.text('Shop (aoyami)'), findsOneWidget);
      await tap(tester, 'Import 2 projects');
      expect(statuses(tester), {
        'Shop': 'CI passed',
        'Shop (aoyami)': 'Building',
      });
    });

    testWidgets('the same repository through two accounts counts once', (
      tester,
    ) async {
      await openWith(tester, () async {
        await world.connect(teamToken, projects: {103: 'Team API'});
        await world.connect(otherToken);
      });
      await tap(tester, 'Import project');
      await tap(tester, 'GitHub • aoyami');
      expect(find.text('Imported'), findsOneWidget);
      await tap(tester, 'dock-team/api');
      expect(find.text('Preview'), findsOneWidget);
    });

    testWidgets('another workspace gets the project and the account', (
      tester,
    ) async {
      late Workspace client;
      await openWith(tester, () async {
        client = await world.device.workspaces.create('Client');
        await world.connect(sentinel, projects: {101: 'Shop'});
      });
      await tap(tester, 'Import project');
      await tap(tester, 'arifzyn/notes');
      await tap(tester, 'Preview (1)');
      await tap(tester, find.byIcon(LucideIcons.layers).last);
      await tap(tester, 'Client');
      expect(find.textContaining('added to that workspace'), findsOneWidget);
      await tap(tester, 'Import 1 project');
      final saved = await data(tester, client.id);
      expect(saved.projects.single.project.name, 'Notes');
      expect(saved.connections, hasLength(1));
      expect((await data(tester)).projects, hasLength(1));
    });

    testWidgets('a repository can join an existing project', (tester) async {
      await openWith(tester, () async {
        await world.connect(sentinel, projects: {101: 'Shop'});
      });
      await tap(tester, 'Import project');
      await tap(tester, 'arifzyn/notes');
      await tap(tester, 'Preview (1)');
      await tap(tester, 'New project');
      await tap(tester, 'Add to Shop');
      await tap(tester, 'Import 1 project');
      final project = (await data(tester)).projects.single;
      expect(project.main!.links.map((l) => l.resource.safeName), [
        'arifzyn/shop',
        'arifzyn/notes',
      ]);
    });

    testWidgets('a long list can be searched and is shown in parts', (
      tester,
    ) async {
      final account = world.server.accounts[sentinel]!;
      for (var i = 0; i < 130; i++) {
        world.server.repositories.add(
          FakeRepository(1000 + i, 'arifzyn', 'lib-$i', ownerId: 1),
        );
        account.repositories.add(1000 + i);
      }
      await openWith(tester, () => world.connect(sentinel));
      await tap(tester, 'Import project');
      expect(find.text('Show more (82)'), findsOneWidget);
      await tester.enterText(find.byType(TextField).last, 'lib-12');
      await tester.pumpAndSettle();
      expect(find.text('arifzyn/lib-129'), findsOneWidget);
      expect(find.text('arifzyn/shop'), findsNothing);
    });
  });

  group('project', () {
    testWidgets('a green run is not a live site', (tester) async {
      await openWith(
        tester,
        () => world.connect(sentinel, projects: {101: 'Shop'}),
      );
      expect(statuses(tester), {'Shop': 'CI passed'});
      expect(find.textContaining('Ready  0'), findsOneWidget);
      await tap(tester, 'Shop');
      expect(find.text('Latest CI run'), findsOneWidget);
      expect(find.text('Current production'), findsNothing);
      expect(find.text('Live'), findsNothing);
      expect(find.text('Private'), findsOneWidget);
      expect(find.text('a1b2c3d • feat: add cart'), findsOneWidget);
      expect(find.text('1 • #12 Add wishlist'), findsOneWidget);
      expect((await data(tester)).projects.single.main!.live, isNull);
    });

    testWidgets('a failed run shows its log and opens on GitHub', (
      tester,
    ) async {
      await openWith(
        tester,
        () => world.connect(teamToken, projects: {103: 'Team API'}),
      );
      expect(statuses(tester), {'Team API': 'Failed'});
      await tap(tester, 'Team API');
      await tap(tester, 'Deployments');
      await tap(tester, 'c0ffee1');
      expect(find.text('Error: API_URL is required'), findsOneWidget);
      // Nothing here can write to GitHub.
      expect(find.text('Redeploy'), findsNothing);
      expect(find.text('Edit variables'), findsNothing);
      await tap(tester, 'Open on GitHub');
      expect(
        '${world.device.links.single}',
        'https://github.com/dock-team/api/actions/runs/601',
      );
      expect(await storedText(), isNot(contains('sig=')));
    });

    testWidgets('an empty repository says so', (tester) async {
      await openWith(
        tester,
        () => world.connect(sentinel, projects: {102: 'Notes'}),
      );
      expect(statuses(tester), {'Notes': 'No CI runs'});
      await tap(tester, 'Notes');
      expect(find.text('No commits yet'), findsOneWidget);
      expect(find.text('Public'), findsOneWidget);
    });

    testWidgets('a rename keeps the project and shows the new name', (
      tester,
    ) async {
      await openWith(
        tester,
        () => world.connect(sentinel, projects: {101: 'Shop'}),
      );
      expect(find.text('arifzyn/shop'), findsOneWidget);
      world.server.rename(101, 'store');
      await refresh(tester);
      expect(find.text('arifzyn/store'), findsOneWidget);
      expect(statuses(tester), {'Shop': 'CI passed'});
      expect((await data(tester)).projects, hasLength(1));
    });

    testWidgets('missing permissions are named, the rest keeps working', (
      tester,
    ) async {
      world.server.accounts[sentinel]!.permissions
        ..remove(FakePermission.actions)
        ..remove(FakePermission.pullRequests);
      await openWith(
        tester,
        () => world.connect(sentinel, projects: {101: 'Shop', 102: 'Notes'}),
      );
      expect(statuses(tester), {'Shop': 'No access', 'Notes': 'No CI runs'});
      expect(find.textContaining("Couldn't refresh"), findsNothing);
      await tap(tester, 'Shop');
      expect(find.text('No permission'), findsOneWidget);
      expect(find.text('a1b2c3d • feat: add cart'), findsOneWidget);
    });

    testWidgets('a repository that is out of reach has no old status', (
      tester,
    ) async {
      await openWith(
        tester,
        () => world.connect(sentinel, projects: {101: 'Shop', 102: 'Notes'}),
      );
      world.server.accounts[sentinel]!.repositories.remove(101);
      await refresh(tester);
      expect(statuses(tester), {'Shop': 'Not found', 'Notes': 'No CI runs'});
      expect((await data(tester)).projects, hasLength(2));
      await tap(tester, 'Shop');
      expect(find.text('Not found'), findsOneWidget);
    });

    testWidgets('a revoked token asks to connect the same account again', (
      tester,
    ) async {
      late Connection connection;
      await openWith(tester, () async {
        connection = await world.connect(sentinel, projects: {101: 'Shop'});
      });
      final account = world.server.accounts.remove(sentinel)!;
      await refresh(tester);
      final alert = (await activity(tester))
          .singleWhere((e) => e.kind == ActivityKind.alert);
      expect(alert.title, 'Access to arifzyn ended');
      world.http.requests.clear();
      await refresh(tester);
      expect(world.http.requests, isEmpty);

      goTo(tester, world.at('services/${connection.id.value}'));
      await tester.pumpAndSettle();
      await tap(tester, 'Reconnect');
      await tester.enterText(field('Token'), otherToken);
      await tap(tester, 'Continue');
      expect(find.textContaining('This is aoyami'), findsOneWidget);
      world.server.accounts['renewed'] = account;
      await tester.enterText(field('Token'), 'renewed');
      await tap(tester, 'Continue');
      await tap(tester, 'Connect');
      expect(find.text('Connected'), findsOneWidget);
      final saved = await data(tester);
      expect(saved.connections.single.id, connection.id);
      expect(saved.projects.single.main!.links, hasLength(1));
    });

    testWidgets('offline shows the last known repository', (tester) async {
      await openWith(
        tester,
        () => world.connect(sentinel, projects: {101: 'Shop'}),
      );
      await tap(tester, 'Shop');
      world.http.always = const Fault.offline();
      goTo(tester, world.at('projects'));
      await tester.pumpAndSettle();
      await refresh(tester);
      expect(find.textContaining('You are offline.'), findsOneWidget);
      expect(statuses(tester), {'Shop': 'CI passed'});
      await tap(tester, 'Shop');
      expect(find.text('a1b2c3d • feat: add cart'), findsOneWidget);
    });
  });
}
