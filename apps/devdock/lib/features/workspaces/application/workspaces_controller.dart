import 'package:devdock/app/providers.dart';
import 'package:devdock_core/devdock_core.dart';
import 'package:devdock_storage/devdock_storage.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final workspacesProvider =
    NotifierProvider<WorkspacesController, List<Workspace>>(
      WorkspacesController.new,
    );

class WorkspacesController extends Notifier<List<Workspace>> {
  WorkspaceRepository get _repository =>
      WorkspaceRepository(ref.read(databaseProvider), ref.read(clockProvider));

  @override
  List<Workspace> build() => ref.watch(appEnvironmentProvider).workspaces;

  /// Throws a [StorageFailure] when the name cannot be used.
  Future<Workspace> create(String name) async {
    final workspace = await _repository.create(name);
    await reload();
    return workspace;
  }

  Future<void> reload() async {
    final all = await _repository.all();
    if (ref.mounted) state = all;
  }
}
