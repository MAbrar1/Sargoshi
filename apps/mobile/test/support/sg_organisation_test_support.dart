// @summary In-memory organisation backend used only by widget tests for the P07A-S06 screens.
// SG:ORG-03 SG:ORG-04 SG:ORG-06 SG:ORG-08 SG:PER-01 SG:PER-02 SG:SCR-031 SG:SCR-032
import 'package:sargoshi/data/sg_organisation_models.dart';
import 'package:sargoshi/data/sg_organisation_repository.dart';

class FakeOrganisationBackend implements SgOrganisationBackend {
  FakeOrganisationBackend({
    List<SgStarredEntry>? starred,
    List<SgChatLabel>? labels,
    Map<String, List<String>>? chatLabels,
    List<SgSavedNote>? notes,
    List<SgPersona>? personas,
    Map<String, String>? chatPersonas,
    List<SgBurnerName>? burners,
    List<SgPinnedMessage>? pinned,
    List<SgMediaItem>? media,
    this.chatInfo,
  }) : starred = List<SgStarredEntry>.of(starred ?? const <SgStarredEntry>[]),
       labels = List<SgChatLabel>.of(labels ?? const <SgChatLabel>[]),
       chatLabels = <String, List<String>>{
         for (final entry in (chatLabels ?? const <String, List<String>>{}).entries)
           entry.key: List<String>.of(entry.value),
       },
       notes = List<SgSavedNote>.of(notes ?? const <SgSavedNote>[]),
       personas = List<SgPersona>.of(personas ?? const <SgPersona>[]),
       chatPersonas = <String, String>{...?chatPersonas},
       burners = List<SgBurnerName>.of(burners ?? const <SgBurnerName>[]),
       pinned = List<SgPinnedMessage>.of(pinned ?? const <SgPinnedMessage>[]),
       media = List<SgMediaItem>.of(media ?? const <SgMediaItem>[]);

  List<SgStarredEntry> starred;
  List<SgChatLabel> labels;
  Map<String, List<String>> chatLabels;
  List<SgSavedNote> notes;
  List<SgPersona> personas;
  Map<String, String> chatPersonas;
  List<SgBurnerName> burners;
  List<SgPinnedMessage> pinned;
  List<SgMediaItem> media;
  SgChatInfo? chatInfo;
  Object? loadError;
  Object? createError;
  int createCalls = 0;
  int revokeCalls = 0;

  void _check() {
    final error = loadError;
    if (error != null) throw error;
  }

  @override
  Future<List<SgStarredEntry>> loadStarred({String query = ''}) async {
    _check();
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return List<SgStarredEntry>.of(starred);
    return starred
        .where(
          (entry) =>
              entry.body.toLowerCase().contains(q) ||
              entry.chatTitle.toLowerCase().contains(q),
        )
        .toList(growable: false);
  }

  @override
  Future<void> setStarred(String messageId, bool starred, {required int nowMs}) async {
    _check();
    for (var i = 0; i < this.starred.length; i++) {
      if (this.starred[i].messageId == messageId) {
        if (!starred) this.starred.removeAt(i);
        return;
      }
    }
    if (starred) {
      this.starred.insert(
        0,
        SgStarredEntry(
          messageId: messageId,
          chatId: chatInfo?.chatId ?? 'chat',
          chatTitle: chatInfo?.title ?? 'Chat',
          body: 'Starred $messageId',
          direction: 'outgoing',
          kind: 'text',
          createdAtMs: nowMs,
          starredAtMs: nowMs,
        ),
      );
    }
  }

  @override
  Future<bool> isStarredMessage(String messageId) async =>
      starred.any((entry) => entry.messageId == messageId);

  @override
  Future<bool> isPinnedMessage(String messageId) async =>
      pinned.any((item) => item.messageId == messageId);

  @override
  Future<List<SgPinnedMessage>> loadPinned(String chatId) async =>
      pinned.where((item) => item.chatId == chatId).toList(growable: false);

  @override
  Future<void> setPinned(
    String chatId,
    String messageId,
    bool pinned, {
    required int nowMs,
  }) async {
    final existing = this.pinned.indexWhere((item) => item.messageId == messageId);
    if (!pinned) {
      if (existing >= 0) this.pinned.removeAt(existing);
      return;
    }
    if (existing >= 0) return;
    this.pinned.add(
      SgPinnedMessage(
        messageId: messageId,
        chatId: chatId,
        body: 'Pinned $messageId',
        direction: 'incoming',
        createdAtMs: nowMs,
        pinnedAtMs: nowMs,
        pinOrder: this.pinned.length + 1,
      ),
    );
  }

  @override
  Future<List<SgChatLabel>> loadLabels() async => List<SgChatLabel>.of(labels);

  @override
  Future<void> saveLabel(SgChatLabel label) async {
    labels.removeWhere((item) => item.id == label.id);
    labels.add(label);
    labels.sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
  }

  @override
  Future<void> deleteLabel(String labelId) async {
    labels.removeWhere((label) => label.id == labelId);
    for (final ids in chatLabels.values) {
      ids.remove(labelId);
    }
  }

  @override
  Future<Map<String, List<String>>> loadChatLabels() async => <String, List<String>>{
    for (final entry in chatLabels.entries) entry.key: List<String>.of(entry.value),
  };

  @override
  Future<void> setChatLabels(String chatId, List<String> labelIds) async {
    chatLabels[chatId] = List<String>.of(labelIds);
  }

  @override
  Future<List<SgSavedNote>> loadSavedNotes() async {
    _check();
    return List<SgSavedNote>.of(notes);
  }

  @override
  Future<void> saveSavedNote(SgSavedNote note) async {
    notes.removeWhere((item) => item.id == note.id);
    notes.insert(0, note);
  }

  @override
  Future<void> deleteSavedNote(String noteId) async {
    notes.removeWhere((note) => note.id == noteId);
  }

  @override
  Future<List<SgPersona>> loadPersonas() async {
    _check();
    return List<SgPersona>.of(personas);
  }

  @override
  Future<void> savePersona(SgPersona persona) async {
    personas.removeWhere((item) => item.id == persona.id);
    personas.add(persona);
  }

  @override
  Future<void> deletePersona(String personaId) async {
    personas.removeWhere((persona) => persona.id == personaId);
    chatPersonas.removeWhere((_, value) => value == personaId);
  }

  @override
  Future<Map<String, String>> loadChatPersonas() async =>
      <String, String>{...chatPersonas};

  @override
  Future<void> assignPersona(
    String chatId,
    String? personaId, {
    required int nowMs,
  }) async {
    if (personaId == null) {
      chatPersonas.remove(chatId);
    } else {
      chatPersonas[chatId] = personaId;
    }
  }

  @override
  Future<SgChatInfo?> loadChatInfo(String chatId) async {
    _check();
    return chatInfo;
  }

  @override
  Future<List<SgMediaItem>> loadMedia(String chatId) async {
    _check();
    return List<SgMediaItem>.of(media);
  }

  @override
  Future<List<SgBurnerName>> loadBurners({int? nowMs}) async {
    _check();
    return List<SgBurnerName>.of(burners);
  }

  @override
  Future<SgBurnerName> createBurner({
    required String username,
    required int endAtMs,
    required String idempotencyKey,
  }) async {
    createCalls++;
    final error = createError;
    if (error != null) throw error;
    final burner = SgBurnerName(
      username: username,
      endAtMs: endAtMs,
      autoExtended: false,
      createdAtMs: 1700000000000,
    );
    burners.insert(0, burner);
    return burner;
  }

  @override
  Future<void> revokeBurner(String username, {required int nowMs}) async {
    revokeCalls++;
    for (var i = 0; i < burners.length; i++) {
      if (burners[i].username == username) {
        burners[i] = burners[i].copyWith(revokedAtMs: nowMs);
      }
    }
  }

  @override
  Future<void> extendBurner(String username, {required int nowMs}) async {
    for (var i = 0; i < burners.length; i++) {
      final burner = burners[i];
      if (burner.username == username && burner.canAutoExtend) {
        final remaining = burner.endAtMs - nowMs;
        if (remaining <= 0) {
          throw const SgOrganisationException('burner_expired');
        }
        burners[i] = burner.copyWith(
          endAtMs: burner.endAtMs + remaining,
          autoExtended: true,
        );
      }
    }
  }

  @override
  Future<int> expireBurners({required int nowMs}) async => 0;
}
