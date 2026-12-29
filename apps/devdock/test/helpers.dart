import 'package:devdock/app/app.dart';
import 'package:devdock/app/app_environment.dart';
import 'package:devdock/app/demo_environment.dart';
import 'package:devdock/app/providers.dart';
import 'package:devdock/app/shell/app_shell.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void setWindow(WidgetTester tester, Size size) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.reset);
}

Future<void> pumpHost(
  WidgetTester tester, {
  AppEnvironment? environment,
  String? location,
}) async {
  await tester.pumpWidget(
    DevDockHost(
      initial: environment ?? createDemoEnvironment(),
      initialLocation: location,
    ),
  );
  await tester.pumpAndSettle();
}

ProviderContainer containerOf(WidgetTester tester) => ProviderScope.containerOf(
  tester.element(find.byType(Navigator).first),
  listen: false,
);

String currentPath(WidgetTester tester) =>
    containerOf(tester)
        .read(routerProvider)
        .routerDelegate
        .currentConfiguration
        .uri
        .path;

final shell = find.byType(AppShell);
