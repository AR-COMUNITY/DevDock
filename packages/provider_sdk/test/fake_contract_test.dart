import 'package:devdock_provider_sdk/devdock_provider_sdk.dart';
import 'package:devdock_provider_sdk/fake.dart';
import 'package:devdock_provider_testing/devdock_provider_testing.dart';

void main() => runProviderContract(
  'fake',
  ProviderContract(
    create: FakeProvider.new,
    server: FakeCloud.new,
    origin: Uri.parse('https://fake.devdock.invalid'),
    accountId: '7',
    resourceIds: const {'101', '102', '103'},
    target: const ResourceRef(kind: 'project', remoteId: '101'),
    write: ContractWrite(
      operation: FakeProvider.edit,
      values: const {'note': 'edited-value'},
      editElsewhere: (server) =>
          (server as FakeCloud).edit('101', 'region', 'iad1'),
    ),
  ),
);
