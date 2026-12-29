import 'package:devdock/app/app_environment.dart';
import 'package:devdock/app/bootstrap.dart';

/// Live entry point. Starts empty: there is no saved workspace yet.
void main() => bootstrap(AppEnvironment.live);
