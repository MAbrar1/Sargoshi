// @summary Test doubles for P07A-S06 organisation tests: in-memory organisation backend, burner API, quick capture and identity recording fakes.
// SG:ORG-03 ORG-04 ORG-06 ORG-08 PER-01 PER-02 STA-05 STA-06 SCR-031 SCR-032 SCR-037 SCR-038 SCR-039
import 'dart:async';
import 'dart:typed_data';

import 'package:sargoshi/data/sg_organisation.dart';
import 'package:sargoshi/data/sg_organisation_repository.dart';
import 'package:sargoshi/platform/sg_identity_platform.dart';
import 'package:sargoshi/platform/sg_quick_capture.dart';

/// In-memory organisation backend used only by widget and golden tests. The
/// real database behaviour is covered by test/data/organisation_test.dart.
class FakeOrganisationBackend implements SgOrganisationBackend {
  FakeOrganisationBackend({
    List<SgChatLabel>? labels,
    List<SgPersona>? personas,
    List<SgSavedItem>? saved,
    List<SgMediaItem>? media,
    List<SgBurnerUsername>? burners,
    Map<String, String>? chatTitles,
  }) : labels = List<SgChatLabel>.of(labels ?? const <SgChatLabel>[]),
       personas = List<SgPersona>.of(personas ?? const <SgPersona>[]),
       saved = List<SgSavedItem>.of(saved ?? const <SgSavedItem>[]),
       media = List<SgMediaItem>.of(media ?? const <SgMediaItem>[]),
       burners = List<SgBurnerUsername>.of(
         burners ?? const <SgBurnerUsername>[],
       ),
       chatTitles = <String, String>{...?chatTitles};

  final Map<String, String> chatTitles;
  final Map<String, FakeOrgMessage> messages = <String, FakeOrgMessage>{};
  final Map<String, ({String chatId, int starredAtMs})> stars =
      <String, ({String chatId, int starredAtMs})>{};
  final Map<String, List<SgPinnedMessage>> pinned =
      <String, List<SgPinnedMessage>>{};
  final Map<String, Set<String>> links = <String, Set<String>>{};
  final Map<String, String> assignments = <String, String>{};
  final Map<String, String> chatBurners = <String, String>{};
  final Set<String> archivedChatIds = <String>{};
  List<SgChatLabel> labels;
  List<SgPersona> personas;
  List<SgSavedItem> saved;
  List<SgMediaItem> media;
  List<SgBurnerUsername> burners;
  Object? loadError;
  Object? mutateError;
  Completer<void>? loadGate;
  int starWrites = 0;
  int pinWrites = 0;
  int savedWrites = 0;
  int personaWrites = 0;
  int labelWrites = 0;
  int chatLabelWrites = 0;
  int expireCalls = 0;
  int _seq = 0;

  void addMessage(
    String id, {
    String chatId = 'sara_k',
    String body = '',
    int createdAtMs = 1700000000000,
  }) {
    messages[id] = FakeOrgMessage(chatId, body, createdAtMs);
  }

  void bindChat(String chatId, String username) {
    chatBurners[chatId] = username;
  }

  Future<void> _gate() async {
    final gate = loadGate;
    if (gate != null) await gate.future;
    final error = loadError;
    if (error != null) throw error;
  }

  void _mutate() {
    final error = mutateError;
    if (error != null) throw error;
  }

  @override
  Future<SgChatOrganisationState> loadChatOrganisation(String chatId) async {
    await _gate();
    SgPersona? persona;
    final assigned = assignments[chatId];
    for (final item in personas) {
      if (item.id == assigned) persona = item;
    }
    return SgChatOrganisationState(
      personas: List<SgPersona>.of(personas),
      persona: persona,
      pinned: _pinnedFor(chatId),
      starredIds: stars.entries
          .where((entry) => entry.value.chatId == chatId)
          .map((entry) => entry.key)
          .toSet(),
      labels: List<SgChatLabel>.of(labels),
      chatLabelIds: Set<String>.of(links[chatId] ?? const <String>{}),
    );
  }

  List<SgPinnedMessage> _pinnedFor(String chatId) {
    final list = List<SgPinnedMessage>.of(
      pinned[chatId] ?? const <SgPinnedMessage>[],
    )..sort((a, b) {
        final byTime = b.pinnedAtMs.compareTo(a.pinnedAtMs);
        return byTime != 0 ? byTime : b.messageId.compareTo(a.messageId);
      });
    return list;
  }

  @override
  Future<List<SgStarredItem>> listStarred() async {
    await _gate();
    final items = <SgStarredItem>[];
    for (final entry in stars.entries) {
      final message = messages[entry.key];
      if (message == null) continue;
      items.add(
        SgStarredItem(
          messageId: entry.key,
          chatId: entry.value.chatId,
          chatTitle: chatTitles[entry.value.chatId] ?? '',
          body: message.body,
          starredAtMs: entry.value.starredAtMs,
          createdAtMs: message.createdAtMs,
        ),
      );
    }
    items.sort((a, b) {
      final byTime = b.starredAtMs.compareTo(a.starredAtMs);
      return byTime != 0 ? byTime : b.messageId.compareTo(a.messageId);
    });
    return items;
  }

  @override
  Future<void> starMessage({
    required String messageId,
    required String chatId,
    required int nowMs,
  }) async {
    _mutate();
    starWrites++;
    stars[messageId] = (chatId: chatId, starredAtMs: nowMs);
  }

  @override
  Future<void> unstarMessage(String messageId) async {
    _mutate();
    stars.remove(messageId);
  }

  @override
  Future<void> unstarMessages(Iterable<String> messageIds) async {
    _mutate();
    for (final id in messageIds) {
      stars.remove(id);
    }
  }

  @override
  Future<List<SgPinnedMessage>> listPinned(String chatId) async {
    await _gate();
    return _pinnedFor(chatId);
  }

  @override
  Future<void> pinMessage({
    required String messageId,
    required String chatId,
    required int nowMs,
  }) async {
    _mutate();
    pinWrites++;
    final message = messages[messageId];
    final list = pinned.putIfAbsent(chatId, () => <SgPinnedMessage>[]);
    list.removeWhere((item) => item.messageId == messageId);
    list.add(
      SgPinnedMessage(
        messageId: messageId,
        chatId: chatId,
        body: message?.body ?? '',
        pinnedAtMs: nowMs,
        createdAtMs: message?.createdAtMs ?? nowMs,
      ),
    );
  }

  @override
  Future<void> unpinMessage(String messageId) async {
    _mutate();
    for (final list in pinned.values) {
      list.removeWhere((item) => item.messageId == messageId);
    }
  }

  @override
  Future<List<SgChatLabel>> listLabels() async {
    await _gate();
    return List<SgChatLabel>.of(labels);
  }

  @override
  Future<void> saveLabel(SgChatLabel label) async {
    _mutate();
    labelWrites++;
    labels.removeWhere((item) => item.id == label.id);
    labels.add(label);
  }

  @override
  Future<void> deleteLabel(String labelId) async {
    _mutate();
    labels.removeWhere((item) => item.id == labelId);
    for (final set in links.values) {
      set.remove(labelId);
    }
  }

  @override
  Future<void> setChatLabels(String chatId, Set<String> labelIds) async {
    _mutate();
    chatLabelWrites++;
    links[chatId] = Set<String>.of(labelIds);
  }

  @override
  Future<List<SgPersona>> listPersonas() async {
    await _gate();
    return List<SgPersona>.of(personas);
  }

  @override
  Future<void> savePersona(SgPersona persona) async {
    _mutate();
    personaWrites++;
    personas.removeWhere((item) => item.id == persona.id);
    personas.add(persona);
  }

  @override
  Future<void> deletePersona(String personaId) async {
    _mutate();
    personas.removeWhere((item) => item.id == personaId);
    assignments.removeWhere((chatId, value) => value == personaId);
  }

  @override
  Future<void> assignPersona(
    String chatId,
    String? personaId, {
    required int nowMs,
  }) async {
    _mutate();
    if (personaId == null) {
      assignments.remove(chatId);
    } else {
      assignments[chatId] = personaId;
    }
  }

  @override
  Future<List<SgSavedItem>> listSaved() async {
    await _gate();
    final list = List<SgSavedItem>.of(saved)
      ..sort((a, b) => b.createdAtMs.compareTo(a.createdAtMs));
    return list;
  }

  @override
  Future<SgSavedItem> saveSavedItem({
    required String body,
    required SgSavedKind kind,
    String? attachmentName,
    String? attachmentPath,
    int? durationMs,
    required int nowMs,
  }) async {
    _mutate();
    savedWrites++;
    final id = 'saved-fake-${++_seq}';
    final item = SgSavedItem(
      id: id,
      body: body.trim(),
      kind: kind,
      createdAtMs: nowMs,
      attachmentName: attachmentName,
      attachmentPath: attachmentPath,
      durationMs: durationMs,
    );
    saved.add(item);
    if (kind != SgSavedKind.text) {
      media.add(
        SgMediaItem(
          id: 'saved-media-$id',
          chatId: sgSavedChatId,
          kind: kind == SgSavedKind.voice ? SgMediaKind.voice : SgMediaKind.file,
          name: attachmentName ?? (kind == SgSavedKind.voice ? 'voice' : 'file'),
          path: attachmentPath,
          durationMs: durationMs,
          createdAtMs: nowMs,
        ),
      );
    }
    return item;
  }

  @override
  Future<void> deleteSavedItem(String id) async {
    _mutate();
    saved.removeWhere((item) => item.id == id);
    media.removeWhere((item) => item.id == 'saved-media-$id');
  }

  @override
  Future<void> setSavedTags(String itemId, List<String> tags) async {
    _mutate();
    final clean = sgNormalizeSavedTags(tags);
    for (var i = 0; i < saved.length; i++) {
      if (saved[i].id == itemId) {
        saved[i] = saved[i].copyWith(tags: clean);
      }
    }
  }

  @override
  Future<List<SgMediaItem>> listMedia(String chatId) async {
    await _gate();
    final list = media.where((item) => item.chatId == chatId).toList()
      ..sort((a, b) => b.createdAtMs.compareTo(a.createdAtMs));
    return list;
  }

  @override
  Future<List<SgBurnerUsername>> listBurners() async {
    await _gate();
    final list = List<SgBurnerUsername>.of(burners)
      ..sort((a, b) => b.createdAtMs.compareTo(a.createdAtMs));
    return list;
  }

  @override
  Future<void> saveBurner(SgBurnerUsername burner) async {
    _mutate();
    burners.removeWhere((item) => item.username == burner.username);
    burners.add(burner);
  }

  @override
  Future<int> expireBurnerChats(int nowMs) async {
    expireCalls++;
    var archived = 0;
    for (var i = 0; i < burners.length; i++) {
      final burner = burners[i];
      if (burner.chatsArchived) continue;
      final gone = burner.revokedAtMs != null || burner.expiresAtMs <= nowMs;
      if (!gone) continue;
      for (final entry in chatBurners.entries) {
        if (entry.value == burner.username &&
            !archivedChatIds.contains(entry.key)) {
          archivedChatIds.add(entry.key);
          archived++;
        }
      }
      burners[i] = burner.copyWith(chatsArchived: true);
    }
    return archived;
  }

  @override
  Future<void> setChatBurner(String chatId, String? username) async {
    _mutate();
    if (username == null) {
      chatBurners.remove(chatId);
    } else {
      chatBurners[chatId] = username;
    }
  }

  @override
  Future<SgChatInfoData> chatInfo(String chatId) async {
    await _gate();
    final state = await loadChatOrganisation(chatId);
    final activeLabels = state.labels
        .where((label) => state.chatLabelIds.contains(label.id))
        .toList(growable: false);
    return SgChatInfoData(
      chatId: chatId,
      title: chatTitles[chatId] ?? '',
      persona: state.persona,
      labels: activeLabels,
      pinned: state.pinned,
      mediaCount: media.where((item) => item.chatId == chatId).length,
      starredCount: stars.values
          .where((entry) => entry.chatId == chatId)
          .length,
    );
  }

  @override
  Future<void> close() async {}
}

/// One stored message used by the fake backend's star and pin joins.
class FakeOrgMessage {
  const FakeOrgMessage(this.chatId, this.body, this.createdAtMs);

  final String chatId;
  final String body;
  final int createdAtMs;
}

/// In-memory burner API used by persona manager tests. The real HTTP client is
/// covered against a loopback gateway in test/data/organisation_test.dart.
class FakeBurnerApi implements SgBurnerApi {
  FakeBurnerApi({List<SgBurnerUsername>? initial})
    : rows = List<SgBurnerUsername>.of(
        initial ?? const <SgBurnerUsername>[],
      );

  final List<SgBurnerUsername> rows;
  Object? error;
  Object? extendError;
  Object? revokeError;
  int listCalls = 0;
  int createCalls = 0;
  int extendCalls = 0;
  int revokeCalls = 0;
  int? lastTtlSeconds;
  String? lastUsername;

  SgBurnerUsername? _find(String username) {
    for (final row in rows) {
      if (row.username == username) return row;
    }
    return null;
  }

  @override
  Future<List<SgBurnerUsername>> list() async {
    listCalls++;
    final failure = error;
    if (failure != null) throw failure;
    return List<SgBurnerUsername>.of(rows);
  }

  @override
  Future<SgBurnerUsername> create({
    required String username,
    required int ttlSeconds,
    required int nowMs,
  }) async {
    createCalls++;
    lastUsername = username;
    lastTtlSeconds = ttlSeconds;
    final failure = error;
    if (failure != null) throw failure;
    final created = SgBurnerUsername(
      username: username,
      createdAtMs: nowMs,
      expiresAtMs: nowMs + ttlSeconds * 1000,
    );
    rows.removeWhere((row) => row.username == username);
    rows.add(created);
    return created;
  }

  @override
  Future<SgBurnerUsername> extendOnce({
    required String username,
    required int nowMs,
  }) async {
    extendCalls++;
    final failure = extendError ?? error;
    if (failure != null) throw failure;
    final row = _find(username);
    if (row == null) {
      throw StateError('Unknown burner $username');
    }
    if (row.extendedOnce) {
      throw StateError('already_extended');
    }
    final lifetime = row.expiresAtMs - row.createdAtMs;
    final extended = row.copyWith(
      expiresAtMs: row.expiresAtMs + lifetime,
      extendedOnce: true,
    );
    rows[rows.indexOf(row)] = extended;
    return extended;
  }

  @override
  Future<void> revoke(String username, {required int nowMs}) async {
    revokeCalls++;
    final failure = revokeError ?? error;
    if (failure != null) throw failure;
    final row = _find(username);
    if (row == null) return;
    rows[rows.indexOf(row)] = row.copyWith(revokedAtMs: nowMs);
  }
}

/// Pending share-sheet or widget capture returned once, then cleared.
class FakeQuickCapture implements SgQuickCapturePlatform {
  String? payload;
  Object? error;
  int consumed = 0;

  @override
  Future<String?> consumeQuickCapture() async {
    consumed++;
    final failure = error;
    if (failure != null) throw failure;
    final value = payload;
    payload = null;
    return value;
  }
}

/// Records audio clips and returns a fixed photo for persona editor tests.
class FakeIdentityPlatform implements SgIdentityPlatform {
  Uint8List? photo;
  SgRecordedAudio? clip;
  bool startResult = true;
  bool recording = false;
  Object? startError;
  Object? stopError;
  int starts = 0;
  int stops = 0;
  int picks = 0;

  @override
  Future<Uint8List?> pickPhoto() async {
    picks++;
    return photo;
  }

  @override
  Future<bool> startAudioRecording() async {
    starts++;
    final failure = startError;
    if (failure != null) throw failure;
    recording = startResult;
    return startResult;
  }

  @override
  Future<SgRecordedAudio?> stopAudioRecording() async {
    stops++;
    recording = false;
    final failure = stopError;
    if (failure != null) throw failure;
    return clip;
  }

  @override
  Future<void> playAudio(String path) async {}

  @override
  Future<void> stopAudio() async {}

  @override
  Future<void> deleteAudio(String path) async {}

  @override
  Future<String?> saveShareImage(Uint8List png, String filename) async => null;

  @override
  Future<bool> shareShareImage(
    Uint8List png,
    String filename,
    String text,
  ) async => false;

  @override
  Future<bool> printShareImage(Uint8List png, String title) async => false;
}
