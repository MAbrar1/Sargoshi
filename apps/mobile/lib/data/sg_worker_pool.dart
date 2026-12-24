// @summary Long-lived worker isolate pool for crypto, database, media and parsing jobs; workers take sendable payloads and never run on the UI isolate.
// SG:ENG-30 — worker isolate pool for crypto, database, media and parsing with reusable per-kind workers.
// SG:PRF-02 — heavy work runs off the UI isolate in worker isolates; Drift also uses NativeDatabase.createInBackground and the FFI bridge isolates its calls.
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sqlite3/sqlite3.dart' as sqlite;

import '../platform/sg_crypto_bridge.dart';

/// Work categories that must never run on the UI isolate.
enum SgWorkerKind { crypto, database, media, parsing }

/// Largest transport or alert frame parsed on the parsing lane.
const int sgWorkerMaxFrameBytes = 64 * 1024;

/// Media chunk size aligned with the gateway upload chunk size (1 MiB).
const int sgWorkerMediaChunkBytes = 1024 * 1024;

int _workerJobId = 0;

/// Worker isolate entry point. Keeps one long-lived isolate per worker and
/// replies to each request on the pool's receive port.
@pragma('vm:entry-point')
void sgWorkerIsolateEntry(SendPort ready) {
  final commands = ReceivePort();
  ready.send(commands.sendPort);
  commands.listen((message) {
    if (message is! Map) return;
    final op = message['op'];
    if (op == 'shutdown') {
      commands.close();
      return;
    }
    final reply = message['reply'];
    if (reply is! SendPort) return;
    final id = message['id'];
    try {
      final result = sgWorkerRunOp('$op', message['payload']);
      reply.send(<Object?, Object?>{'id': id, 'ok': true, 'result': result});
    } on Object catch (error) {
      final detail = error is FormatException
          ? error.message
          : error is ArgumentError
          ? 'argument_error'
          : error.runtimeType.toString();
      reply.send(<Object?, Object?>{'id': id, 'ok': false, 'error': detail});
    }
  });
}

/// Runs one named operation inside a worker isolate.
Object? sgWorkerRunOp(String op, Object? payload) {
  switch (op) {
    case 'parseJson':
      final map = payload as Map<Object?, Object?>;
      return sgParseJsonObject(
        map['bytes'] as Uint8List,
        map['maxBytes'] as int,
      );
    case 'chunkMedia':
      final map = payload as Map<Object?, Object?>;
      return sgChunkMedia(map['bytes'] as Uint8List, map['chunkSize'] as int);
    case 'integrityCheck':
      final map = payload as Map<Object?, Object?>;
      return sgCheckEncryptedIntegrity(
        map['path'] as String,
        map['keyHex'] as String,
      );
    case 'safetyNumber':
      final map = payload as Map<Object?, Object?>;
      return sgSafetyNumberSync(
        map['local'] as String,
        map['remote'] as String,
      );
    case 'isolateId':
      return Isolate.current.hashCode;
    default:
      throw ArgumentError.value(op, 'op', 'Unknown worker operation');
  }
}

/// Strict JSON object parser for worker isolates. Rejects non-objects and
/// oversized frames.
Map<String, Object?> sgParseJsonObject(Uint8List bytes, int maxBytes) {
  if (bytes.length > maxBytes) {
    throw const FormatException('Frame exceeds the worker size limit');
  }
  final decoded = jsonDecode(utf8.decode(bytes));
  if (decoded is! Map<String, dynamic>) {
    throw const FormatException('Frame is not a JSON object');
  }
  return Map<String, Object?>.from(decoded);
}

/// Splits ciphertext bytes into chunks without inspecting or transforming them.
List<Uint8List> sgChunkMedia(Uint8List bytes, int chunkSize) {
  if (chunkSize < 1) {
    throw ArgumentError.value(chunkSize, 'chunkSize', 'Must be positive');
  }
  if (bytes.isEmpty) return <Uint8List>[];
  final chunks = <Uint8List>[];
  for (var offset = 0; offset < bytes.length; offset += chunkSize) {
    final end = offset + chunkSize > bytes.length
        ? bytes.length
        : offset + chunkSize;
    chunks.add(Uint8List.fromList(bytes.sublist(offset, end)));
  }
  return chunks;
}

final RegExp _sqlCipherHexPattern = RegExp(r'^[0-9a-f]{64}$');

/// Runs `PRAGMA integrity_check` on an encrypted database file inside a worker.
/// Returns false for missing files, wrong keys and corrupt databases.
bool sgCheckEncryptedIntegrity(String path, String keyHex) {
  if (!_sqlCipherHexPattern.hasMatch(keyHex)) return false;
  if (!File(path).existsSync()) return false;
  sqlite.Database? db;
  try {
    db = sqlite.sqlite3.open(path);
    db.execute('PRAGMA key = "x\'$keyHex\'"');
    final rows = db.select('PRAGMA integrity_check');
    return rows.length == 1 &&
        rows.first.values.length == 1 &&
        rows.first.values.first == 'ok';
  } on sqlite.SqliteException {
    return false;
  } finally {
    db?.close();
  }
}

class _SgWorker {
  _SgWorker(this.kind);

  final SgWorkerKind kind;
  final ReceivePort _receive = ReceivePort();
  final Map<int, Completer<Object?>> _pending = <int, Completer<Object?>>{};
  SendPort? _commands;
  Isolate? _isolate;
  bool _disposed = false;

  Future<void> start() async {
    final ready = Completer<void>();
    _receive.listen((message) {
      if (message is SendPort) {
        _commands = message;
        if (!ready.isCompleted) ready.complete();
        return;
      }
      if (message is Map) {
        final id = message['id'];
        final idValue = id is int ? id : -1;
        final completer = _pending.remove(idValue);
        if (completer == null) return;
        if (message['ok'] == true) {
          completer.complete(message['result']);
        } else {
          completer.completeError(
            StateError(message['error'] as String? ?? 'worker_error'),
          );
        }
      }
    });
    _isolate = await Isolate.spawn(
      sgWorkerIsolateEntry,
      _receive.sendPort,
      debugName: 'sg-worker-${kind.name}',
    );
    await ready.future;
  }

  int get pending => _pending.length;

  Future<T> call<T>(String op, Object? payload) {
    if (_disposed) {
      return Future<T>.error(StateError('Worker is disposed'));
    }
    final id = _workerJobId++;
    final completer = Completer<Object?>();
    _pending[id] = completer;
    _commands!.send(<String, Object?>{
      'id': id,
      'op': op,
      'payload': payload,
      'reply': _receive.sendPort,
    });
    return completer.future.then((value) => value as T);
  }

  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    _commands?.send(<String, Object?>{'op': 'shutdown'});
    _isolate?.kill(priority: Isolate.immediate);
    _isolate = null;
    for (final completer in _pending.values) {
      if (!completer.isCompleted) {
        completer.completeError(StateError('Worker pool was disposed'));
      }
    }
    _pending.clear();
    _receive.close();
  }
}

/// Pool of long-lived worker isolates. Each kind keeps up to [workersPerKind]
/// isolates; jobs of one kind go to the least busy worker. Every call carries
/// only sendable bytes or strings and returns after the worker replies.
class SgWorkerPool {
  SgWorkerPool({this.workersPerKind = 2}) {
    if (workersPerKind < 1) {
      throw ArgumentError.value(
        workersPerKind,
        'workersPerKind',
        'Must be at least 1',
      );
    }
  }

  final int workersPerKind;
  final Map<SgWorkerKind, List<_SgWorker>> _workers =
      <SgWorkerKind, List<_SgWorker>>{};
  bool _disposed = false;

  bool get isDisposed => _disposed;

  Future<_SgWorker> _workerFor(SgWorkerKind kind) async {
    final list = _workers.putIfAbsent(kind, () => <_SgWorker>[]);
    if (list.length < workersPerKind) {
      final worker = _SgWorker(kind);
      await worker.start();
      list.add(worker);
      return worker;
    }
    var best = list.first;
    for (final candidate in list.skip(1)) {
      if (candidate.pending < best.pending) best = candidate;
    }
    return best;
  }

  Future<T> _call<T>(SgWorkerKind kind, String op, Object? payload) async {
    if (_disposed) {
      throw StateError('Worker pool is disposed');
    }
    final worker = await _workerFor(kind);
    if (_disposed) {
      throw StateError('Worker pool is disposed');
    }
    return worker.call<T>(op, payload);
  }

  /// Number of live worker isolates for [kind].
  int workerCount(SgWorkerKind kind) => _workers[kind]?.length ?? 0;

  /// Parses a UTF-8 JSON object frame on the parsing workers.
  Future<Map<String, Object?>> parseJsonObject(
    Uint8List bytes, {
    int maxBytes = sgWorkerMaxFrameBytes,
  }) {
    return _call<Map<String, Object?>>(SgWorkerKind.parsing, 'parseJson', <
      String,
      Object?
    >{
      'bytes': bytes,
      'maxBytes': maxBytes,
    });
  }

  /// Splits ciphertext bytes into fixed-size media chunks on the media workers.
  Future<List<Uint8List>> chunkMedia(
    Uint8List bytes, {
    int chunkSize = sgWorkerMediaChunkBytes,
  }) {
    return _call<List<Uint8List>>(SgWorkerKind.media, 'chunkMedia', <
      String,
      Object?
    >{
      'bytes': bytes,
      'chunkSize': chunkSize,
    });
  }

  /// Runs `PRAGMA integrity_check` on an encrypted file on the database workers.
  Future<bool> checkDatabaseIntegrity({
    required String path,
    required String keyHex,
  }) {
    return _call<bool>(SgWorkerKind.database, 'integrityCheck', <
      String,
      Object?
    >{
      'path': path,
      'keyHex': keyHex,
    });
  }

  /// Computes the safety number with the Rust core on the crypto workers.
  Future<String> safetyNumber({
    required String localQrPayload,
    required String remoteQrPayload,
  }) {
    return _call<String>(SgWorkerKind.crypto, 'safetyNumber', <
      String,
      Object?
    >{
      'local': localQrPayload,
      'remote': remoteQrPayload,
    });
  }

  /// Identity hash of the worker isolate that serves [kind]; used by tests
  /// and diagnostics to prove work is off the calling isolate.
  Future<int> workerIsolateId(SgWorkerKind kind) {
    return _call<int>(kind, 'isolateId', null);
  }

  /// Stops every worker and refuses new jobs.
  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    final all = _workers.values.expand((list) => list).toList(growable: false);
    _workers.clear();
    await Future.wait<void>(all.map((worker) => worker.dispose()));
  }
}

final sgWorkerPoolProvider = Provider<SgWorkerPool>((ref) {
  final pool = SgWorkerPool();
  ref.onDispose(pool.dispose);
  return pool;
});
