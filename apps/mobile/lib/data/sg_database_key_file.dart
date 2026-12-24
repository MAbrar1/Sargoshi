// @summary Desktop file fallback for the database key store: owner-only key file in the app support directory, used where no Android Keystore exists.
// SG:ENG-27 — the fallback creates a random 256-bit SQLCipher key and keeps it in a chmod 600 file; documented in DECISIONS.md D-70.
// SG:PRF-05 — the key file lives beside the encrypted database and is never logged.
import 'dart:io';

import '../platform/sg_database_key.dart';

/// Desktop fallback for Linux builds without an Android Keystore. The key file
/// lives in the app support directory with owner-only permissions.
class FileSgDatabaseKeyStore implements SgDatabaseKeyStore {
  FileSgDatabaseKeyStore(this.directory);

  final Directory directory;

  File get keyFile =>
      File('${directory.path}${Platform.pathSeparator}database.key');

  File get _stagingFile =>
      File('${directory.path}${Platform.pathSeparator}database.key.tmp');

  @override
  Future<SgDatabaseKey> loadOrCreateKey() async {
    final file = keyFile;
    if (await file.exists()) {
      final bytes = await file.readAsBytes();
      if (bytes.length != sgDatabaseKeyLength) {
        bytes.fillRange(0, bytes.length, 0);
        throw StateError('Stored database key file is invalid');
      }
      return SgDatabaseKey(bytes);
    }
    final key = SgDatabaseKey.generate();
    await saveKey(key);
    return key;
  }

  @override
  Future<void> saveKey(SgDatabaseKey key) async {
    await directory.create(recursive: true);
    final bytes = key.copyBytes();
    final staging = _stagingFile;
    try {
      if (await staging.exists()) await staging.delete();
      await staging.create(exclusive: true);
      await staging.writeAsBytes(bytes, flush: true);
      if (!Platform.isWindows) {
        final chmod = await Process.run('chmod', <String>['600', staging.path]);
        if (chmod.exitCode != 0) {
          throw StateError('Could not restrict database key file permissions');
        }
      }
      if (await keyFile.exists()) await keyFile.delete();
      await staging.rename(keyFile.path);
    } finally {
      bytes.fillRange(0, bytes.length, 0);
      if (await staging.exists()) {
        try {
          await staging.delete();
        } on FileSystemException {
          // The staging file is harmless after a failed save.
        }
      }
    }
  }
}
