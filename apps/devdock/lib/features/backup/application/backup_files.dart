import 'dart:typed_data';

/// Lets the person choose where a backup goes and where it comes from.
abstract interface class BackupFiles {
  /// False when canceled.
  Future<bool> save(String name, Uint8List bytes);

  /// Null when canceled. Files over [maxBytes] come back as one byte more than
  /// that, so they are refused without being read completely.
  Future<Uint8List?> open({required int maxBytes});
}

/// Keeps the last backup in memory. For the demo and tests.
class MemoryBackupFiles implements BackupFiles {
  Uint8List? file;
  String? name;
  bool cancel = false;

  @override
  Future<bool> save(String name, Uint8List bytes) async {
    if (cancel) return false;
    this.name = name;
    file = bytes;
    return true;
  }

  @override
  Future<Uint8List?> open({required int maxBytes}) async =>
      cancel ? null : file;
}
