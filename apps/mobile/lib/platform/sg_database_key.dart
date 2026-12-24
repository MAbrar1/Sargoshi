// @summary Database encryption key custody on the platform boundary: Android Keystore channel store plus the shared key bytes type, without disk access.
// SG:ENG-27 — the 256-bit SQLCipher key is created and wrapped by the Android Keystore; Dart receives only the raw bytes and zeroizes them on release.
// SG:PRF-05 — the key never appears in logs, errors or plain files on Android; the desktop fallback lives in data/sg_database_key_file.dart.
import 'package:flutter/services.dart';

import '../data/sg_database_key.dart';

export '../data/sg_database_key.dart';

/// Loads the device database key or creates it on first use.
abstract interface class SgDatabaseKeyStore {
  Future<SgDatabaseKey> loadOrCreateKey();

  /// Replaces the stored key after a rotation or recovery handoff.
  Future<void> saveKey(SgDatabaseKey key);
}

/// Android Keystore backed store. The host wraps the raw key with an AES-GCM
/// Keystore key and keeps only the wrapped bytes in private preferences.
class MethodChannelSgDatabaseKeyStore implements SgDatabaseKeyStore {
  const MethodChannelSgDatabaseKeyStore();

  static const MethodChannel _channel = MethodChannel('app.sargoshi/platform');

  @override
  Future<SgDatabaseKey> loadOrCreateKey() async {
    final raw = await _channel.invokeMethod<Uint8List>(
      'loadOrCreateDatabaseKey',
    );
    if (raw == null || raw.length != sgDatabaseKeyLength) {
      throw StateError('Android host returned an invalid database key');
    }
    return SgDatabaseKey(raw);
  }

  @override
  Future<void> saveKey(SgDatabaseKey key) async {
    final copy = key.copyBytes();
    try {
      await _channel.invokeMethod<void>('saveDatabaseKey', copy);
    } finally {
      copy.fillRange(0, copy.length, 0);
    }
  }
}
