import 'package:devdock/app/app_environment.dart';
import 'package:devdock/app/demo_environment.dart';
import 'package:devdock/app/providers.dart';
import 'package:devdock/app/router.dart';
import 'package:devdock/features/lock/presentation/lock_guard.dart';
import 'package:devdock/features/settings/application/settings_controller.dart';
import 'package:devdock/ui/theme/app_theme.dart';
import 'package:devdock_storage/devdock_storage.dart';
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

  bool _switching = false;

  Future<void> _switchTo(Future<AppEnvironment> Function() load) async {
    if (_switching) return;
    _switching = true;
    try {
      final next = await load();
      if (!mounted) return;
      final previous = _environment;
      setState(() {
        _environment = next;
        _location = startLocation;
        _generation++;
      });
      if (previous.isDemo) {
        // After the old scope is gone.
        WidgetsBinding.instance.addPostFrameCallback(
          (_) => previous.database.close(),
        );
      }
    } finally {
      _switching = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final startedLive = !widget.initial.isDemo;
    return ProviderScope(
      key: ValueKey(_generation),
      // The transport already retries reads. Another layer would only repeat
      // requests and hide the error.
      retry: (_, _) => null,
      overrides: [
        appEnvironmentProvider.overrideWithValue(_environment),
        initialLocationProvider.overrideWithValue(_location),
        demoControlsProvider.overrideWithValue(
          DemoControls(
            enter: _environment.isDemo
                ? null
                : () => _switchTo(createDemoEnvironment),
            // The demo entry point has no live app to return to.
            exit: _environment.isDemo && startedLive
                ? () => _switchTo(widget.initial.reload)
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
    themeMode: switch (ref.watch(
      settingsProvider.select((s) => s.appearance),
    )) {
      AppearanceMode.dark => ThemeMode.dark,
      AppearanceMode.light => ThemeMode.light,
      AppearanceMode.system => ThemeMode.system,
    },
    builder: (context, child) => LockGuard(child: child!),
    routerConfig: ref.watch(routerProvider),
  );
}
