import 'package:devdock/app/bootstrap.dart';
import 'package:devdock/app/demo_environment.dart';

/// Demo entry point. Uses only local, deterministic data.
void main() => bootstrap(createDemoEnvironment);
