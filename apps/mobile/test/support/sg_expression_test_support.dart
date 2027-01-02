// @summary In-memory test double for SgExpressionBackend used by P07B-S05 controller, widget and golden tests.
// SG:MSG-26 SG:MSG-27 SG:MSG-28 SG:MSG-29 SG:EXP-09 SG:EXP-11 STE-19 STE-20 STE-21 STE-39 STE-40
import 'dart:async';

import 'package:sargoshi/data/sg_expression.dart';
import 'package:sargoshi/data/sg_expression_repository.dart';

class FakeExpressionBackend implements SgExpressionBackend {
  final Map<String, SgCollection> collections = <String, SgCollection>{};
  final Map<String, List<SgCollectionItem>> items =
      <String, List<SgCollectionItem>>{};
  final Map<String, SgCollectionShare> shares = <String, SgCollectionShare>{};
  final Map<String, bool> contacts = <String, bool>{};
  final List<SgRepeatingSchedule> schedules = <SgRepeatingSchedule>[];
  final List<SgTextSticker> stickers = <SgTextSticker>[];
  final List<SgCustomReaction> reactions = <SgCustomReaction>[];
  final Map<String, List<String>> allowed = <String, List<String>>{};
  SgNastaliqStyle globalNastaliq = SgNastaliqStyle.off;
  final Map<String, SgNastaliqStyle> chatNastaliq = <String, SgNastaliqStyle>{};
  SgSharedThemeConsent globalConsent = SgSharedThemeConsent.ask;
  final Map<String, SgSharedThemeConsent> chatConsent =
      <String, SgSharedThemeConsent>{};
  final Map<String, SgSharedTheme> themes = <String, SgSharedTheme>{};
  final List<SgThemeProposal> proposals = <SgThemeProposal>[];
  final List<String> calls = <String>[];
  Object? error;
  Completer<void>? gate;
  int nextId = 0;

  Future<void> _check() async {
    final g = gate;
    if (g != null) await g.future;
    final e = error;
    if (e != null) throw e;
  }

  String _id(String prefix) => '${prefix}_${++nextId}';

  @override
  Future<List<SgCollection>> listCollections() async {
    await _check();
    final list = collections.values.toList()
      ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    return list
        .map((c) => c.copyWith(itemCount: items[c.id]?.length ?? 0))
        .toList(growable: false);
  }

  @override
  Future<SgCollection> saveCollection({
    String? id,
    required String name,
    required String colorId,
    int? sortOrder,
    required int nowMs,
  }) async {
    await _check();
    if (name.trim().isEmpty) {
      throw const SgExpressionException('empty_name');
    }
    final existing = id == null ? null : collections[id];
    final collection = SgCollection(
      id: existing?.id ?? id ?? _id('col'),
      name: name.trim(),
      colorId: colorId,
      sortOrder: existing?.sortOrder ?? sortOrder ?? collections.length,
      createdAtMs: existing?.createdAtMs ?? nowMs,
      updatedAtMs: nowMs,
    );
    collections[collection.id] = collection;
    return collection;
  }

  @override
  Future<void> deleteCollection(String id) async {
    await _check();
    collections.remove(id);
    items.remove(id);
  }

  @override
  Future<void> reorderCollections(List<String> ids, {required int nowMs}) async {
    await _check();
    for (var i = 0; i < ids.length; i++) {
      final c = collections[ids[i]];
      if (c != null) collections[ids[i]] = c.copyWith(sortOrder: i);
    }
  }

  @override
  Future<void> addCollectionItem(
    String collectionId,
    String kind,
    String refId, {
    required int nowMs,
  }) async {
    await _check();
    items.putIfAbsent(collectionId, () => <SgCollectionItem>[]).add(
      SgCollectionItem(
        collectionId: collectionId,
        kind: kind,
        refId: refId,
        addedAtMs: nowMs,
        preview: 'preview $refId',
      ),
    );
  }

  @override
  Future<void> removeCollectionItem(
    String collectionId,
    String kind,
    String refId,
  ) async {
    await _check();
    items[collectionId]?.removeWhere(
      (item) => item.kind == kind && item.refId == refId,
    );
  }

  @override
  Future<List<SgCollectionItem>> collectionItems(String collectionId) async {
    await _check();
    return List<SgCollectionItem>.of(items[collectionId] ?? const []);
  }

  @override
  Future<SgCollectionShare> shareCollection(
    String collectionId,
    String chatId, {
    required int nowMs,
  }) async {
    await _check();
    final token = 'ctok${shares.length + 1}';
    final share = SgCollectionShare(
      token: token,
      collectionId: collectionId,
      chatId: chatId,
      createdBy: 'self',
      createdAtMs: nowMs,
      revoked: false,
    );
    shares[token] = share;
    return share;
  }

  @override
  Future<void> revokeCollectionShare(String token) async {
    await _check();
    final share = shares[token];
    if (share != null) {
      shares[token] = SgCollectionShare(
        token: share.token,
        collectionId: share.collectionId,
        chatId: share.chatId,
        createdBy: share.createdBy,
        createdAtMs: share.createdAtMs,
        revoked: true,
      );
    }
  }

  @override
  Future<SgCollectionShare?> resolveCollectionShare(
    String token, {
    required String chatId,
  }) async {
    await _check();
    final share = shares[token];
    if (share == null || share.revoked || share.chatId != chatId) return null;
    return share;
  }

  @override
  Future<String> exportCollectionMarkdown(String collectionId) async {
    await _check();
    final collection = collections[collectionId];
    if (collection == null) {
      throw const SgExpressionException('collection_not_found');
    }
    final buffer = StringBuffer('# ${collection.name}\n');
    for (final item in items[collectionId] ?? const <SgCollectionItem>[]) {
      buffer.writeln('- ${item.preview}');
    }
    return buffer.toString();
  }

  @override
  Future<List<SgRepeatingSchedule>> listScheduled(String chatId) async {
    await _check();
    return schedules.where((s) => s.chatId == chatId).toList(growable: false);
  }

  @override
  Future<SgRepeatingSchedule> saveRepeating({
    String? id,
    required String chatId,
    required String body,
    required int releaseAtMs,
    required SgRepeatRule rule,
    int? repeatEndAtMs,
    required int nowMs,
  }) async {
    await _check();
    final schedule = SgRepeatingSchedule(
      id: id ?? _id('sched'),
      chatId: chatId,
      body: body.trim(),
      releaseAtMs: releaseAtMs,
      rule: rule,
      repeatEndAtMs: repeatEndAtMs,
      paused: false,
      skippedCount: 0,
      state: 'scheduled',
      createdAtMs: nowMs,
    );
    schedules.removeWhere((s) => s.id == schedule.id);
    schedules.add(schedule);
    return schedule;
  }

  @override
  Future<void> skipNext(String id, {required int nowMs}) async {
    await _check();
    final index = schedules.indexWhere((s) => s.id == id);
    if (index < 0) return;
    final s = schedules[index];
    if (s.rule == SgRepeatRule.none) return;
    var next = sgNextOccurrenceMs(s.releaseAtMs, s.rule);
    while (next <= nowMs) {
      next = sgNextOccurrenceMs(next, s.rule);
    }
    final end = s.repeatEndAtMs;
    final done = end != null && end > 0 && next > end;
    schedules[index] = SgRepeatingSchedule(
      id: s.id,
      chatId: s.chatId,
      body: s.body,
      releaseAtMs: done ? s.releaseAtMs : next,
      rule: s.rule,
      repeatEndAtMs: s.repeatEndAtMs,
      paused: s.paused,
      skippedCount: s.skippedCount + 1,
      state: done ? 'completed' : s.state,
      createdAtMs: s.createdAtMs,
    );
  }

  @override
  Future<void> pauseRepeat(String id, bool paused, {required int nowMs}) async {
    await _check();
    final index = schedules.indexWhere((s) => s.id == id);
    if (index < 0) return;
    final s = schedules[index];
    schedules[index] = SgRepeatingSchedule(
      id: s.id,
      chatId: s.chatId,
      body: s.body,
      releaseAtMs: s.releaseAtMs,
      rule: s.rule,
      repeatEndAtMs: s.repeatEndAtMs,
      paused: paused,
      skippedCount: s.skippedCount,
      state: paused ? 'paused' : 'scheduled',
      createdAtMs: s.createdAtMs,
    );
  }

  @override
  Future<void> deleteScheduled(String id) async {
    await _check();
    schedules.removeWhere((s) => s.id == id);
  }

  @override
  Future<List<SgTextSticker>> listTextStickers() async {
    await _check();
    return List<SgTextSticker>.of(stickers)
      ..sort((a, b) {
        if (a.favourite != b.favourite) return a.favourite ? -1 : 1;
        return b.createdAtMs.compareTo(a.createdAtMs);
      });
  }

  @override
  Future<SgTextSticker> saveTextSticker({
    String? id,
    required String phrase,
    required String styleId,
    required int nowMs,
  }) async {
    await _check();
    if (phrase.trim().isEmpty) {
      throw const SgExpressionException('empty_phrase');
    }
    final sticker = SgTextSticker(
      id: id ?? _id('tstk'),
      phrase: phrase.trim(),
      styleId: sgTextStickerStyleById(styleId).id,
      favourite: false,
      createdAtMs: nowMs,
    );
    stickers.removeWhere((s) => s.id == sticker.id);
    stickers.add(sticker);
    return sticker;
  }

  @override
  Future<void> setTextStickerFavourite(String id, bool favourite) async {
    await _check();
    final index = stickers.indexWhere((s) => s.id == id);
    if (index < 0) return;
    final s = stickers[index];
    stickers[index] = SgTextSticker(
      id: s.id,
      phrase: s.phrase,
      styleId: s.styleId,
      favourite: favourite,
      createdAtMs: s.createdAtMs,
    );
  }

  @override
  Future<void> deleteTextSticker(String id) async {
    await _check();
    stickers.removeWhere((s) => s.id == id);
  }

  @override
  Future<List<SgCustomReaction>> listCustomReactions() async {
    await _check();
    return List<SgCustomReaction>.of(reactions);
  }

  @override
  Future<SgCustomReaction> addCustomReaction({
    required String emoji,
    String? stickerId,
    required int nowMs,
  }) async {
    await _check();
    if (emoji.trim().isEmpty && (stickerId == null || stickerId.trim().isEmpty)) {
      throw const SgExpressionException('empty_reaction');
    }
    final reaction = SgCustomReaction(
      id: _id('creact'),
      emoji: emoji.trim(),
      stickerId: stickerId,
      favourite: false,
      createdAtMs: nowMs,
    );
    reactions.add(reaction);
    return reaction;
  }

  @override
  Future<void> setCustomReactionFavourite(String id, bool favourite) async {
    await _check();
    final index = reactions.indexWhere((r) => r.id == id);
    if (index < 0) return;
    final r = reactions[index];
    reactions[index] = SgCustomReaction(
      id: r.id,
      emoji: r.emoji,
      stickerId: r.stickerId,
      favourite: favourite,
      createdAtMs: r.createdAtMs,
    );
  }

  @override
  Future<void> deleteCustomReaction(String id) async {
    await _check();
    reactions.removeWhere((r) => r.id == id);
  }

  @override
  Future<List<String>> allowedReactionsForChat(String chatId) async {
    await _check();
    return List<String>.of(allowed[chatId] ?? const <String>[]);
  }

  @override
  Future<void> setAllowedReactionsForChat(
    String chatId,
    List<String> values,
  ) async {
    await _check();
    allowed[chatId] = List<String>.of(values);
  }

  @override
  Future<SgNastaliqStyle> nastaliqStyle(String chatId) async {
    await _check();
    return chatNastaliq[chatId] ?? globalNastaliq;
  }

  @override
  Future<void> setNastaliqStyle({
    String? chatId,
    required SgNastaliqStyle style,
  }) async {
    await _check();
    if (chatId == null) {
      globalNastaliq = style;
    } else {
      chatNastaliq[chatId] = style;
    }
  }

  @override
  Future<SgSharedThemeConsent> sharedThemeConsent(String chatId) async {
    await _check();
    return chatConsent[chatId] ?? globalConsent;
  }

  @override
  Future<void> setSharedThemeConsent({
    String? chatId,
    required SgSharedThemeConsent consent,
  }) async {
    await _check();
    if (chatId == null) {
      globalConsent = consent;
    } else {
      chatConsent[chatId] = consent;
    }
  }

  @override
  Future<SgSharedTheme?> activeSharedTheme(String chatId) async {
    await _check();
    return themes[chatId];
  }

  @override
  Future<SgThemeProposal?> latestThemeProposal(String chatId) async {
    await _check();
    for (final proposal in proposals.reversed) {
      if (proposal.chatId == chatId) return proposal;
    }
    return null;
  }

  @override
  Future<SgThemeProposal> proposeSharedTheme({
    required String chatId,
    required String wallpaper,
    required String accent,
    required String bubbleStyle,
    required int nowMs,
    bool fromOther = false,
  }) async {
    await _check();
    var proposal = SgThemeProposal(
      id: _id('theme'),
      chatId: chatId,
      wallpaper: wallpaper,
      accent: accent,
      bubbleStyle: bubbleStyle,
      proposedBy: fromOther ? 'other' : 'self',
      state: SgThemeProposalState.pending,
      createdAtMs: nowMs,
    );
    final consent = chatConsent[chatId] ?? globalConsent;
    if (consent == SgSharedThemeConsent.off) {
      proposal = SgThemeProposal(
        id: proposal.id,
        chatId: chatId,
        wallpaper: wallpaper,
        accent: accent,
        bubbleStyle: bubbleStyle,
        proposedBy: proposal.proposedBy,
        state: SgThemeProposalState.declined,
        createdAtMs: nowMs,
        decidedAtMs: nowMs,
      );
    } else if (consent == SgSharedThemeConsent.autoAcceptContacts &&
        contacts[chatId] == true) {
      proposal = SgThemeProposal(
        id: proposal.id,
        chatId: chatId,
        wallpaper: wallpaper,
        accent: accent,
        bubbleStyle: bubbleStyle,
        proposedBy: proposal.proposedBy,
        state: SgThemeProposalState.accepted,
        createdAtMs: nowMs,
        decidedAtMs: nowMs,
      );
      themes[chatId] = SgSharedTheme(
        chatId: chatId,
        wallpaper: wallpaper,
        accent: accent,
        bubbleStyle: bubbleStyle,
        agreedBy: 'both',
        updatedAtMs: nowMs,
      );
    }
    proposals.add(proposal);
    return proposal;
  }

  @override
  Future<SgThemeProposal?> decideThemeProposal(
    String proposalId, {
    required bool accept,
    required int nowMs,
  }) async {
    await _check();
    final index = proposals.indexWhere((p) => p.id == proposalId);
    if (index < 0) return null;
    final p = proposals[index];
    final updated = SgThemeProposal(
      id: p.id,
      chatId: p.chatId,
      wallpaper: p.wallpaper,
      accent: p.accent,
      bubbleStyle: p.bubbleStyle,
      proposedBy: p.proposedBy,
      state: accept ? SgThemeProposalState.accepted : SgThemeProposalState.declined,
      createdAtMs: p.createdAtMs,
      decidedAtMs: nowMs,
    );
    proposals[index] = updated;
    if (accept) {
      themes[p.chatId] = SgSharedTheme(
        chatId: p.chatId,
        wallpaper: p.wallpaper,
        accent: p.accent,
        bubbleStyle: p.bubbleStyle,
        agreedBy: 'both',
        updatedAtMs: nowMs,
      );
    }
    return updated;
  }

  @override
  Future<void> switchOffSharedTheme(
    String chatId,
    String actor, {
    required int nowMs,
  }) async {
    await _check();
    calls.add('switchOff:$chatId:$actor');
    themes.remove(chatId);
    for (var i = 0; i < proposals.length; i++) {
      final p = proposals[i];
      if (p.chatId == chatId && p.isPending) {
        proposals[i] = SgThemeProposal(
          id: p.id,
          chatId: p.chatId,
          wallpaper: p.wallpaper,
          accent: p.accent,
          bubbleStyle: p.bubbleStyle,
          proposedBy: p.proposedBy,
          state: SgThemeProposalState.declined,
          createdAtMs: p.createdAtMs,
          decidedAtMs: nowMs,
        );
      }
    }
  }
}
