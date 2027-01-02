// @summary Test doubles for P07A-S02 widget tests: in-memory chat list backend with paging, pin limit, mute, archive, folders, counts and density.
// SG:PRF-04 SG:ORG-01 SG:ORG-02 SG:ORG-05 SG:ORG-07 SG:ORG-13
import 'package:sargoshi/data/sg_chat_list_models.dart';
import 'package:sargoshi/data/sg_chat_list_repository.dart';

class FakeChatListBackend implements SgChatListBackend {
  FakeChatListBackend({
    List<SgChatSummary>? chats,
    List<SgChatFolder>? folders,
    Map<String, SgChatDensity>? densities,
  }) : chats = List<SgChatSummary>.of(chats ?? const <SgChatSummary>[]),
       folders = List<SgChatFolder>.of(folders ?? const <SgChatFolder>[]),
       densities = <String, SgChatDensity>{...?densities};

  final List<SgChatSummary> chats;
  final List<SgChatFolder> folders;
  final Map<String, SgChatDensity> densities;
  Object? loadError;
  Object? mutateError;
  bool closed = false;
  final List<String> pinOrderCalls = <String>[];
  final List<String> folderOrderCalls = <String>[];
  final Map<String, SgMuteChoice> muteCalls = <String, SgMuteChoice>{};
  int loadCalls = 0;

  int _index(String chatId) => chats.indexWhere((chat) => chat.chatId == chatId);

  SgChatSummary? byId(String chatId) {
    final index = _index(chatId);
    return index < 0 ? null : chats[index];
  }

  SgChatFolder? byIdFolder(String folderId) {
    for (final folder in folders) {
      if (folder.id == folderId) return folder;
    }
    return null;
  }

  void _replace(String chatId, SgChatSummary updated) {
    final index = _index(chatId);
    if (index >= 0) chats[index] = updated;
  }

  bool _matches(SgChatSummary chat, SgChatListFilter filter, int nowMs) {
    if (chat.archived != filter.archived) return false;
    if (!chat.belongsToSpace(filter.spaceId)) return false;
    if (filter.unreadOnly && !chat.isUnread) return false;
    final folderId = filter.folderId;
    final rule = filter.folderRule;
    if (folderId != null && rule != null) {
      if (!sgFolderMatches(rule, chat, nowMs: nowMs, folderId: folderId)) {
        return false;
      }
    }
    return true;
  }

  @override
  Future<SgChatPage> loadChats(
    SgChatListFilter filter, {
    SgChatCursor? cursor,
    int limit = sgChatPageSize,
  }) async {
    loadCalls++;
    final error = loadError;
    if (error != null) throw error;
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final matching = chats
        .where((chat) => _matches(chat, filter, nowMs))
        .toList(growable: false);
    final pinned = matching.where((chat) => chat.isPinned).toList()
      ..sort((a, b) {
        final byOrder = a.pinOrder.compareTo(b.pinOrder);
        return byOrder != 0 ? byOrder : b.updatedAtMs.compareTo(a.updatedAtMs);
      });
    if (filter.folderId != null && filter.folderRule == SgFolderRule.pinned) {
      return SgChatPage(pinned: pinned.take(sgPinLimit).toList());
    }
    final unpinned = matching.where((chat) => !chat.isPinned).toList()
      ..sort((a, b) {
        final byTime = b.updatedAtMs.compareTo(a.updatedAtMs);
        return byTime != 0 ? byTime : a.chatId.compareTo(b.chatId);
      });
    final after = cursor == null
        ? unpinned
        : unpinned
              .where(
                (chat) =>
                    chat.updatedAtMs < cursor.updatedAtMs ||
                    (chat.updatedAtMs == cursor.updatedAtMs &&
                        chat.chatId.compareTo(cursor.chatId) > 0),
              )
              .toList(growable: false);
    final hasMore = after.length > limit;
    final items = after.take(limit).toList(growable: false);
    final last = items.isEmpty ? null : items.last;
    return SgChatPage(
      pinned: pinned.take(sgPinLimit).toList(growable: false),
      items: items,
      hasMore: hasMore,
      nextCursor: hasMore && last != null
          ? SgChatCursor(updatedAtMs: last.updatedAtMs, chatId: last.chatId)
          : null,
    );
  }

  @override
  Future<List<SgChatFolder>> listFolders({
    String spaceId = sgDefaultSpaceId,
  }) async {
    final matching = folders.where((folder) => folder.spaceId == spaceId).toList()
      ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    return matching;
  }

  @override
  Future<void> saveFolder(SgChatFolder folder) async {
    final error = mutateError;
    if (error != null) throw error;
    final index = folders.indexWhere((item) => item.id == folder.id);
    if (index >= 0) {
      folders[index] = folder;
    } else {
      folders.add(folder);
    }
  }

  @override
  Future<void> deleteFolder(String folderId) async {
    final error = mutateError;
    if (error != null) throw error;
    folders.removeWhere((folder) => folder.id == folderId);
    for (var i = 0; i < chats.length; i++) {
      if (chats[i].folderId == folderId) {
        chats[i] = chats[i].copyWith(clearFolder: true);
      }
    }
  }

  @override
  Future<void> reorderFolders(
    List<String> folderIds, {
    required int nowMs,
  }) async {
    folderOrderCalls.addAll(folderIds);
    for (var i = 0; i < folderIds.length; i++) {
      final index = folders.indexWhere((folder) => folder.id == folderIds[i]);
      if (index >= 0) {
        folders[index] = folders[index].copyWith(sortOrder: i);
      }
    }
  }

  @override
  Future<Map<String, int>> folderUnreadCounts({
    String spaceId = sgDefaultSpaceId,
  }) async {
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final active = chats
        .where((chat) => !chat.archived && chat.belongsToSpace(spaceId))
        .toList(growable: false);
    final counts = <String, int>{};
    for (final folder in folders.where((f) => f.spaceId == spaceId)) {
      var count = 0;
      for (final chat in active) {
        if (!chat.isUnread) continue;
        if (sgFolderMatches(
          folder.rule,
          chat,
          nowMs: nowMs,
          folderId: folder.id,
        )) {
          count++;
        }
      }
      counts[folder.id] = count;
    }
    return counts;
  }

  @override
  Future<void> pinChat(String chatId, {required int nowMs}) async {
    final error = mutateError;
    if (error != null) throw error;
    final pinned = chats.where((chat) => chat.isPinned).toList();
    if (pinned.any((chat) => chat.chatId == chatId)) return;
    if (pinned.length >= sgPinLimit) throw StateError('Pin limit reached');
    var nextOrder = 0;
    for (final chat in pinned) {
      if (chat.pinOrder >= nextOrder) nextOrder = chat.pinOrder + 1;
    }
    final chat = byId(chatId);
    if (chat == null) return;
    _replace(
      chatId,
      chat.copyWith(pinnedAtMs: nowMs, pinOrder: nextOrder),
    );
  }

  @override
  Future<void> unpinChat(String chatId) async {
    final chat = byId(chatId);
    if (chat == null) return;
    _replace(chatId, chat.copyWith(clearPinned: true, pinOrder: 0));
  }

  @override
  Future<void> reorderPins(List<String> chatIds) async {
    pinOrderCalls
      ..clear()
      ..addAll(chatIds);
    for (var i = 0; i < chatIds.length; i++) {
      final chat = byId(chatIds[i]);
      if (chat != null) _replace(chatIds[i], chat.copyWith(pinOrder: i));
    }
  }

  @override
  Future<void> muteChat(
    String chatId,
    SgMuteChoice choice, {
    required int nowMs,
  }) async {
    muteCalls[chatId] = choice;
    final chat = byId(chatId);
    if (chat == null) return;
    final state = sgMuteStateFor(choice, nowMs: nowMs);
    _replace(
      chatId,
      chat.copyWith(
        muteUntilMs: state.muteUntilMs,
        muteUntilRead: state.muteUntilRead,
      ),
    );
  }

  @override
  Future<void> archiveChat(
    String chatId,
    bool archived, {
    required int nowMs,
  }) async {
    final chat = byId(chatId);
    if (chat == null) return;
    _replace(chatId, chat.copyWith(archived: archived, updatedAtMs: nowMs));
  }

  @override
  Future<void> markUnread(String chatId, {required bool unread}) async {
    final chat = byId(chatId);
    if (chat == null) return;
    _replace(chatId, chat.copyWith(markedUnread: unread));
  }

  @override
  Future<void> markRead(String chatId) async {
    final chat = byId(chatId);
    if (chat == null) return;
    _replace(
      chatId,
      chat.copyWith(
        unreadCount: 0,
        markedUnread: false,
        muteUntilRead: false,
      ),
    );
  }

  @override
  Future<void> assignFolder(String chatId, String? folderId) async {
    final chat = byId(chatId);
    if (chat == null) return;
    _replace(
      chatId,
      folderId == null
          ? chat.copyWith(clearFolder: true)
          : chat.copyWith(folderId: folderId),
    );
  }

  @override
  Future<void> setLabelColor(String chatId, String? colorId) async {
    final chat = byId(chatId);
    if (chat == null) return;
    _replace(chatId, chat.copyWith(labelColor: colorId));
  }

  @override
  Future<SgChatDensity?> readSpaceDensity(String spaceId) async =>
      densities[spaceId];

  @override
  Future<void> writeSpaceDensity(
    String spaceId,
    SgChatDensity density, {
    required int nowMs,
  }) async {
    densities[spaceId] = density;
  }

  @override
  Future<void> close() async {
    closed = true;
  }
}

SgChatSummary testChat(
  String chatId, {
  String? title,
  String preview = '',
  int updatedAtMs = 1700000000000,
  int pinnedAtMs = 0,
  bool pinned = false,
  int pinOrder = 0,
  int unreadCount = 0,
  bool markedUnread = false,
  bool archived = false,
  int muteUntilMs = 0,
  bool muteUntilRead = false,
  String? labelColor,
  List<String> labelIds = const <String>[],
  List<String> labelColors = const <String>[],
  String? folderId,
  String spaceId = sgDefaultSpaceId,
  List<String> spaceIds = const <String>[],
  bool hasDraft = false,
  bool forwardBlocked = false,
}) => SgChatSummary(
  chatId: chatId,
  title: title ?? chatId,
  lastPreview: preview,
  lastMessageAtMs: updatedAtMs,
  updatedAtMs: updatedAtMs,
  pinnedAtMs: pinned ? (pinnedAtMs == 0 ? updatedAtMs : pinnedAtMs) : null,
  pinOrder: pinOrder,
  muteUntilMs: muteUntilMs,
  muteUntilRead: muteUntilRead,
  unreadCount: unreadCount,
  markedUnread: markedUnread,
  archived: archived,
  labelColor: labelColor,
  labelIds: labelIds,
  labelColors: labelColors,
  folderId: folderId,
  spaceId: spaceId,
  spaceIds: spaceIds,
  hasDraft: hasDraft,
  forwardBlocked: forwardBlocked,
);
