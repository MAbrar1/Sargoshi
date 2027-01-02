// SG:MSG-26 MSG-27 MSG-28 MSG-29 EXP-09 EXP-11
// @summary Controllers for P07B-S05: saved collections with share and export, repeating scheduled messages with skip and pause, and the expression controller for text stickers, custom reactions, Nastaliq style and shared chat theme consent.
// SG:MSG-26 — collections list, create, edit, reorder, items, read-only chat share and offline export.
// SG:MSG-27 — scheduled and repeating message list, skip-next and pause without deleting.
// SG:MSG-28 — text sticker list, save, favourite and delete.
// SG:MSG-29 — custom reactions, favourites and per-chat allowed sets.
// SG:EXP-09 — Nastaliq message style per chat and global.
// SG:EXP-11 — shared chat theme proposal, consent, accept, decline and switch off.
import 'package:flutter/foundation.dart';

import '../../../data/sg_expression.dart';
import '../../../data/sg_expression_repository.dart';

enum SgExpressionStatus { loading, ready, empty, error, offline, permissionDenied }

/// Marker thrown by test doubles to emulate an offline transport failure.
class SgExpressionOfflineSignal implements Exception {
  const SgExpressionOfflineSignal();
}

SgExpressionStatus _statusFor(Object error) {
  if (error is SgExpressionOfflineSignal) return SgExpressionStatus.offline;
  if (error is SgExpressionException) {
    if (error.code == 'offline') return SgExpressionStatus.offline;
    if (error.code == 'permission_denied') {
      return SgExpressionStatus.permissionDenied;
    }
  }
  return SgExpressionStatus.error;
}

String? _codeFor(Object error) =>
    error is SgExpressionException ? error.code : null;

/// Drives the Saved collections screen SCR-045. SG:MSG-26
class SgCollectionsController extends ChangeNotifier {
  SgCollectionsController({
    required this.backend,
    int Function()? clockMs,
  }) : clockMs = clockMs ?? (() => DateTime.now().millisecondsSinceEpoch);

  final SgExpressionBackend backend;
  final int Function() clockMs;
  bool _disposed = false;

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  SgExpressionStatus status = SgExpressionStatus.loading;
  String? errorCode;
  List<SgCollection> collections = const <SgCollection>[];
  String? selectedId;
  List<SgCollectionItem> items = const <SgCollectionItem>[];
  SgCollectionShare? share;
  String? exportText;

  Future<void> load() async {
    status = SgExpressionStatus.loading;
    errorCode = null;
    _notify();
    try {
      collections = await backend.listCollections();
      if (collections.isEmpty) {
        selectedId = null;
        items = const <SgCollectionItem>[];
        status = SgExpressionStatus.empty;
      } else {
        if (selectedId == null ||
            !collections.any((item) => item.id == selectedId)) {
          selectedId = collections.first.id;
        }
        items = await backend.collectionItems(selectedId!);
        status = SgExpressionStatus.ready;
      }
    } on Object catch (error) {
      errorCode = _codeFor(error);
      status = _statusFor(error);
    }
    _notify();
  }

  Future<void> select(String collectionId) async {
    selectedId = collectionId;
    share = null;
    exportText = null;
    try {
      items = await backend.collectionItems(collectionId);
    } on Object catch (error) {
      errorCode = _codeFor(error);
      status = _statusFor(error);
    }
    _notify();
  }

  Future<bool> saveCollection({
    String? id,
    required String name,
    required String colorId,
  }) async {
    errorCode = null;
    try {
      final saved = await backend.saveCollection(
        id: id,
        name: name,
        colorId: colorId,
        nowMs: clockMs(),
      );
      selectedId = saved.id;
      await load();
      return true;
    } on Object catch (error) {
      errorCode = _codeFor(error);
      status = _statusFor(error);
      _notify();
      return false;
    }
  }

  Future<void> deleteCollection(String id) async {
    try {
      await backend.deleteCollection(id);
      if (selectedId == id) selectedId = null;
      await load();
    } on Object catch (error) {
      errorCode = _codeFor(error);
      status = _statusFor(error);
      _notify();
    }
  }

  Future<void> moveCollection(String id, int delta) async {
    final index = collections.indexWhere((item) => item.id == id);
    final next = index + delta;
    if (index < 0 || next < 0 || next >= collections.length) return;
    final ids = collections.map((item) => item.id).toList();
    final moved = ids.removeAt(index);
    ids.insert(next, moved);
    try {
      await backend.reorderCollections(ids, nowMs: clockMs());
      await load();
    } on Object catch (error) {
      errorCode = _codeFor(error);
      status = _statusFor(error);
      _notify();
    }
  }

  Future<void> addItem(String kind, String refId) async {
    final collectionId = selectedId;
    if (collectionId == null) return;
    try {
      await backend.addCollectionItem(
        collectionId,
        kind,
        refId,
        nowMs: clockMs(),
      );
      await load();
    } on Object catch (error) {
      errorCode = _codeFor(error);
      status = _statusFor(error);
      _notify();
    }
  }

  Future<void> removeItem(String kind, String refId) async {
    final collectionId = selectedId;
    if (collectionId == null) return;
    try {
      await backend.removeCollectionItem(collectionId, kind, refId);
      await load();
    } on Object catch (error) {
      errorCode = _codeFor(error);
      status = _statusFor(error);
      _notify();
    }
  }

  Future<void> shareWithChat(String chatId) async {
    final collectionId = selectedId;
    if (collectionId == null) return;
    try {
      share = await backend.shareCollection(
        collectionId,
        chatId,
        nowMs: clockMs(),
      );
    } on Object catch (error) {
      errorCode = _codeFor(error);
      status = _statusFor(error);
    }
    _notify();
  }

  Future<void> exportOffline() async {
    final collectionId = selectedId;
    if (collectionId == null) return;
    try {
      exportText = await backend.exportCollectionMarkdown(collectionId);
    } on Object catch (error) {
      errorCode = _codeFor(error);
      status = _statusFor(error);
    }
    _notify();
  }
}

/// Drives SCR-043 scheduled and repeating messages. SG:MSG-27
class SgScheduledController extends ChangeNotifier {
  SgScheduledController({
    required this.backend,
    required this.chatId,
    int Function()? clockMs,
  }) : clockMs = clockMs ?? (() => DateTime.now().millisecondsSinceEpoch);

  final SgExpressionBackend backend;
  final String chatId;
  final int Function() clockMs;
  bool _disposed = false;

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  SgExpressionStatus status = SgExpressionStatus.loading;
  String? errorCode;
  List<SgRepeatingSchedule> items = const <SgRepeatingSchedule>[];

  Future<void> load() async {
    status = SgExpressionStatus.loading;
    errorCode = null;
    _notify();
    try {
      items = await backend.listScheduled(chatId);
      status = items.isEmpty
          ? SgExpressionStatus.empty
          : SgExpressionStatus.ready;
    } on Object catch (error) {
      errorCode = _codeFor(error);
      status = _statusFor(error);
    }
    _notify();
  }

  Future<bool> saveRepeating({
    String? id,
    required String body,
    required int releaseAtMs,
    required SgRepeatRule rule,
    int? repeatEndAtMs,
  }) async {
    errorCode = null;
    try {
      await backend.saveRepeating(
        id: id,
        chatId: chatId,
        body: body,
        releaseAtMs: releaseAtMs,
        rule: rule,
        repeatEndAtMs: repeatEndAtMs,
        nowMs: clockMs(),
      );
      await load();
      return true;
    } on Object catch (error) {
      errorCode = _codeFor(error);
      status = _statusFor(error);
      _notify();
      return false;
    }
  }

  Future<void> skipNext(String id) async {
    try {
      await backend.skipNext(id, nowMs: clockMs());
      await load();
    } on Object catch (error) {
      errorCode = _codeFor(error);
      status = _statusFor(error);
      _notify();
    }
  }

  Future<void> togglePause(SgRepeatingSchedule schedule) async {
    try {
      await backend.pauseRepeat(schedule.id, !schedule.paused, nowMs: clockMs());
      await load();
    } on Object catch (error) {
      errorCode = _codeFor(error);
      status = _statusFor(error);
      _notify();
    }
  }

  Future<void> delete(String id) async {
    try {
      await backend.deleteScheduled(id);
      await load();
    } on Object catch (error) {
      errorCode = _codeFor(error);
      status = _statusFor(error);
      _notify();
    }
  }
}

/// Drives text stickers, custom reactions, Nastaliq style and shared theme
/// sheets for one chat. SG:MSG-28 SG:MSG-29 SG:EXP-09 SG:EXP-11
class SgExpressionController extends ChangeNotifier {
  SgExpressionController({
    required this.backend,
    required this.chatId,
    int Function()? clockMs,
  }) : clockMs = clockMs ?? (() => DateTime.now().millisecondsSinceEpoch);

  final SgExpressionBackend backend;
  final String chatId;
  final int Function() clockMs;
  bool _disposed = false;

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  SgExpressionStatus status = SgExpressionStatus.loading;
  String? errorCode;
  List<SgTextSticker> stickers = const <SgTextSticker>[];
  List<SgCustomReaction> reactions = const <SgCustomReaction>[];
  List<String> allowedReactions = const <String>[];
  SgNastaliqStyle nastaliq = SgNastaliqStyle.off;
  SgSharedThemeConsent themeConsent = SgSharedThemeConsent.ask;
  SgSharedTheme? activeTheme;
  SgThemeProposal? proposal;

  Future<void> load() async {
    status = SgExpressionStatus.loading;
    errorCode = null;
    _notify();
    try {
      await _loadAll();
      status = SgExpressionStatus.ready;
    } on Object catch (error) {
      errorCode = _codeFor(error);
      status = _statusFor(error);
    }
    _notify();
  }

  Future<void> _loadAll() async {
    stickers = await backend.listTextStickers();
    reactions = await backend.listCustomReactions();
    allowedReactions = await backend.allowedReactionsForChat(chatId);
    nastaliq = await backend.nastaliqStyle(chatId);
    themeConsent = await backend.sharedThemeConsent(chatId);
    activeTheme = await backend.activeSharedTheme(chatId);
    proposal = await backend.latestThemeProposal(chatId);
  }

  Future<void> refresh() async {
    try {
      await _loadAll();
      status = SgExpressionStatus.ready;
    } on Object catch (error) {
      errorCode = _codeFor(error);
      status = _statusFor(error);
    }
    _notify();
  }

  Future<bool> saveTextSticker({
    String? id,
    required String phrase,
    required String styleId,
  }) async {
    errorCode = null;
    try {
      await backend.saveTextSticker(
        id: id,
        phrase: phrase,
        styleId: styleId,
        nowMs: clockMs(),
      );
      await refresh();
      return true;
    } on Object catch (error) {
      errorCode = _codeFor(error);
      status = _statusFor(error);
      _notify();
      return false;
    }
  }

  Future<void> toggleStickerFavourite(SgTextSticker sticker) async {
    try {
      await backend.setTextStickerFavourite(sticker.id, !sticker.favourite);
      await refresh();
    } on Object catch (error) {
      errorCode = _codeFor(error);
      status = _statusFor(error);
      _notify();
    }
  }

  Future<void> deleteSticker(String id) async {
    try {
      await backend.deleteTextSticker(id);
      await refresh();
    } on Object catch (error) {
      errorCode = _codeFor(error);
      status = _statusFor(error);
      _notify();
    }
  }

  Future<bool> addReaction({required String emoji, String? stickerId}) async {
    errorCode = null;
    try {
      await backend.addCustomReaction(
        emoji: emoji,
        stickerId: stickerId,
        nowMs: clockMs(),
      );
      await refresh();
      return true;
    } on Object catch (error) {
      errorCode = _codeFor(error);
      status = _statusFor(error);
      _notify();
      return false;
    }
  }

  Future<void> toggleReactionFavourite(SgCustomReaction reaction) async {
    try {
      await backend.setCustomReactionFavourite(
        reaction.id,
        !reaction.favourite,
      );
      await refresh();
    } on Object catch (error) {
      errorCode = _codeFor(error);
      status = _statusFor(error);
      _notify();
    }
  }

  Future<void> deleteReaction(String id) async {
    try {
      await backend.deleteCustomReaction(id);
      await refresh();
    } on Object catch (error) {
      errorCode = _codeFor(error);
      status = _statusFor(error);
      _notify();
    }
  }

  Future<void> setAllowedReactions(List<String> allowed) async {
    try {
      await backend.setAllowedReactionsForChat(chatId, allowed);
      await refresh();
    } on Object catch (error) {
      errorCode = _codeFor(error);
      status = _statusFor(error);
      _notify();
    }
  }

  Future<void> setNastaliq(SgNastaliqStyle style, {bool global = false}) async {
    try {
      await backend.setNastaliqStyle(
        chatId: global ? null : chatId,
        style: style,
      );
      await refresh();
    } on Object catch (error) {
      errorCode = _codeFor(error);
      status = _statusFor(error);
      _notify();
    }
  }

  Future<void> setThemeConsent(
    SgSharedThemeConsent consent, {
    bool global = false,
  }) async {
    try {
      await backend.setSharedThemeConsent(
        chatId: global ? null : chatId,
        consent: consent,
      );
      await refresh();
    } on Object catch (error) {
      errorCode = _codeFor(error);
      status = _statusFor(error);
      _notify();
    }
  }

  Future<bool> proposeTheme({
    required String wallpaper,
    required String accent,
    required String bubbleStyle,
  }) async {
    errorCode = null;
    try {
      proposal = await backend.proposeSharedTheme(
        chatId: chatId,
        wallpaper: wallpaper,
        accent: accent,
        bubbleStyle: bubbleStyle,
        nowMs: clockMs(),
        fromOther: false,
      );
      await refresh();
      return true;
    } on Object catch (error) {
      errorCode = _codeFor(error);
      status = _statusFor(error);
      _notify();
      return false;
    }
  }

  Future<void> decideProposal(SgThemeProposal current, bool accept) async {
    try {
      proposal = await backend.decideThemeProposal(
            current.id,
            accept: accept,
            nowMs: clockMs(),
          ) ??
          current;
      await refresh();
    } on Object catch (error) {
      errorCode = _codeFor(error);
      status = _statusFor(error);
      _notify();
    }
  }

  Future<void> switchOffTheme({String actor = 'self'}) async {
    try {
      await backend.switchOffSharedTheme(chatId, actor, nowMs: clockMs());
      await refresh();
    } on Object catch (error) {
      errorCode = _codeFor(error);
      status = _statusFor(error);
      _notify();
    }
  }
}
