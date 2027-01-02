// @summary In-memory test double for SgExpressionsBackend used by P07B-S05 widget, controller and golden tests: collections, repeating schedules, text stickers, custom reactions, Nastaliq style and shared theme consent.
// SG:MSG-26 MSG-27 MSG-28 MSG-29 EXP-09 EXP-11 STE-19 STE-20 STE-21 STE-39 STE-40 SCR-043 SCR-045 SCR-052 SCR-205
import 'dart:async';

import 'package:sargoshi/data/sg_expressions.dart';
import 'package:sargoshi/data/sg_expressions_repository.dart';
import 'package:sargoshi/data/sg_wallpapers.dart';

class FakeExpressionsBackend implements SgExpressionsBackend {
  final List<SgCollection> collections = <SgCollection>[];
  final List<SgCollectionCandidate> candidates = <SgCollectionCandidate>[];
  final Map<String, SgCollection> shared = <String, SgCollection>{};
  final Map<String, List<SgRepeatingSchedule>> repeating =
      <String, List<SgRepeatingSchedule>>{};
  final List<SgTextSticker> stickers = <SgTextSticker>[];
  List<String> favourites = List<String>.of(sgDefaultReactionFavourites);
  final Map<String, List<String>?> allowed = <String, List<String>?>{};
  final Map<String, String> modes = <String, String>{};
  final List<SgSharedThemeProposal> proposals = <SgSharedThemeProposal>[];
  final Map<String, SgChatAppearance> appearances = <String, SgChatAppearance>{};
  final Map<String, SgNastaliqStyle> nastaliq = <String, SgNastaliqStyle>{};
  final List<String> sentRepeats = <String>[];
  final List<String> calls = <String>[];

  Object? loadError;
  Object? themeError;
  Completer<void>? loadGate;
  Completer<void>? stickerGate;
  Object? stickerError;
  bool failRepeatSend = false;
  int nextId = 100;
  int exported = 0;

  String _id(String prefix) => '${prefix}_${nextId++}';

  @override
  Future<List<SgCollection>> loadCollections() async {
    final gate = loadGate;
    if (gate != null) await gate.future;
    if (loadError != null) throw loadError!;
    return List<SgCollection>.of(collections);
  }

  @override
  Future<List<SgCollectionCandidate>> loadCollectionCandidates() async =>
      List<SgCollectionCandidate>.of(candidates);

  @override
  Future<SgCollection> createCollection({
    required String name,
    required String colorId,
    required int nowMs,
  }) async {
    final created = SgCollection(
      id: _id('col'),
      name: name.trim(),
      colorId: sgCollectionColorOr(colorId),
      sortOrder: collections.length,
      createdAtMs: nowMs,
      updatedAtMs: nowMs,
    );
    collections.add(created);
    return created;
  }

  @override
  Future<void> updateCollection(
    String id, {
    String? name,
    String? colorId,
    required int nowMs,
  }) async {
    final index = collections.indexWhere((item) => item.id == id);
    if (index < 0) return;
    final old = collections[index];
    collections[index] = old.copyWith(
      name: name?.trim(),
      colorId: sgCollectionColorOr(colorId ?? old.colorId),
    );
  }

  @override
  Future<void> deleteCollection(String id) async {
    collections.removeWhere((item) => item.id == id);
  }

  @override
  Future<void> setCollectionItems(
    String collectionId,
    List<SgCollectionItemRef> items, {
    required int nowMs,
  }) async {
    final index = collections.indexWhere((item) => item.id == collectionId);
    if (index < 0) return;
    final old = collections[index];
    final previews = <String, String>{
      for (final candidate in candidates)
        '${candidate.kind}:${candidate.itemId}': candidate.preview,
      for (final item in old.items)
        '${item.kind}:${item.itemId}': item.preview,
    };
    final next = <SgCollectionItem>[
      for (var i = 0; i < items.length; i++)
        SgCollectionItem(
          collectionId: collectionId,
          kind: items[i].kind,
          itemId: items[i].itemId,
          sortOrder: i,
          addedAtMs: nowMs,
          preview: previews['${items[i].kind}:${items[i].itemId}'] ?? '',
        ),
    ];
    collections[index] = old.copyWith(items: next);
  }

  @override
  Future<void> reorderCollections(List<String> orderedIds) async {
    final reordered = <SgCollection>[];
    for (final id in orderedIds) {
      for (final item in collections) {
        if (item.id == id) reordered.add(item);
      }
    }
    for (final item in collections) {
      if (!reordered.contains(item)) reordered.add(item);
    }
    collections
      ..clear()
      ..addAll(reordered);
  }

  @override
  Future<String> shareCollection(
    String collectionId,
    String chatId, {
    required int nowMs,
  }) async {
    final index = collections.indexWhere((item) => item.id == collectionId);
    if (index < 0) throw StateError('Collection not found');
    final collection = collections[index];
    if (collection.items.isEmpty) throw const SgEmptyCollectionError();
    final token = collection.shareToken ?? _id('tok');
    final updated = collection.copyWith(shareToken: token, sharedChatId: chatId);
    collections[index] = updated;
    shared[token] = updated;
    calls.add('share:$collectionId:$chatId');
    return '$sgCollectionShareBaseUrl$token';
  }

  @override
  Future<SgCollection?> resolveSharedCollection(String token) async =>
      shared[token];

  @override
  Future<String> exportCollection(String collectionId) async {
    final collection = collections.firstWhere(
      (item) => item.id == collectionId,
      orElse: () => throw StateError('Collection not found'),
    );
    return '{"version":1,"id":"$collectionId","name":"${collection.name}"}';
  }

  @override
  Future<String> writeCollectionExport(String collectionId) async {
    exported++;
    return '/tmp/sargoshi_collection_$collectionId.json';
  }

  @override
  Future<List<SgRepeatingSchedule>> loadRepeating(String chatId) async {
    final gate = loadGate;
    if (gate != null) await gate.future;
    if (loadError != null) throw loadError!;
    return List<SgRepeatingSchedule>.of(
      repeating[chatId] ?? const <SgRepeatingSchedule>[],
    );
  }

  @override
  Future<SgRepeatingSchedule> saveRepeating({
    String? id,
    required String chatId,
    required String body,
    required SgRepeatFrequency frequency,
    required int hour,
    required int minute,
    int? weekday,
    int? dayOfMonth,
    int? endAtMs,
    required int tzOffsetMin,
    required int nowMs,
  }) async {
    final list = repeating.putIfAbsent(chatId, () => <SgRepeatingSchedule>[]);
    final existing = id == null
        ? null
        : list.where((item) => item.id == id).firstOrNull;
    final scheduleId = existing?.id ?? _id('rep');
    final nextAt = existing?.nextAtMs ?? nowMs + 3600000;
    final schedule = SgRepeatingSchedule(
      id: scheduleId,
      chatId: chatId,
      body: body.trim(),
      frequency: frequency,
      hour: hour,
      minute: minute,
      weekday: weekday,
      dayOfMonth: dayOfMonth,
      startAtMs: existing?.startAtMs ?? nextAt,
      nextAtMs: nextAt,
      endAtMs: endAtMs,
      tzOffsetMin: tzOffsetMin,
      paused: existing?.paused ?? false,
      createdAtMs: existing?.createdAtMs ?? nowMs,
      updatedAtMs: nowMs,
    );
    if (existing == null) {
      list.add(schedule);
    } else {
      list[list.indexOf(existing)] = schedule;
    }
    return schedule;
  }

  @override
  Future<SgRepeatingSchedule?> setRepeatingPaused(
    String id,
    bool paused, {
    required int nowMs,
  }) async {
    for (final list in repeating.values) {
      final index = list.indexWhere((item) => item.id == id);
      if (index < 0) continue;
      final old = list[index];
      var next = old;
      if (!paused && old.nextAtMs <= nowMs) {
        next = sgRepeatingAdvance(old, nowMs: nowMs);
      }
      final updated = SgRepeatingSchedule(
        id: old.id,
        chatId: old.chatId,
        body: old.body,
        frequency: old.frequency,
        hour: old.hour,
        minute: old.minute,
        weekday: old.weekday,
        dayOfMonth: old.dayOfMonth,
        startAtMs: old.startAtMs,
        nextAtMs: next.nextAtMs,
        endAtMs: old.endAtMs,
        tzOffsetMin: old.tzOffsetMin,
        paused: paused,
        createdAtMs: old.createdAtMs,
        updatedAtMs: nowMs,
      );
      list[index] = updated;
      return updated;
    }
    return null;
  }

  @override
  Future<SgRepeatingSchedule?> skipRepeatingNext(
    String id, {
    required int nowMs,
  }) async {
    for (final list in repeating.values) {
      final index = list.indexWhere((item) => item.id == id);
      if (index < 0) continue;
      final advanced = sgRepeatingAdvance(list[index], nowMs: nowMs);
      list[index] = advanced;
      return advanced;
    }
    return null;
  }

  @override
  Future<void> deleteRepeating(String id) async {
    for (final list in repeating.values) {
      list.removeWhere((item) => item.id == id);
    }
  }

  @override
  Future<List<String>> runDueRepeats({required int nowMs}) async {
    if (failRepeatSend) return <String>['failed'];
    return const <String>[];
  }

  @override
  Future<List<SgTextSticker>> loadTextStickers() async {
    final gate = stickerGate;
    if (gate != null) await gate.future;
    if (loadError != null) throw loadError!;
    final sorted = List<SgTextSticker>.of(stickers)
      ..sort((a, b) {
        if (a.favourite != b.favourite) return a.favourite ? -1 : 1;
        return b.createdAtMs.compareTo(a.createdAtMs);
      });
    return sorted;
  }

  @override
  Future<SgTextSticker> saveTextSticker({
    String? id,
    required String phrase,
    required String styleId,
    bool favourite = false,
    required int nowMs,
  }) async {
    if (stickerError != null) throw stickerError!;
    final trimmed = phrase.trim();
    if (trimmed.isEmpty) throw ArgumentError.value(phrase, 'phrase');
    final existing = id == null
        ? null
        : stickers.where((item) => item.id == id).firstOrNull;
    final sticker = SgTextSticker(
      id: existing?.id ?? _id('stk'),
      phrase: trimmed,
      styleId: styleId,
      favourite: existing == null
          ? favourite
          : existing.favourite || favourite,
      createdAtMs: existing?.createdAtMs ?? nowMs,
    );
    if (existing == null) {
      stickers.add(sticker);
    } else {
      stickers[stickers.indexOf(existing)] = sticker;
    }
    return sticker;
  }

  @override
  Future<void> setTextStickerFavourite(
    String id,
    bool favourite, {
    required int nowMs,
  }) async {
    final index = stickers.indexWhere((item) => item.id == id);
    if (index < 0) return;
    final old = stickers[index];
    stickers[index] = SgTextSticker(
      id: old.id,
      phrase: old.phrase,
      styleId: old.styleId,
      favourite: favourite,
      createdAtMs: old.createdAtMs,
    );
  }

  @override
  Future<void> deleteTextSticker(String id) async {
    stickers.removeWhere((item) => item.id == id);
    final token = sgStickerReactionToken(id);
    favourites.remove(token);
    for (final key in allowed.keys.toList()) {
      allowed[key]?.remove(token);
    }
  }

  @override
  Future<List<String>> loadReactionFavourites() async =>
      List<String>.of(favourites);

  @override
  Future<void> saveReactionFavourites(
    List<String> reactions, {
    required int nowMs,
  }) async {
    favourites = <String>[];
    for (final raw in reactions) {
      final reaction = sgNormalizeReaction(raw);
      if (reaction == null || favourites.contains(reaction)) continue;
      favourites.add(reaction);
    }
    calls.add('favourites:${favourites.length}');
  }

  @override
  Future<List<String>?> loadAllowedReactions(String chatId) async {
    final value = allowed[chatId];
    return value == null ? null : List<String>.of(value);
  }

  @override
  Future<void> saveAllowedReactions(
    String chatId,
    List<String>? reactions,
  ) async {
    calls.add('allowed:$chatId:${reactions?.length ?? -1}');
    allowed[chatId] = reactions == null
        ? null
        : List<String>.of(reactions);
  }

  @override
  Future<SgNastaliqStyle> nastaliqStyleFor(String chatId) async {
    if (chatId.isNotEmpty && nastaliq.containsKey(chatId)) {
      return nastaliq[chatId]!;
    }
    return nastaliq[''] ?? SgNastaliqStyle.off;
  }

  @override
  Future<void> saveNastaliqStyle({
    String? chatId,
    required SgNastaliqStyle style,
  }) async {
    calls.add('nastaliq:${chatId ?? 'global'}:${sgNastaliqStyleToWire(style)}');
    nastaliq[chatId ?? ''] = style;
  }

  @override
  Future<String> sharedThemeModeFor(String chatId) async {
    if (themeError != null) throw themeError!;
    if (chatId.isNotEmpty && modes.containsKey(chatId)) {
      return sgSharedThemeModeFromWire(modes[chatId]);
    }
    return sgSharedThemeModeFromWire(modes['']);
  }

  @override
  Future<void> saveSharedThemeMode({
    String? chatId,
    required String mode,
  }) async {
    calls.add('themeMode:${chatId ?? 'global'}:$mode');
    modes[chatId ?? ''] = sgSharedThemeModeFromWire(mode);
  }

  @override
  Future<List<SgSharedThemeProposal>> loadThemeProposals(String chatId) async =>
      proposals.where((item) => item.chatId == chatId).toList().reversed
          .toList(growable: false);

  @override
  Future<SgSharedThemeProposal?> activeSharedTheme(String chatId) async {
    for (final proposal in proposals.reversed) {
      if (proposal.chatId == chatId && proposal.isAccepted) return proposal;
    }
    return null;
  }

  @override
  Future<SgSharedThemeProposal?> proposeSharedTheme({
    required String chatId,
    required String wallpaperId,
    required String accentId,
    required SgChatBubbleStyle bubbleStyle,
    bool fromOther = false,
    required int nowMs,
  }) async {
    final mode = await sharedThemeModeFor(chatId);
    if (mode == sgSharedThemeOff) throw const SgSharedThemeOffError();
    final auto = fromOther && mode == sgSharedThemeAutoContacts;
    final proposal = SgSharedThemeProposal(
      id: _id('thm'),
      chatId: chatId,
      wallpaperId: sgWallpaperById(wallpaperId).id,
      accentId: accentId,
      bubbleStyle: sgBubbleStyleToWire(bubbleStyle),
      proposedBy: fromOther ? 'other' : 'self',
      state: auto ? sgThemeProposalAccepted : sgThemeProposalPending,
      createdAtMs: nowMs,
      decidedAtMs: auto ? nowMs : null,
    );
    proposals.add(proposal);
    if (auto) await _apply(proposal);
    return proposal;
  }

  Future<void> _apply(SgSharedThemeProposal proposal) async {
    appearances[proposal.chatId] = SgChatAppearance(
      perChat: true,
      wallpaperId: proposal.wallpaperId == sgWallpaperDefaultId
          ? null
          : proposal.wallpaperId,
      accentId: proposal.accentId,
      bubbleStyleId: proposal.bubbleStyle == 'rounded'
          ? null
          : proposal.bubbleStyle,
    );
    calls.add('apply:${proposal.chatId}');
  }

  @override
  Future<SgSharedThemeProposal?> decideSharedTheme(
    String proposalId, {
    required bool accept,
    String decider = 'other',
    required int nowMs,
  }) async {
    final index = proposals.indexWhere((item) => item.id == proposalId);
    if (index < 0) return null;
    final old = proposals[index];
    if (!old.isPending) return old;
    if (decider == old.proposedBy) throw const SgThemeNotDeciderError();
    final updated = SgSharedThemeProposal(
      id: old.id,
      chatId: old.chatId,
      wallpaperId: old.wallpaperId,
      accentId: old.accentId,
      bubbleStyle: old.bubbleStyle,
      proposedBy: old.proposedBy,
      state: accept ? sgThemeProposalAccepted : sgThemeProposalDeclined,
      createdAtMs: old.createdAtMs,
      decidedAtMs: nowMs,
    );
    proposals[index] = updated;
    if (accept) await _apply(updated);
    return updated;
  }

  @override
  Future<void> switchOffSharedTheme(
    String chatId, {
    String? by,
    required int nowMs,
  }) async {
    for (var i = 0; i < proposals.length; i++) {
      final item = proposals[i];
      if (item.chatId == chatId && item.isAccepted) {
        proposals[i] = SgSharedThemeProposal(
          id: item.id,
          chatId: item.chatId,
          wallpaperId: item.wallpaperId,
          accentId: item.accentId,
          bubbleStyle: item.bubbleStyle,
          proposedBy: item.proposedBy,
          state: sgThemeProposalOff,
          createdAtMs: item.createdAtMs,
          decidedAtMs: nowMs,
        );
      }
    }
    appearances.remove(chatId);
    calls.add('switchOff:$chatId:${by ?? 'any'}');
  }

  @override
  Future<SgChatAppearance> loadAppearance(String chatId) async =>
      appearances[chatId] ?? const SgChatAppearance();
}
