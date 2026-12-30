// @summary Organisation and identity controllers for P07A-S06: starred messages, saved notes, labels, pinned messages, personas, burner usernames, chat info and media gallery.
// SG:ORG-03 — starred grouping, search and bulk unstar.
// SG:ORG-04 — saved note capture, tags and delete.
// SG:ORG-06 — pinned cycle and full list.
// SG:ORG-08 — label CRUD and many labels per chat.
// SG:PER-01 — persona CRUD and per-chat assignment.
// SG:PER-02 — burner create, countdown, auto-extend once, revoke and expiry archive.
// SG:SCR-031 — chat info state.
// SG:SCR-032 — media gallery state.
import 'dart:math';

import 'package:flutter/foundation.dart';

import '../../../data/sg_organisation_models.dart';
import '../../../data/sg_organisation_repository.dart';

enum SgOrganisationStatus {
  loading,
  ready,
  empty,
  error,
  offline,
  permissionDenied,
}

/// One date group inside a starred chat group. SG:ORG-03
class SgStarredDateGroup {
  const SgStarredDateGroup({required this.dateKey, required this.entries});
  final String dateKey;
  final List<SgStarredEntry> entries;
}

/// One chat group in the starred view. SG:ORG-03
class SgStarredChatGroup {
  const SgStarredChatGroup({
    required this.chatId,
    required this.chatTitle,
    required this.groups,
  });
  final String chatId;
  final String chatTitle;
  final List<SgStarredDateGroup> groups;

  int get count =>
      groups.fold<int>(0, (sum, group) => sum + group.entries.length);
}

/// Drives the organisation screens and chat add-ons. SG:ORG-03 SG:ORG-04
/// SG:ORG-06 SG:ORG-08 SG:PER-01 SG:PER-02 SCR-031 SCR-032
class SgOrganisationController extends ChangeNotifier {
  SgOrganisationController({
    required this.backend,
    int Function()? clockMs,
    Random? random,
  }) : clockMs = clockMs ?? (() => DateTime.now().millisecondsSinceEpoch),
       _random = random ?? Random.secure();

  final SgOrganisationBackend backend;
  final int Function() clockMs;
  final Random _random;

  SgOrganisationStatus _status = SgOrganisationStatus.loading;
  SgOrganisationStatus get status => _status;
  bool _disposed = false;
  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  List<SgStarredEntry> starred = <SgStarredEntry>[];
  String starredQuery = '';
  final Set<String> starredSelected = <String>{};
  List<SgPinnedMessage> pinned = <SgPinnedMessage>[];
  int pinnedCycleIndex = 0;
  List<SgChatLabel> labels = <SgChatLabel>[];
  Map<String, List<String>> chatLabels = <String, List<String>>{};
  List<SgSavedNote> savedNotes = <SgSavedNote>[];
  List<SgPersona> personas = <SgPersona>[];
  Map<String, String> chatPersonas = <String, String>{};
  List<SgBurnerName> burners = <SgBurnerName>[];
  SgChatInfo? chatInfo;
  List<SgMediaItem> media = <SgMediaItem>[];
  String? errorCode;

  String newId(String prefix) {
    final suffix = _random.nextInt(1 << 24).toRadixString(36);
    return '$prefix-${clockMs().toRadixString(36)}-$suffix';
  }

  SgOrganisationStatus _mapError(Object error) {
    if (error is SgOrganisationOfflineException) {
      return SgOrganisationStatus.offline;
    }
    if (error is SgOrganisationPermissionException) {
      return SgOrganisationStatus.permissionDenied;
    }
    if (error is SgOrganisationException) {
      errorCode = error.message;
    }
    return SgOrganisationStatus.error;
  }

  Future<void> _expose(Future<void> Function() action, {bool empty = false}) async {
    _status = SgOrganisationStatus.loading;
    errorCode = null;
    _notify();
    try {
      await action();
      _status = empty ? SgOrganisationStatus.empty : SgOrganisationStatus.ready;
    } on Object catch (error) {
      _status = _mapError(error);
    }
    _notify();
  }

  /// Groups [starred] by chat, then by UTC date, preserving order. SG:ORG-03
  List<SgStarredChatGroup> get starredGroups {
    final chats = <String, List<SgStarredEntry>>{};
    for (final entry in starred) {
      chats.putIfAbsent(entry.chatId, () => <SgStarredEntry>[]).add(entry);
    }
    final result = <SgStarredChatGroup>[];
    chats.forEach((chatId, entries) {
      final dates = <String, List<SgStarredEntry>>{};
      for (final entry in entries) {
        dates.putIfAbsent(entry.dateKey, () => <SgStarredEntry>[]).add(entry);
      }
      result.add(
        SgStarredChatGroup(
          chatId: chatId,
          chatTitle: entries.first.chatTitle,
          groups: dates.entries
              .map(
                (date) => SgStarredDateGroup(
                  dateKey: date.key,
                  entries: date.value,
                ),
              )
              .toList(growable: false),
        ),
      );
    });
    return result;
  }

  Future<void> loadStarred({String? query}) async {
    if (query != null) starredQuery = query;
    await _expose(() async {
      starred = await backend.loadStarred(query: starredQuery);
      starredSelected.removeWhere(
        (id) => !starred.any((entry) => entry.messageId == id),
      );
    }, empty: false);
    if (_status == SgOrganisationStatus.ready && starred.isEmpty) {
      _status = SgOrganisationStatus.empty;
      _notify();
    }
  }

  Future<void> setStarredQuery(String query) async {
    starredQuery = query;
    starred = await backend.loadStarred(query: query);
    _status = starred.isEmpty
        ? SgOrganisationStatus.empty
        : SgOrganisationStatus.ready;
    _notify();
  }

  void toggleStarredSelection(String messageId) {
    if (!starredSelected.remove(messageId)) {
      starredSelected.add(messageId);
    }
    _notify();
  }

  void clearStarredSelection() {
    starredSelected.clear();
    _notify();
  }

  Future<bool> isStarredMessage(String messageId) =>
      backend.isStarredMessage(messageId);

  Future<bool> isPinnedMessage(String messageId) =>
      backend.isPinnedMessage(messageId);

  Future<void> setStarred(String messageId, bool starred, {bool reload = true}) async {
    try {
      await backend.setStarred(messageId, starred, nowMs: clockMs());
      if (reload) await loadStarred();
    } on Object catch (error) {
      _status = _mapError(error);
      _notify();
    }
  }

  /// Bulk unstars every selected message. SG:ORG-03
  Future<void> unstarSelected() async {
    final ids = starredSelected.toList(growable: false);
    if (ids.isEmpty) return;
    await _expose(() async {
      for (final id in ids) {
        await backend.setStarred(id, false, nowMs: clockMs());
      }
      starredSelected.clear();
      starred = await backend.loadStarred(query: starredQuery);
    });
    if (_status == SgOrganisationStatus.ready && starred.isEmpty) {
      _status = SgOrganisationStatus.empty;
      _notify();
    }
  }

  /// Loads pinned messages for one chat. SG:ORG-06
  Future<void> loadPinned(String chatId) async {
    await _expose(() async {
      pinned = await backend.loadPinned(chatId);
      if (pinnedCycleIndex >= pinned.length) pinnedCycleIndex = 0;
    });
    if (_status == SgOrganisationStatus.ready && pinned.isEmpty) {
      _status = SgOrganisationStatus.empty;
      _notify();
    }
  }

  Future<void> setPinned(String chatId, String messageId, bool pinned) async {
    try {
      await backend.setPinned(chatId, messageId, pinned, nowMs: clockMs());
      final next = await backend.loadPinned(chatId);
      this.pinned = next;
      if (pinnedCycleIndex >= next.length) pinnedCycleIndex = 0;
      _notify();
    } on Object catch (error) {
      _status = _mapError(error);
      _notify();
    }
  }

  /// Advances the stacked pinned bar to the next pinned message. SG:ORG-06
  SgPinnedMessage? cyclePinned() {
    if (pinned.isEmpty) return null;
    final current = pinned[pinnedCycleIndex % pinned.length];
    pinnedCycleIndex = (pinnedCycleIndex + 1) % pinned.length;
    _notify();
    return current;
  }

  Future<void> loadLabels() async {
    await _expose(() async {
      labels = await backend.loadLabels();
      chatLabels = await backend.loadChatLabels();
    });
    if (_status == SgOrganisationStatus.ready && labels.isEmpty) {
      _status = SgOrganisationStatus.empty;
      _notify();
    }
  }

  Future<void> saveLabel({
    String? id,
    required String name,
    required String color,
  }) async {
    final now = clockMs();
    final trimmed = name.trim();
    if (trimmed.isEmpty) throw const SgOrganisationException('name_required');
    final existing = labels.where((label) => label.id == id).firstOrNull;
    final label = SgChatLabel(
      id: id ?? newId('label'),
      name: trimmed,
      color: color,
      sortOrder: existing?.sortOrder ?? labels.length,
      createdAtMs: existing?.createdAtMs ?? now,
      updatedAtMs: now,
    );
    await _expose(() async {
      await backend.saveLabel(label);
      labels = await backend.loadLabels();
    }, empty: false);
    if (_status == SgOrganisationStatus.ready && labels.isEmpty) {
      _status = SgOrganisationStatus.empty;
      _notify();
    }
  }

  Future<void> deleteLabel(String labelId) async {
    await _expose(() async {
      await backend.deleteLabel(labelId);
      labels = await backend.loadLabels();
      chatLabels = await backend.loadChatLabels();
    });
    if (_status == SgOrganisationStatus.ready && labels.isEmpty) {
      _status = SgOrganisationStatus.empty;
      _notify();
    }
  }

  /// Assigns many labels to one chat. SG:ORG-08
  Future<void> setChatLabels(String chatId, List<String> labelIds) async {
    try {
      await backend.setChatLabels(chatId, labelIds);
      chatLabels = await backend.loadChatLabels();
      _notify();
    } on Object catch (error) {
      _status = _mapError(error);
      _notify();
    }
  }

  Future<void> toggleChatLabel(String chatId, String labelId) async {
    final current = List<String>.of(chatLabels[chatId] ?? const <String>[]);
    if (current.contains(labelId)) {
      current.remove(labelId);
    } else {
      current.add(labelId);
    }
    await setChatLabels(chatId, current);
  }

  Future<void> loadSaved() async {
    await _expose(() async {
      savedNotes = await backend.loadSavedNotes();
    });
    if (_status == SgOrganisationStatus.ready && savedNotes.isEmpty) {
      _status = SgOrganisationStatus.empty;
      _notify();
    }
  }

  /// Saves a new note or updates an existing one. SG:ORG-04
  Future<void> saveNote({
    String? id,
    required String body,
    List<String> tags = const <String>[],
    String kind = 'text',
    String? attachmentName,
  }) async {
    final trimmed = body.trim();
    if (trimmed.isEmpty && attachmentName == null) {
      throw const SgOrganisationException('note_required');
    }
    final now = clockMs();
    final existing = savedNotes.where((note) => note.id == id).firstOrNull;
    final note = SgSavedNote(
      id: id ?? newId('note'),
      body: trimmed,
      tags: tags
          .map((tag) => tag.trim().toLowerCase())
          .where((tag) => tag.isNotEmpty)
          .toSet()
          .toList(growable: false),
      kind: kind,
      attachmentName: attachmentName,
      createdAtMs: existing?.createdAtMs ?? now,
      updatedAtMs: now,
    );
    await _expose(() async {
      await backend.saveSavedNote(note);
      savedNotes = await backend.loadSavedNotes();
    }, empty: false);
    if (_status == SgOrganisationStatus.ready && savedNotes.isEmpty) {
      _status = SgOrganisationStatus.empty;
      _notify();
    }
  }

  Future<void> deleteNote(String noteId) async {
    await _expose(() async {
      await backend.deleteSavedNote(noteId);
      savedNotes = await backend.loadSavedNotes();
    });
    if (_status == SgOrganisationStatus.ready && savedNotes.isEmpty) {
      _status = SgOrganisationStatus.empty;
      _notify();
    }
  }

  Future<void> loadPersonas() async {
    await _expose(() async {
      personas = await backend.loadPersonas();
      chatPersonas = await backend.loadChatPersonas();
    });
    if (_status == SgOrganisationStatus.ready && personas.isEmpty) {
      _status = SgOrganisationStatus.empty;
      _notify();
    }
  }

  Future<void> savePersona({
    String? id,
    required String name,
    required String bio,
    required String ringColor,
  }) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      throw const SgOrganisationException('name_required');
    }
    final now = clockMs();
    final existing = personas.where((persona) => persona.id == id).firstOrNull;
    final persona = SgPersona(
      id: id ?? newId('persona'),
      name: trimmed,
      bio: bio.trim(),
      ringColor: ringColor,
      createdAtMs: existing?.createdAtMs ?? now,
      updatedAtMs: now,
      photo: existing?.photo,
    );
    await _expose(() async {
      await backend.savePersona(persona);
      personas = await backend.loadPersonas();
    }, empty: false);
    if (_status == SgOrganisationStatus.ready && personas.isEmpty) {
      _status = SgOrganisationStatus.empty;
      _notify();
    }
  }

  Future<void> deletePersona(String personaId) async {
    await _expose(() async {
      await backend.deletePersona(personaId);
      personas = await backend.loadPersonas();
      chatPersonas = await backend.loadChatPersonas();
    });
    if (_status == SgOrganisationStatus.ready && personas.isEmpty) {
      _status = SgOrganisationStatus.empty;
      _notify();
    }
  }

  /// Assigns a persona to one chat only; other chats keep their own persona. SG:PER-01
  Future<void> assignPersona(String chatId, String? personaId) async {
    try {
      await backend.assignPersona(chatId, personaId, nowMs: clockMs());
      chatPersonas = await backend.loadChatPersonas();
      _notify();
    } on Object catch (error) {
      _status = _mapError(error);
      _notify();
    }
  }

  SgPersona? personaById(String? id) {
    if (id == null) return null;
    for (final persona in personas) {
      if (persona.id == id) return persona;
    }
    return null;
  }

  SgPersona? personaForChat(String chatId) =>
      personaById(chatPersonas[chatId]);

  Future<void> loadChatInfo(String chatId) async {
    await _expose(() async {
      chatInfo = await backend.loadChatInfo(chatId);
      labels = await backend.loadLabels();
    });
    if (_status == SgOrganisationStatus.ready && chatInfo == null) {
      _status = SgOrganisationStatus.error;
      errorCode = 'not_found';
      _notify();
    }
  }

  Future<void> loadMedia(String chatId) async {
    await _expose(() async {
      media = await backend.loadMedia(chatId);
    });
    if (_status == SgOrganisationStatus.ready && media.isEmpty) {
      _status = SgOrganisationStatus.empty;
      _notify();
    }
  }

  Future<void> loadBurners() async {
    await _expose(() async {
      final now = clockMs();
      await backend.expireBurners(nowMs: now);
      burners = await backend.loadBurners(nowMs: now);
    });
    if (_status == SgOrganisationStatus.ready && burners.isEmpty) {
      _status = SgOrganisationStatus.empty;
      _notify();
    }
  }

  Future<void> createBurner({
    required String username,
    required int endAtMs,
  }) async {
    errorCode = null;
    try {
      await backend.createBurner(
        username: username.trim().toLowerCase(),
        endAtMs: endAtMs,
        idempotencyKey: newId('burner'),
      );
      await loadBurners();
    } on SgOrganisationException catch (error) {
      errorCode = error.message;
      _status = burners.isEmpty
          ? SgOrganisationStatus.empty
          : SgOrganisationStatus.ready;
      _notify();
    } on Object catch (error) {
      _status = _mapError(error);
      _notify();
    }
  }

  Future<void> revokeBurner(String username) async {
    try {
      await backend.revokeBurner(username, nowMs: clockMs());
      await loadBurners();
    } on Object catch (error) {
      _status = _mapError(error);
      _notify();
    }
  }

  Future<void> autoExtendBurner(String username) async {
    try {
      await backend.extendBurner(username, nowMs: clockMs());
      await loadBurners();
    } on Object catch (error) {
      _status = _mapError(error);
      errorCode ??= error is SgOrganisationException ? error.message : null;
      _notify();
    }
  }
}
