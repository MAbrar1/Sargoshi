// @summary Test doubles for contacts: recording contacts API, in-memory encrypted-store stand-in and service builder.
// SG:ACC-02 — safe preview and local contact add tests.
// SG:ACC-14 — rotating contact link and revoke tests.
// SG:GRW-03 — invite link and deep link tests.
import 'dart:typed_data';

import 'package:sargoshi/data/sg_contacts.dart';

class FakeContactsApi implements SgContactsApi {
  final Map<String, SgContactPreview> previews = <String, SgContactPreview>{
    'ali_123': const SgContactPreview(
      username: 'ali_123',
      displayName: 'Ali Raza',
    ),
    'sara_k': const SgContactPreview(
      username: 'sara_k',
      displayName: 'Sara Khan',
    ),
  };
  final Map<String, SgContactPreview> tokenPreviews = <String, SgContactPreview>{
    'validtoken1234567890': const SgContactPreview(
      username: 'ali_123',
      displayName: 'Ali Raza',
    ),
  };
  SgContactLink link = const SgContactLink(
    active: true,
    schedule: 'weekly',
    rotatedAtMs: 1700000000000,
    expiresAtMs: 1700604800000,
    token: 'validtoken1234567890',
  );
  final List<String> previewCalls = <String>[];
  final List<String> resolveCalls = <String>[];
  final List<String> rotatedSchedules = <String>[];
  final List<String> rotatedKeys = <String>[];
  final List<String> revokeTokens = <String>[];
  Object? previewError;
  Object? linkError;
  Object? rotateError;
  Object? revokeError;
  bool closed = false;

  @override
  Future<SgContactPreview> previewProfile(String username) async {
    previewCalls.add(username);
    final error = previewError;
    if (error != null) throw error;
    final preview = previews[username];
    if (preview == null) {
      throw const SgContactsException(SgContactsErrorKind.notFound);
    }
    return preview;
  }

  @override
  Future<SgContactPreview> resolveContactLink(String token) async {
    resolveCalls.add(token);
    final error = previewError;
    if (error != null) throw error;
    final preview = tokenPreviews[token];
    if (preview == null) {
      throw const SgContactsException(SgContactsErrorKind.expired);
    }
    return preview;
  }

  @override
  Future<SgContactLink> getContactLink({required String accessToken}) async {
    final error = linkError;
    if (error != null) throw error;
    return link;
  }

  @override
  Future<SgContactLink> rotateContactLink({
    required String accessToken,
    required String schedule,
    required String idempotencyKey,
  }) async {
    final error = rotateError;
    if (error != null) throw error;
    rotatedSchedules.add(schedule);
    rotatedKeys.add(idempotencyKey);
    link = SgContactLink(
      active: true,
      schedule: schedule,
      rotatedAtMs: 1700086400000,
      expiresAtMs: schedule == 'monthly'
          ? 1702678400000
          : schedule == 'weekly'
          ? 1700691200000
          : null,
      token: 'newtoken1234567890ab',
    );
    return link;
  }

  @override
  Future<void> revokeContactLink({required String accessToken}) async {
    final error = revokeError;
    if (error != null) throw error;
    revokeTokens.add(accessToken);
    link = SgContactLink(
      active: false,
      schedule: link.schedule,
      rotatedAtMs: link.rotatedAtMs,
      expiresAtMs: link.expiresAtMs,
      token: null,
    );
  }

  @override
  void close() {
    closed = true;
  }
}

class FakeContactsStore implements SgContactsStore {
  FakeContactsStore([List<SgContact>? initial])
    : contacts = List<SgContact>.of(initial ?? const <SgContact>[]);
  List<SgContact> contacts;
  final List<String> removed = <String>[];
  Object? listError;

  @override
  Future<List<SgContact>> list() async {
    final error = listError;
    if (error != null) throw error;
    return List<SgContact>.of(contacts);
  }

  @override
  Future<void> add(SgContact contact) async {
    contacts = contacts
        .where((item) => item.username != contact.username)
        .toList()
      ..add(contact);
  }

  @override
  Future<void> updateNotes({
    required String username,
    required String? nickname,
    required String? privateNote,
    required int updatedAtMs,
  }) async {
    final cleanNickname = nickname == null || nickname.trim().isEmpty
        ? null
        : nickname.trim();
    final cleanNote = privateNote == null || privateNote.trim().isEmpty
        ? null
        : privateNote.trim();
    contacts = <SgContact>[
      for (final contact in contacts)
        if (contact.username == username)
          SgContact(
            username: contact.username,
            displayName: contact.displayName,
            source: contact.source,
            addedAtMs: contact.addedAtMs,
            nickname: cleanNickname,
            privateNote: cleanNote,
            notesUpdatedAtMs: updatedAtMs,
          )
        else
          contact,
    ];
  }

  @override
  Future<void> remove(String username) async {
    removed.add(username);
    contacts = contacts
        .where((item) => item.username != username)
        .toList();
  }
}

SgContactsService testContactsService({
  FakeContactsApi? api,
  FakeContactsStore? store,
}) {
  return SgContactsService(
    api: api ?? FakeContactsApi(),
    store: store ?? FakeContactsStore(),
    clockMs: () => 1700000000000,
  );
}

/// Typed bytes helper for share assertions when a widget test needs a value.
Uint8List testPngBytes() => Uint8List.fromList(<int>[137, 80, 78, 71]);
