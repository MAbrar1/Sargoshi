// @summary Pure-Dart database key bytes: fixed 256-bit length, transient SQLCipher hex output and zeroize on release.
// SG:ENG-27 — raw database key type shared by the platform key stores, runtime and isolated writer tooling without Flutter imports.
import 'dart:math';
import 'dart:typed_data';

/// Length of the raw SQLCipher key in bytes.
const int sgDatabaseKeyLength = 32;

/// Raw 256-bit database key held in memory and zeroized when released.
class SgDatabaseKey {
  SgDatabaseKey(Uint8List bytes) : _bytes = Uint8List.fromList(bytes) {
    if (bytes.length != sgDatabaseKeyLength) {
      throw ArgumentError('Database key must be $sgDatabaseKeyLength bytes');
    }
  }

  /// Creates a fresh random database key from the platform CSPRNG.
  factory SgDatabaseKey.generate([Random? random]) {
    final source = random ?? Random.secure();
    final bytes = Uint8List(sgDatabaseKeyLength);
    for (var index = 0; index < bytes.length; index++) {
      bytes[index] = source.nextInt(256);
    }
    return SgDatabaseKey(bytes);
  }

  /// Parses 64 lowercase or uppercase hex characters into a key.
  factory SgDatabaseKey.fromHex(String hex) {
    if (!RegExp(r'^[0-9a-fA-F]{64}$').hasMatch(hex)) {
      throw const FormatException('Database key hex must be 64 hex characters');
    }
    final bytes = Uint8List(sgDatabaseKeyLength);
    for (var index = 0; index < bytes.length; index++) {
      bytes[index] = int.parse(hex.substring(index * 2, index * 2 + 2), radix: 16);
    }
    return SgDatabaseKey(bytes);
  }

  final Uint8List _bytes;
  bool _disposed = false;

  bool get isDisposed => _disposed;

  /// Builds the SQLCipher raw-key hex value. The string is transient because
  /// Dart strings cannot be zeroized; callers must not store or log it.
  String toSqlCipherKeyHex() {
    if (_disposed) {
      throw StateError('Database key was already zeroized');
    }
    final buffer = StringBuffer();
    for (final byte in _bytes) {
      buffer.write(byte.toRadixString(16).padLeft(2, '0'));
    }
    return buffer.toString();
  }

  /// A copy for wrapping in a backup operation. The caller must zeroize it.
  Uint8List copyBytes() {
    if (_disposed) {
      throw StateError('Database key was already zeroized');
    }
    return Uint8List.fromList(_bytes);
  }

  /// Overwrites the key bytes. Later uses throw.
  void zeroize() {
    if (_disposed) return;
    _bytes.fillRange(0, _bytes.length, 0);
    _disposed = true;
  }
}
