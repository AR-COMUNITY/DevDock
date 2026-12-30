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

  Future<void> rename(WorkspaceId id, String name) async {
    await _repository.rename(id, name);
    await reload();
  }

  /// Deletes the local data only. Without any workspace left, the router goes
  /// back to setup.
  Future<void> delete(WorkspaceId id) async {
    await _repository.delete(id);
    await reload();
  }

  Future<void> reload() async {
    final all = await _repository.all();
    if (ref.mounted) state = all;
  }
}
