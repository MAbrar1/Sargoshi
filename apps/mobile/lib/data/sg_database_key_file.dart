// @summary Desktop file fallback for the database key store: owner-only key file in the app support directory, used where no Android Keystore exists.
// SG:ENG-27 — the fallback creates a random 256-bit SQLCipher key and keeps it in a chmod 600 file; documented in DECISIONS.md D-70.
// SG:PRF-05 — the key file lives beside the encrypted database and is never logged.
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import '../platform/sg_database_key.dart';

/// Desktop fallback for Linux builds without an Android Keystore. The key file
/// lives in the app support directory with owner-only permissions.
class FileSgDatabaseKeyStore implements SgDatabaseKeyStore {
  FileSgDatabaseKeyStore(this.directory);

  final Directory directory;

  File get keyFile =>
      File('${directory.path}${Platform.pathSeparator}database.key');

  @override
  Future<SgDatabaseKey> loadOrCreateKey() async {
    final file = keyFile;
    if (await file.exists()) {
      final bytes = await file.readAsBytes();
      if (bytes.length != sgDatabaseKeyLength) {
        throw StateError('Stored database key file is invalid');
      }
      return SgDatabaseKey(bytes);
    }
    await directory.create(recursive: true);
    final random = Random.secure();
    final bytes = Uint8List(sgDatabaseKeyLength);
    for (var index = 0; index < bytes.length; index++) {
      bytes[index] = random.nextInt(256);
    }
    await file.create(exclusive: true);
    await file.writeAsBytes(bytes, flush: true);
    if (!Platform.isWindows) {
      final chmod = await Process.run('chmod', <String>['600', file.path]);
      if (chmod.exitCode != 0) {
        bytes.fillRange(0, bytes.length, 0);
        throw StateError('Could not restrict database key file permissions');
      }
    }
    return SgDatabaseKey(bytes);
  }
}
