// @summary Server-backed chat state sync: seals pin, mute, archive, mark-as-unread and drafts with the Recovery Kit key and stores the ciphertext as an opaque backup blob.
// SG:ORG-01 — pin, mute and archive changes sync across devices and survive a server refresh.
// SG:ORG-07 — mark-as-unread syncs across devices.
// SG:MSG-05 — drafts with cursor, selection, reply target and attachments sync encrypted across devices.
import 'dart:convert';

import 'package:drift/drift.dart';

import 'sg_chat_list_models.dart';
import 'sg_database.dart';
import 'sg_gateway_http.dart';

/// Opaque blob id used for the encrypted chat-state payload. SG:ORG-01
const String sgChatStateBlobId = 'sg-chat-state-v1';

/// Cap so one malformed blob cannot inflate memory. SG:ORG-01
const int sgChatStateMaxBytes = 512 * 1024;

typedef SgSealChatState =
    Future<Uint8List> Function(String phrase, List<int> payload);
typedef SgOpenChatState =
    Future<Uint8List> Function(String phrase, Uint8List archive);

abstract interface class SgChatStateBackupApi {
  Future<void> put({
    required String accessToken,
    required String blobId,
    required List<int> bytes,
  });

  Future<List<int>?> get({
    required String accessToken,
    required String blobId,
  });

  void close();
}

class SgGatewayChatStateApi implements SgChatStateBackupApi {
  SgGatewayChatStateApi({
    Uri? baseUri,
    Duration timeout = const Duration(seconds: 20),
  }) : _http = SgGatewayHttp(baseUri: baseUri, timeout: timeout);

  final SgGatewayHttp _http;

  @override
  Future<void> put({
    required String accessToken,
    required String blobId,
    required List<int> bytes,
  }) => _http.putBytes(
    '/v1/backup/blobs/${Uri.encodeComponent(blobId)}',
    token: accessToken,
    bytes: bytes,
  );

  @override
  Future<List<int>?> get({
    required String accessToken,
    required String blobId,
  }) => _http.getBytes(
    '/v1/backup/blobs/${Uri.encodeComponent(blobId)}',
    token: accessToken,
  );

  @override
  void close() => _http.close();
}

/// Pulls remote chat state and drafts, merges newer rows locally by
/// `updated_at_ms`, then uploads the merged encrypted payload.
class SgChatStateSync {
  SgChatStateSync({
    required this.openDatabase,
    required this.api,
    required this.seal,
    required this.open,
    this.blobId = sgChatStateBlobId,
    int Function()? clockMs,
  }) : clockMs = clockMs ?? (() => DateTime.now().millisecondsSinceEpoch);

  final Future<SgDatabase> Function() openDatabase;
  final SgChatStateBackupApi api;
  final SgSealChatState seal;
  final SgOpenChatState open;
  final String blobId;
  final int Function() clockMs;

  /// Returns the number of remote chat states and drafts merged locally.
  Future<int> sync({
    required String accessToken,
    required String phrase,
  }) async {
    final db = await openDatabase();
    var merged = 0;
    final remote = await api.get(accessToken: accessToken, blobId: blobId);
    if (remote != null && remote.isNotEmpty) {
      if (remote.length > sgChatStateMaxBytes) {
        throw const FormatException('Chat state blob is too large');
      }
      final opened = await open(phrase, Uint8List.fromList(remote));
      final decoded = jsonDecode(utf8.decode(opened));
      if (decoded is! Map || decoded['v'] != 1) {
        throw const FormatException('Chat state payload is malformed');
      }
      final states = <SgSyncedChatState>[];
      final rawStates = decoded['states'];
      if (rawStates is List) {
        for (final item in rawStates.whereType<Map>()) {
          final entry = SgSyncedChatState.fromJson(item.cast<String, Object?>());
          if (entry != null) states.add(entry);
        }
      }
      final drafts = <SgSyncedDraft>[];
      final rawDrafts = decoded['drafts'];
      if (rawDrafts is List) {
        for (final item in rawDrafts.whereType<Map>()) {
          final entry = SgSyncedDraft.fromJson(item.cast<String, Object?>());
          if (entry != null) drafts.add(entry);
        }
      }
      await db.transaction(() async {
        for (final entry in states) {
          final local = await db.chatById(entry.chatId);
          if (local == null) continue;
          if (entry.updatedAtMs <= local.stateUpdatedAtMs) continue;
          await (db.update(db.chats)..where((t) => t.id.equals(entry.chatId)))
              .write(
                ChatsCompanion(
                  pinnedAt: Value(
                    entry.pinned ? entry.updatedAtMs : null,
                  ),
                  pinOrder: Value(entry.pinned ? entry.pinOrder : 0),
                  muteUntilMs: Value(entry.muteUntilMs),
                  muteUntilRead: Value(entry.muteUntilRead),
                  archived: Value(entry.archived),
                  markedUnread: Value(entry.markedUnread),
                  stateUpdatedAtMs: Value(entry.updatedAtMs),
                ),
              );
          merged++;
        }
        for (final entry in drafts) {
          final local = await db.chatById(entry.chatId);
          if (local == null) continue;
          final localDraft = await db.composerDraft(entry.chatId);
          final localAt = localDraft?.updatedAt ?? 0;
          if (entry.updatedAtMs <= localAt) continue;
          if (entry.text.trim().isEmpty) {
            await db.clearComposerDraft(entry.chatId);
          } else {
            await db.saveComposerDraft(
              chatId: entry.chatId,
              text: entry.text,
              replyToId: entry.replyToId,
              attachmentsJson: jsonEncode(entry.attachments),
              nowMs: entry.updatedAtMs,
              cursorOffset: entry.cursorOffset,
              selectionBase: entry.selectionBase,
              selectionExtent: entry.selectionExtent,
            );
          }
          merged++;
        }
      });
    }
    await _upload(db, accessToken: accessToken, phrase: phrase);
    return merged;
  }

  Future<void> _upload(
    SgDatabase db, {
    required String accessToken,
    required String phrase,
  }) async {
    final chatRows = await db.select(db.chats).get();
    final draftRows = await db.select(db.composerJournals).get();
    draftRows.sort((a, b) => a.chatId.compareTo(b.chatId));
    final payload = utf8.encode(
      jsonEncode(<String, Object?>{
        'v': 1,
        'synced_at_ms': clockMs(),
        'states': <Map<String, Object?>>[
          for (final row in chatRows)
            if (row.stateUpdatedAtMs > 0)
              SgSyncedChatState(
                chatId: row.id,
                pinned: row.pinnedAt != null,
                pinOrder: row.pinOrder,
                muteUntilMs: row.muteUntilMs,
                muteUntilRead: row.muteUntilRead,
                archived: row.archived,
                markedUnread: row.markedUnread,
                updatedAtMs: row.stateUpdatedAtMs,
              ).toJson(),
        ],
        'drafts': <Map<String, Object?>>[
          for (final row in draftRows)
            SgSyncedDraft(
              chatId: row.chatId,
              text: row.body,
              replyToId: row.replyToId,
              attachments: _decodeAttachments(row.attachmentsJson),
              cursorOffset: row.cursorOffset,
              selectionBase: row.selectionBase,
              selectionExtent: row.selectionExtent,
              updatedAtMs: row.updatedAt,
            ).toJson(),
        ],
      }),
    );
    final archive = await seal(phrase, payload);
    await api.put(accessToken: accessToken, blobId: blobId, bytes: archive);
  }

  static List<String> _decodeAttachments(String json) {
    try {
      final decoded = jsonDecode(json);
      if (decoded is List) return decoded.whereType<String>().toList();
    } on FormatException {
      // A malformed attachments list syncs as empty; the draft text stays.
    }
    return const <String>[];
  }
}
