// @summary Encrypted contact-notes sync ACC-11: seals nickname and note JSON with the Recovery Kit backup key, then stores the ciphertext as an opaque backup blob.
// SG:ACC-11 — nicknames and notes sync encrypted between own devices only.
// SG:STA-07 — nickname and private note values round-trip through the encrypted sync payload.
import 'dart:convert';
import 'dart:typed_data';

import 'sg_contacts.dart';
import 'sg_gateway_http.dart';

/// Opaque blob id used for the encrypted contact-notes payload. SG:ACC-11
const String sgContactNotesBlobId = 'sg-contact-notes-v1';

/// A small cap so one malformed blob cannot inflate memory. SG:ACC-11
const int sgContactNotesMaxBytes = 256 * 1024;

typedef SgSealContactNotes =
    Future<Uint8List> Function(String phrase, List<int> payload);
typedef SgOpenContactNotes =
    Future<Uint8List> Function(String phrase, Uint8List archive);

abstract interface class SgContactNotesBackupApi {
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

class SgGatewayContactNotesApi implements SgContactNotesBackupApi {
  SgGatewayContactNotesApi({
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

/// Pushes and merges encrypted nicknames and private notes.
/// SG:ACC-11
class SgContactNotesSync {
  SgContactNotesSync({
    required this.store,
    required this.api,
    required this.seal,
    required this.open,
    this.blobId = sgContactNotesBlobId,
    int Function()? clockMs,
  }) : clockMs = clockMs ?? (() => DateTime.now().millisecondsSinceEpoch);

  final SgContactsStore store;
  final SgContactNotesBackupApi api;
  final SgSealContactNotes seal;
  final SgOpenContactNotes open;
  final String blobId;
  final int Function() clockMs;

  /// Pulls and merges a remote ciphertext first, then uploads the merged
  /// encrypted notes. Returns the number of remote notes merged locally.
  Future<int> sync({
    required String accessToken,
    required String phrase,
  }) async {
    var merged = 0;
    final remote = await api.get(accessToken: accessToken, blobId: blobId);
    if (remote != null && remote.isNotEmpty) {
      if (remote.length > sgContactNotesMaxBytes) {
        throw const FormatException('Contact notes blob is too large');
      }
      final opened = await open(phrase, Uint8List.fromList(remote));
      final decoded = jsonDecode(utf8.decode(opened));
      if (decoded is! Map || decoded['v'] != 1 || decoded['notes'] is! List) {
        throw const FormatException('Contact notes payload is malformed');
      }
      final local = <String, SgContact>{
        for (final contact in await store.list()) contact.username: contact,
      };
      for (final item in (decoded['notes'] as List).whereType<Map>()) {
        final username = item['username'];
        if (username is! String) continue;
        final existing = local[username];
        if (existing == null) continue;
        final updated = item['updated_at_ms'];
        final updatedAtMs = updated is int && updated > 0 ? updated : 0;
        if (updatedAtMs <= existing.notesUpdatedAtMs) continue;
        final nickname = item['nickname'];
        final note = item['note'];
        final cleanNickname = nickname is String && nickname.trim().isNotEmpty
            ? nickname.trim()
            : null;
        final cleanNote = note is String && note.trim().isNotEmpty
            ? note.trim()
            : null;
        await store.updateNotes(
          username: username,
          nickname: cleanNickname,
          privateNote: cleanNote,
          nowMs: updatedAtMs,
        );
        merged++;
      }
    }
    final contacts = await store.list();
    final payload = utf8.encode(
      jsonEncode(<String, Object?>{
        'v': 1,
        'notes': <Map<String, Object?>>[
          for (final contact in contacts)
            if (contact.notesUpdatedAtMs > 0)
              <String, Object?>{
                'username': contact.username,
                'nickname': contact.nickname?.trim(),
                'note': contact.privateNote?.trim(),
                'updated_at_ms': contact.notesUpdatedAtMs,
              },
        ],
      }),
    );
    final archive = await seal(phrase, payload);
    await api.put(accessToken: accessToken, blobId: blobId, bytes: archive);
    return merged;
  }
}
