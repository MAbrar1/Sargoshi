// @summary Test worker for PRF-05: opens the encrypted database and writes outgoing messages in a loop until the parent kills it.
// SG:PRF-05 — the kill-during-write test kills this process with SIGKILL while it writes outbox transactions.
import 'dart:io';
import 'dart:typed_data';

import 'package:sargoshi/data/sg_database.dart';
import 'package:sargoshi/data/sg_database_key.dart';

Future<void> main(List<String> args) async {
  if (args.length < 3) {
    stderr.writeln('usage: kill_write_worker.dart <db> <key-hex> <worker-id>');
    exitCode = 2;
    return;
  }
  final path = args[0];
  final hex = args[1];
  final worker = args[2];
  if (hex.length != sgDatabaseKeyLength * 2) {
    stderr.writeln('invalid test key');
    exitCode = 2;
    return;
  }
  final keyBytes = Uint8List(sgDatabaseKeyLength);
  for (var index = 0; index < sgDatabaseKeyLength; index++) {
    keyBytes[index] = int.parse(
      hex.substring(index * 2, index * 2 + 2),
      radix: 16,
    );
  }
  final key = SgDatabaseKey(keyBytes);
  final db = SgDatabase(sgOpenEncryptedExecutor(File(path), key));
  await db.cipherVersion();
  final payload = Uint8List.fromList(<int>[1, 2, 3, 4, 5, 6, 7, 8]);
  // One committed baseline row so kills always land during later writes.
  await db.writeOutgoingMessage(
    id: '$worker-base',
    chatId: 'chat-$worker',
    payload: payload,
    nowMs: DateTime.now().millisecondsSinceEpoch,
  );
  stdout.writeln('ready');
  await stdout.flush();
  var index = 0;
  while (true) {
    final id = '$worker-$index';
    await db.writeOutgoingMessage(
      id: id,
      chatId: 'chat-$worker',
      payload: payload,
      nowMs: DateTime.now().millisecondsSinceEpoch,
    );
    index++;
  }
}
