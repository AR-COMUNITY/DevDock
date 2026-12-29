import 'dart:typed_data';

import 'package:devdock/features/backup/application/backup_files.dart';
import 'package:file_selector/file_selector.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// System file dialogs. No storage permission is needed on any platform.
class OsBackupFiles implements BackupFiles {
  const OsBackupFiles();

  /// file_selector cannot save on Android, see MainActivity.kt.
  static const _channel = MethodChannel('devdock/backup');

  static const _json = XTypeGroup(
    label: 'DevDock backup',
    extensions: ['json'],
    mimeTypes: ['application/json'],
    uniformTypeIdentifiers: ['public.json'],
  );

  @override
  Future<bool> save(String name, Uint8List bytes) async {
    if (defaultTargetPlatform == TargetPlatform.android) {
      return await _channel.invokeMethod<bool>('save', {
            'name': name,
            'bytes': bytes,
          }) ??
          false;
    }
    final location = await getSaveLocation(
      suggestedName: name,
      acceptedTypeGroups: const [_json],
    );
    if (location == null) return false;
    await XFile.fromData(
      bytes,
      name: name,
      mimeType: 'application/json',
    ).saveTo(location.path);
    return true;
  }

  @override
  Future<Uint8List?> open({required int maxBytes}) async {
    // Android file providers often report .json as text or binary, so the
    // content decides there, not the type.
    final file = await openFile(
      acceptedTypeGroups: defaultTargetPlatform == TargetPlatform.android
          ? const []
          : const [_json],
    );
    if (file == null) return null;
    final bytes = BytesBuilder(copy: false);
    await for (final chunk in file.openRead()) {
      bytes.add(chunk);
      if (bytes.length > maxBytes) {
        return Uint8List.sublistView(bytes.takeBytes(), 0, maxBytes + 1);
      }
    }
    return bytes.takeBytes();
  }
}
