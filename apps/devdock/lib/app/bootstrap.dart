import 'dart:async';

import 'package:devdock/app/app.dart';
import 'package:devdock/app/app_environment.dart';
import 'package:devdock/ui/theme/app_theme.dart';
import 'package:devdock/ui/theme/tokens.dart';
import 'package:devdock/features/errors/presentation/error_screens.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

typedef EnvironmentFactory = FutureOr<AppEnvironment> Function();

void bootstrap(EnvironmentFactory createEnvironment) {
  WidgetsFlutterBinding.ensureInitialized();
  installErrorHandlers();
  registerFontLicense();
  runApp(BootstrapGate(createEnvironment: createEnvironment));
}

/// Geist is under the OFL, which asks for the license to ship with the font.
void registerFontLicense() => LicenseRegistry.addLicense(() async* {
  yield LicenseEntryWithLineBreaks(const [
    'Geist',
    'Geist Mono',
  ], await rootBundle.loadString('assets/fonts/OFL.txt'));
});

/// Keeps error details out of release output: they may hold remote data.
void installErrorHandlers() {
  FlutterError.onError = (details) {
    if (kReleaseMode) {
      _reportType(details.exception);
    } else {
      FlutterError.presentError(details);
    }
  };
  PlatformDispatcher.instance.onError = (error, stack) {
    if (kReleaseMode) {
      _reportType(error);
    } else {
      debugPrint('Uncaught ${error.runtimeType}: $error\n$stack');
    }
    return true;
  };
  ErrorWidget.builder = (_) => const PanelError();
}

void _reportType(Object error) =>
    debugPrint('DevDock error: ${error.runtimeType}');

/// Creates the environment and offers a retry when that fails.
class BootstrapGate extends StatefulWidget {
  const BootstrapGate({required this.createEnvironment, super.key});

  final EnvironmentFactory createEnvironment;

  @override
  State<BootstrapGate> createState() => _BootstrapGateState();
}

class _BootstrapGateState extends State<BootstrapGate> {
  late Future<AppEnvironment> _environment = _create();

  // `async` also turns a synchronous throw into a failed future.
  Future<AppEnvironment> _create() async => await widget.createEnvironment();

  @override
  Widget build(BuildContext context) => FutureBuilder<AppEnvironment>(
    future: _environment,
    builder: (context, snapshot) {
      if (snapshot.connectionState != ConnectionState.done) {
        return ColoredBox(color: AppColors.dark.background);
      }
      if (snapshot.data case final environment? when !snapshot.hasError) {
        return DevDockHost(initial: environment);
      }
      return MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: buildDarkTheme(),
        home: BootstrapErrorScreen(
          onRetry: () => setState(() {
            _environment = _create();
          }),
        ),
      );
    },
  );
}
