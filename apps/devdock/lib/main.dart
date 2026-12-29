import 'package:devdock/app/bootstrap.dart';
import 'package:devdock/app/live_environment.dart';

/// Live entry point. Starts empty until the first workspace is saved.
void main() => bootstrap(createLiveEnvironment);
