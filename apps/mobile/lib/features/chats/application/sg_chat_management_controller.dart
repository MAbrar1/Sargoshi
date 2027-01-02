// @summary Chat management controllers for P07B-S06: light chat lock with idle re-auth, smart folder rules and preview counts, mentions and replies filter, needs-reply markers with local habit learning, bulk actions with undo and clean-up rules with undo.
// SG:ORG-09 SG:ORG-10 SG:ORG-11 SG:ORG-12 SG:ORG-14 SG:ORG-15 SG:STE-22 SG:STE-23 SG:STE-24 SG:STE-25 SG:STE-43 SG:SCR-050 SG:SCR-051 SG:SCR-209 SG:SCR-210
import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';

import '../../../data/sg_chat_management.dart';
import '../../../data/sg_chat_management_repository.dart';

enum SgManagementStatus { loading, ready, empty, error, offline, permissionDenied }

/// Offline signal raised by the chat management layer. SG:ORG-11 ORG-15
class SgChatManagementOffline implements Exception {
  const SgChatManagementOffline();
}

/// Permission denied signal raised by the chat management layer.
/// SG:ORG-15
class SgChatManagementPermission implements Exception {
  const SgChatManagementPermission();
}

/// Drives light locks, smart folders, mentions and replies, needs-reply
/// markers, bulk actions and clean-up for the chat list. SG:ORG-09..15
class SgChatManagementController extends ChangeNotifier {
  SgChatManagementController({
    required this.backend,
    this.username = 'me',
    int Function()? clockMs,
    Random? random,
  }) : clockMs = clockMs ?? (() => DateTime.now().millisecondsSinceEpoch),
       _random = random ?? Random.secure();

  final SgChatManagementBackend backend;
  final String username;
  final int Function() clockMs;
  final Random _random;

  SgManagementStatus _status = SgManagementStatus.loading;
  SgManagementStatus get status => _status;
  bool _disposed = false;

  bool mentionsFilterOn = SgMentionsFilterSetting.defaultValue;
  bool needsReplyOn = SgNeedsReplySetting.defaultValue;
  int autoArchiveDays = SgAutoArchiveSetting.defaultValue;
  int learnedReplyDelayMs = sgNeedsReplyDefaultMs;

  Map<String, SgChatLock> locks = <String, SgChatLock>{};
  List<SgMentionReplyItem> mentionsReplies = <SgMentionReplyItem>[];
  List<SgNeedsReplyItem> needsReplyItems = <SgNeedsReplyItem>[];
  List<SgSmartFolder> smartFolders = <SgSmartFolder>[];
  Map<String, int> smartFolderCounts = <String, int>{};
  List<SgCleanupSuggestion> cleanupSuggestions = <SgCleanupSuggestion>[];
  SgCleanupUndo? lastCleanupUndo;
  SgChatBulkUndo? lastBulkUndo;

  final Set<String> selectedChatIds = <String>{};
  bool selecting = false;
  bool busy = false;

  bool get mentionsStripVisible => mentionsFilterOn && mentionsReplies.isNotEmpty;
  bool get needsReplyVisible => needsReplyOn && needsReplyItems.isNotEmpty;

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  String _newId(String prefix, int nowMs) =>
      '$prefix-${nowMs.toRadixString(36)}-${_random.nextInt(1 << 20).toRadixString(36)}';

  SgManagementStatus _classify(Object error) {
    if (error is SgChatManagementOffline) return SgManagementStatus.offline;
    if (error is SgChatManagementPermission) {
      return SgManagementStatus.permissionDenied;
    }
    return SgManagementStatus.error;
  }

  bool _readBool(String? raw, bool fallback) => switch (raw) {
    'true' || '1' => true,
    'false' || '0' => false,
    _ => fallback,
  };

  /// Loads settings, locks, smart folders, mentions and replies and
  /// needs-reply markers from the encrypted database. SG:ORG-09..12
  Future<void> load() async {
    _status = SgManagementStatus.loading;
    _notify();
    try {
      mentionsFilterOn = _readBool(
        await backend.readSetting(SgChatManagementKeys.mentionsFilter),
        SgMentionsFilterSetting.defaultValue,
      );
      needsReplyOn = _readBool(
        await backend.readSetting(SgChatManagementKeys.needsReply),
        SgNeedsReplySetting.defaultValue,
      );
      final rawDays = await backend.readSetting(
        SgChatManagementKeys.autoArchiveDays,
      );
      final days = int.tryParse(rawDays ?? '');
      autoArchiveDays = SgAutoArchiveSetting.options.contains(days)
          ? days!
          : SgAutoArchiveSetting.defaultValue;
      learnedReplyDelayMs = await backend.learnedReplyDelayMs();
      final lockList = await backend.listLocks();
      locks = <String, SgChatLock>{
        for (final lock in lockList) lock.chatId: lock,
      };
      smartFolders = await backend.listSmartFolders();
      smartFolderCounts = await backend.smartFolderCounts(smartFolders);
      await _loadFeeds();
      _status = SgManagementStatus.ready;
    } on Object catch (error) {
      _status = _classify(error);
    }
    _notify();
  }

  Future<void> _loadFeeds() async {
    final now = clockMs();
    mentionsReplies = mentionsFilterOn
        ? await backend.listMentionsReplies(username: username, nowMs: now)
        : <SgMentionReplyItem>[];
    needsReplyItems = needsReplyOn
        ? await backend.listNeedsReply(now)
        : <SgNeedsReplyItem>[];
    cleanupSuggestions = await backend.cleanupSuggestions(
      inactiveDays: autoArchiveDays,
      maxMediaBytes: sgLargeMediaThresholdBytes,
      nowMs: now,
    );
  }

  Future<void> refresh() => load();

  /// Turns the mentions and replies filter on or off. SG:ORG-11 STE-24
  Future<void> setMentionsFilter(bool value) async {
    mentionsFilterOn = value;
    _notify();
    try {
      await backend.writeSetting(
        SgChatManagementKeys.mentionsFilter,
        value ? 'true' : 'false',
      );
      await _loadFeeds();
      _status = SgManagementStatus.ready;
    } on Object catch (error) {
      _status = _classify(error);
    }
    _notify();
  }

  /// Turns needs-reply markers on or off. SG:ORG-12 STE-25
  Future<void> setNeedsReplyEnabled(bool value) async {
    needsReplyOn = value;
    _notify();
    try {
      await backend.writeSetting(
        SgChatManagementKeys.needsReply,
        value ? 'true' : 'false',
      );
      await _loadFeeds();
      _status = SgManagementStatus.ready;
    } on Object catch (error) {
      _status = _classify(error);
    }
    _notify();
  }

  /// Clears one mention or reply as read and drops it from the jump strip.
  /// SG:ORG-11
  Future<void> markMentionRead(String messageId) async {
    try {
      await backend.markMentionsRead(<String>[messageId], clockMs());
      mentionsReplies = mentionsReplies
          .where((item) => item.messageId != messageId)
          .toList();
      _status = SgManagementStatus.ready;
    } on Object catch (error) {
      _status = _classify(error);
    }
    _notify();
  }

  /// Jumps to the chat for one mention or reply and clears it as read.
  /// SG:ORG-11
  Future<String?> openMentionReply(String messageId) async {
    final item = mentionsReplies
        .where((entry) => entry.messageId == messageId)
        .firstOrNull;
    if (item == null) return null;
    await markMentionRead(messageId);
    return item.chatId;
  }

  SgChatLock? lockFor(String chatId) => locks[chatId];

  /// Turns the light chat lock on or off for one chat. SG:ORG-09 STE-22
  Future<void> setChatLock(
    String chatId, {
    required bool locked,
    int idleMinutes = 0,
    bool neutralRow = false,
  }) async {
    try {
      await backend.setLock(
        chatId,
        locked: locked,
        idleMinutes: idleMinutes,
        neutralRow: neutralRow,
        unlockedAtMs: null,
      );
      locks = <String, SgChatLock>{
        ...locks,
        chatId: SgChatLock(
          chatId: chatId,
          locked: locked,
          idleMinutes: locked ? idleMinutes : 0,
          neutralRow: locked && neutralRow,
        ),
      };
      _status = SgManagementStatus.ready;
    } on Object catch (error) {
      _status = _classify(error);
    }
    _notify();
  }

  /// True when opening this chat needs a biometric re-auth before the idle
  /// window. SG:ORG-09
  bool needsBiometricAt(String chatId, int nowMs) {
    final lock = locks[chatId];
    if (lock == null) return false;
    final unlockedAt = lock.unlockedAtMs;
    if (unlockedAt > 0) {
      final fresh = SgChatLock(
        chatId: lock.chatId,
        locked: lock.locked,
        idleMinutes: lock.idleMinutes,
        neutralRow: lock.neutralRow,
        unlockedAtMs: unlockedAt,
      );
      return fresh.needsReauthAt(nowMs);
    }
    return lock.needsReauthAt(nowMs);
  }

  /// Records a successful biometric check for a locked chat. SG:ORG-09
  void markUnlocked(String chatId, int nowMs) {
    final lock = locks[chatId];
    if (lock == null) return;
    locks = <String, SgChatLock>{
      ...locks,
      chatId: SgChatLock(
        chatId: lock.chatId,
        locked: lock.locked,
        idleMinutes: lock.idleMinutes,
        neutralRow: lock.neutralRow,
        unlockedAtMs: nowMs,
      ),
    };
    _notify();
  }

  /// Marks a chat as needing a reply. SG:ORG-12
  Future<void> markNeedsReply(String chatId, bool needs) async {
    try {
      final now = clockMs();
      await backend.markNeedsReply(chatId, needs, now);
      needsReplyItems = needsReplyOn
          ? await backend.listNeedsReply(now)
          : <SgNeedsReplyItem>[];
      if (!needs && selectedChatIds.contains(chatId)) {
        selectedChatIds.remove(chatId);
      }
      _status = SgManagementStatus.ready;
    } on Object catch (error) {
      _status = _classify(error);
    }
    _notify();
  }

  /// Records a reply to a waiting chat, learns the local reply delay and
  /// clears the marker. SG:ORG-12
  Future<void> sendQuickReply(String chatId, String body) async {
    if (body.trim().isEmpty) return;
    try {
      final now = clockMs();
      learnedReplyDelayMs = await backend.recordReply(chatId, now);
      await backend.markNeedsReply(chatId, false, now);
      needsReplyItems = needsReplyOn
          ? await backend.listNeedsReply(now)
          : <SgNeedsReplyItem>[];
      _status = SgManagementStatus.ready;
    } on Object catch (error) {
      _status = _classify(error);
    }
    _notify();
  }

  /// Saves a smart folder with its rule and Today pin. SG:ORG-10 STE-23
  Future<bool> saveSmartFolder({
    String? id,
    required String name,
    required String icon,
    required String color,
    required SgSmartRule rule,
    bool pinnedToToday = false,
  }) async {
    final clean = name.trim();
    if (clean.isEmpty || rule.isEmpty) return false;
    try {
      final now = clockMs();
      final existing = id == null
          ? null
          : smartFolders.where((folder) => folder.id == id).firstOrNull;
      final folder = SgSmartFolder(
        id: existing?.id ?? _newId('smart', now),
        name: clean,
        icon: icon,
        color: color,
        sortOrder: existing?.sortOrder ?? smartFolders.length,
        rule: rule,
        pinnedToToday: pinnedToToday,
        createdAtMs: existing?.createdAtMs ?? now,
        updatedAtMs: now,
      );
      await backend.saveSmartFolder(folder);
      smartFolders = await backend.listSmartFolders();
      smartFolderCounts = await backend.smartFolderCounts(smartFolders);
      _status = SgManagementStatus.ready;
      _notify();
      return true;
    } on Object catch (error) {
      _status = _classify(error);
      _notify();
      return false;
    }
  }

  /// Deletes a smart folder. SG:ORG-10
  Future<void> deleteSmartFolder(String id) async {
    try {
      await backend.deleteSmartFolder(id);
      smartFolders = await backend.listSmartFolders();
      smartFolderCounts = await backend.smartFolderCounts(smartFolders);
      _status = SgManagementStatus.ready;
    } on Object catch (error) {
      _status = _classify(error);
    }
    _notify();
  }

  /// Pins or unpins a smart folder in Today. SG:ORG-10
  Future<void> toggleSmartFolderPin(SgSmartFolder folder) async {
    try {
      await backend.saveSmartFolder(
        SgSmartFolder(
          id: folder.id,
          name: folder.name,
          icon: folder.icon,
          color: folder.color,
          sortOrder: folder.sortOrder,
          rule: folder.rule,
          pinnedToToday: !folder.pinnedToToday,
          createdAtMs: folder.createdAtMs,
          updatedAtMs: clockMs(),
        ),
      );
      smartFolders = await backend.listSmartFolders();
      smartFolderCounts = await backend.smartFolderCounts(smartFolders);
    } on Object catch (error) {
      _status = _classify(error);
    }
    _notify();
  }

  /// Starts or stops bulk selection in the chat list. SG:ORG-14
  void setSelecting(bool value) {
    selecting = value;
    if (!value) selectedChatIds.clear();
    _notify();
  }

  /// Adds or removes one chat from the bulk selection. SG:ORG-14
  void toggleSelected(String chatId) {
    if (selectedChatIds.contains(chatId)) {
      selectedChatIds.remove(chatId);
    } else {
      selectedChatIds.add(chatId);
    }
    _notify();
  }

  /// Applies one bulk action to the selected chats and keeps an undo
  /// snapshot. SG:ORG-14 SCR-209
  Future<void> applyBulk(
    SgBulkAction action, {
    String? labelId,
    String? folderId,
  }) async {
    if (selectedChatIds.isEmpty || busy) return;
    busy = true;
    _notify();
    try {
      final now = clockMs();
      lastBulkUndo = await backend.bulkApply(
        selectedChatIds.toList(),
        action,
        labelId: labelId,
        folderId: folderId,
        nowMs: now,
      );
      selectedChatIds.clear();
      selecting = false;
      await _loadFeeds();
      _status = SgManagementStatus.ready;
    } on Object catch (error) {
      _status = _classify(error);
    }
    busy = false;
    _notify();
  }

  /// Undoes the last bulk action. SG:ORG-14
  Future<void> undoBulk() async {
    final undo = lastBulkUndo;
    if (undo == null || busy) return;
    busy = true;
    _notify();
    try {
      await backend.undoBulk(undo, clockMs());
      lastBulkUndo = null;
      await _loadFeeds();
      _status = SgManagementStatus.ready;
    } on Object catch (error) {
      _status = _classify(error);
    }
    busy = false;
    _notify();
  }

  /// Sets the auto-archive inactive days option (Off, 30, 90, 180).
  /// SG:ORG-15 STE-43
  Future<void> setAutoArchiveDays(int days) async {
    if (!SgAutoArchiveSetting.options.contains(days)) return;
    autoArchiveDays = days;
    _notify();
    try {
      await backend.writeSetting(
        SgChatManagementKeys.autoArchiveDays,
        '$days',
      );
      await _loadFeeds();
      _status = SgManagementStatus.ready;
    } on Object catch (error) {
      _status = _classify(error);
    }
    _notify();
  }

  /// Archives every chat inactive for the chosen number of days and keeps an
  /// undo snapshot. SG:ORG-15
  Future<int> runAutoArchive() async {
    if (autoArchiveDays <= 0) return 0;
    try {
      final undo = await backend.autoArchiveInactive(
        autoArchiveDays,
        clockMs(),
      );
      lastCleanupUndo = undo;
      await _loadFeeds();
      _status = SgManagementStatus.ready;
      _notify();
      return undo.archivedChatIds.length;
    } on Object catch (error) {
      _status = _classify(error);
      _notify();
      return 0;
    }
  }

  /// Clears the chosen large media items and keeps an undo snapshot.
  /// SG:ORG-15
  Future<int> clearLargeMedia(Iterable<String> mediaIds) async {
    try {
      final undo = await backend.clearLargeMedia(
        mediaIds,
        maxMediaBytes: sgLargeMediaThresholdBytes,
      );
      lastCleanupUndo = SgCleanupUndo(
        archivedChatIds: lastCleanupUndo?.archivedChatIds ?? const <String>[],
        clearedMedia: undo.clearedMedia,
      );
      await _loadFeeds();
      _status = SgManagementStatus.ready;
      _notify();
      return undo.clearedMedia.length;
    } on Object catch (error) {
      _status = _classify(error);
      _notify();
      return 0;
    }
  }

  /// Undoes the last auto-archive or large media clean-up. SG:ORG-15
  Future<void> undoCleanup() async {
    final undo = lastCleanupUndo;
    if (undo == null) return;
    try {
      await backend.undoCleanup(undo, clockMs());
      lastCleanupUndo = null;
      await _loadFeeds();
      _status = SgManagementStatus.ready;
    } on Object catch (error) {
      _status = _classify(error);
    }
    _notify();
  }
}
