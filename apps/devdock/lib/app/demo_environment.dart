import 'package:devdock/app/app_environment.dart';
import 'package:devdock/app/app_secrets.dart';
import 'package:devdock/features/backup/application/backup_files.dart';
import 'package:devdock/features/lock/domain/device_auth.dart';
import 'package:devdock_core/demo.dart';
import 'package:devdock_core/devdock_core.dart';
import 'package:devdock_provider_sdk/devdock_provider_sdk.dart';
import 'package:devdock_provider_sdk/fake.dart';
import 'package:devdock_provider_sdk/transport.dart';
import 'package:devdock_storage/devdock_storage.dart';
import 'package:dio/dio.dart';
import 'package:flutter/services.dart';

/// Everything lives in memory: no files, no keychain, no device unlock and no
/// network. `assets/demo.json` is a copy of `fixtures/demo.json`; a test
/// compares them.
///
/// [wrapHttp] lets tests watch or break the traffic to the fake servers.
Future<AppEnvironment> createDemoEnvironment({
  HttpClientAdapter Function(HttpClientAdapter server)? wrapHttp,
  Clock? clock,
}) async {
  final fixture = await rootBundle.loadString('assets/demo.json', cache: false);
  final data = DemoData(fixture);
  final database = AppDatabase.memory();
  final vault = MemoryVault();
  await seedDemo(database, data);
  // Stands in for signing in: a token only names one of the demo accounts.
  final secrets = AppSecrets(
    ConnectionRepository(database, vault),
    fallback: 'main',
  );
  final server = _DemoServer(data);
  final http = wrapHttp?.call(server) ?? server;
  return AppEnvironment.load(
    mode: AppMode.demo,
    clock: clock ?? FixedClock(data.now),
    database: database,
    vault: vault,
    deviceAuth: FakeDeviceAuth(),
    backupFiles: MemoryBackupFiles(),
    utcOffset: data.utcOffset,
    secrets: secrets,
    providers: ProviderRegistry([
      for (final provider in DemoData.providerNames.keys)
        FakeProvider(
          TransportDeps(secrets: secrets, http: http),
          providerId: provider,
        ),
    ]),
  );
}

/// Sends each request to the fake server of its provider and account.
class _DemoServer implements HttpClientAdapter {
  _DemoServer(this._data);

  final DemoData _data;
  final Map<(String, String), FakeCloud> _clouds = {};

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) {
    final provider = options.uri.host.split('.').first;
    final account = '${options.headers['authorization']}'.split(' ').last;
    final cloud = _clouds[(provider, account)] ??= FakeCloud.demo(
      _data,
      provider,
      account,
    );
    return cloud.fetch(options, requestStream, cancelFuture);
  }

  @override
  void close({bool force = false}) {}
}
