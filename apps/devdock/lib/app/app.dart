import 'package:devdock/app/app_environment.dart';
import 'package:devdock/app/demo_environment.dart';
import 'package:devdock/app/providers.dart';
import 'package:devdock/app/router.dart';
import 'package:devdock/ui/theme/app_theme.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Owns the active environment. Each switch gets a brand-new provider scope,
/// so demo state can never reach the live app or the other way round.
class DevDockHost extends StatefulWidget {
  const DevDockHost({required this.initial, this.initialLocation, super.key});

  final AppEnvironment initial;
  final String? initialLocation;

  @override
  State<DevDockHost> createState() => _DevDockHostState();
}

class _DevDockHostState extends State<DevDockHost> {
  late AppEnvironment _environment = widget.initial;
  late String? _location = widget.initialLocation;
  int _generation = 0;

  void _switchTo(AppEnvironment environment) => setState(() {
    _environment = environment;
    _location = startLocation;
    _generation++;
  });

  @override
  Widget build(BuildContext context) {
    final startedLive = !widget.initial.isDemo;
    return ProviderScope(
      key: ValueKey(_generation),
      overrides: [
        appEnvironmentProvider.overrideWithValue(_environment),
        initialLocationProvider.overrideWithValue(_location),
        demoControlsProvider.overrideWithValue(
          DemoControls(
            enter: _environment.isDemo
                ? null
                : () => _switchTo(createDemoEnvironment()),
            // The demo entry point has no live app to return to.
            exit: _environment.isDemo && startedLive
                ? () => _switchTo(widget.initial)
                : null,
          ),
        ),
      ],
      child: const _DevDockApp(),
    );
  }
}

class _DevDockApp extends ConsumerWidget {
  const _DevDockApp();

  @override
  Widget build(BuildContext context, WidgetRef ref) => MaterialApp.router(
    title: 'DevDock',
    debugShowCheckedModeBanner: false,
    theme: buildLightTheme(),
    darkTheme: buildDarkTheme(),
    themeMode: ref.watch(themeModeProvider),
    routerConfig: ref.watch(routerProvider),
  );
}
