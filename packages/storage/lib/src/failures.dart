enum StorageError {
  /// Empty or too long.
  invalidName,
  nameTaken,
  notFound,

  /// The connection of a resource is not a member of the workspace.
  crossWorkspace,

  /// Still linked to a project.
  inUse,

  /// The file was written by a newer version of the app.
  newerSchema,
}

/// Carries only a code, so it is safe to log.
final class StorageFailure implements Exception {
  const StorageFailure(this.error);

  final StorageError error;

  @override
  String toString() => 'StorageFailure(${error.name})';
}
