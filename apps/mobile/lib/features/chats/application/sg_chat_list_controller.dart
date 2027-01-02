// @summary Chat list, folders and archived controllers for P07A-S02: cursor paging, density, pin, mute, archive, unread filter, folders, swipe preview and remap.
// SG:PRF-04 — cursor pages load on scroll with a has-more flag.
// SG:ORG-13 — Compact, Comfortable and Cards density with a live choice per Space.
// SG:ORG-01 — pin up to five chats with reorder, mute presets with until-I-read, archive and unarchive.
// SG:ORG-02 — folder create, rename, order, auto-rule and unread counts.
// SG:ORG-05 — unread filter, swipe actions with first-use preview, remap and menu alternative.
// SG:ORG-07 — one-tap mark as unread and read, label colour for the unread dot.
// SG:STE-12 — archive behaviour option read and saved through the bridge.
// SG:STE-13 — folder manager capabilities from settings.csv metadata.
// SG:STF-03 — mute presets from settings.csv metadata.
// SG:STE-30 — density option read and saved through the bridge and the encrypted database.
// SG:ORG-08 — many colour labels per chat: load labels, create labels, assign them and filter label folders.
// SG:MSG-34 STB-24 — peek setting and read-only peek loader from the chat list.
// SG:MSG-35 STE-41 — forwarded many times pause setting for the forward picker.
// SG:LOC-13 STL-07 — Pakistani formats setting Read/write through the bridge.
// SG:SPC-01 STE-32 CMP-33 — Spaces switch the chat list, carry unread dots and hide locked Spaces until unlocked.
import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';

import '../../../core/l10n/sg_pakistani_formats.dart';
import '../../../data/sg_chat_list_models.dart';
import '../../../data/sg_chat_list_repository.dart';
import '../../../data/sg_gateway_http.dart';
import '../../../data/sg_messaging_models.dart';
import '../../../data/sg_organisation.dart';
import '../../../data/sg_organisation_repository.dart';
import '../../../data/sg_quick_tools.dart';
import '../../../data/sg_spaces_models.dart';
import '../../../data/sg_transport.dart';
import '../../../platform/sg_platform_bridge.dart';
import 'sg_spaces_controller.dart';

enum SgChatListStatus {
  loading,
  ready,
  empty,
  error,
  offline,
  permissionDenied,
  locked,
}

bool _isOffline(Object error) =>
    (error is SgGatewayHttpException && error.offline) ||
    error is SgTransientSendError;

bool _isPermission(Object error) =>
    (error is SgGatewayHttpException &&
    (error.statusCode == 401 || error.statusCode == 403));

/// Drives the chat list at /chats, the folders manager and archived chats.
/// SG:PRF-04 SG:ORG-01 SG:ORG-02 SG:ORG-05 SG:ORG-07 SG:ORG-13
class SgChatListController extends ChangeNotifier {
  SgChatListController({
    required this.backend,
    this.bridge,
    int Function()? clockMs,
    this.archivedMode = false,
    this.pageSize = sgChatPageSize,
    this.onSync,
    this.organisation,
    this.spacesController,
    this.peekLoader,
    Random? random,
  }) : clockMs = clockMs ?? (() => DateTime.now().millisecondsSinceEpoch),
       _random = random ?? Random.secure() {
    spacesController?.addListener(_onSpacesChanged);
  }

  final SgChatListBackend backend;
  final SgPlatformBridge? bridge;

  /// Optional encrypted chat-state sync (pull merge, then upload). SG:ORG-01 ORG-07 MSG-05
  final Future<void> Function()? onSync;

  /// Labels store for multi-label assignment and label smart folders. SG:ORG-08
  final SgOrganisationBackend? organisation;

  /// Shared Spaces state: active Space, lock session, unread dots. SG:SPC-01
  final SgSpacesController? spacesController;

  /// Read-only loader for the newest message shown by Peek. SG:MSG-34
  final Future<SgStoredMessage?> Function(String chatId)? peekLoader;
  final int Function() clockMs;
  final bool archivedMode;
  final int pageSize;
  final Random _random;

  SgChatListStatus _status = SgChatListStatus.loading;
  SgChatListStatus get status => _status;
  bool _disposed = false;
  bool _spaceLocked = false;
  Future<void>? _spaceTask;

  String spaceId = sgDefaultSpaceId;
  bool unreadOnly = false;
  String? folderId;
  SgFolderRule? folderRule;
  String? folderLabelId;
  List<SgChatLabel> labels = const <SgChatLabel>[];
  SgChatCursor? _cursor;
  bool hasMore = false;
  bool loadingMore = false;
  bool busy = false;
  bool offlineBanner = false;
  bool permissionBanner = false;
  bool pinLimitReached = false;

  SgChatDensity density = SgDensitySetting.defaultValue;
  SgArchiveBehavior archiveBehavior = SgArchiveSetting.defaultValue;
  SgSwipeMapping swipeMapping = const SgSwipeMapping.defaults();
  bool swipePreviewed = true;
  bool peekEnabled = SgPeekWithoutReceiptSetting.defaultValue;
  bool forwardManyPause = SgForwardManyPauseSetting.defaultValue;
  bool pakistaniFormats = SgPakistaniFormatsSetting.defaultValue;

  List<SgChatSummary> pinned = <SgChatSummary>[];
  List<SgChatSummary> items = <SgChatSummary>[];
  List<SgChatFolder> folders = <SgChatFolder>[];
  Map<String, int> folderUnread = <String, int>{};

  List<SgChatSummary> get allChats =>
      List<SgChatSummary>.unmodifiable(<SgChatSummary>[...pinned, ...items]);

  int unreadChatCount() =>
      items.where((chat) => chat.isUnread).length +
      pinned.where((chat) => chat.isUnread).length;

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    spacesController?.removeListener(_onSpacesChanged);
    super.dispose();
  }

  /// Spaces shown in the CMP-33 chip and SCR-187 sheet. SG:SPC-01
  List<SgSpace> get spaces =>
      spacesController?.spaces ?? const <SgSpace>[SgSpace.personal];

  /// Unread chat counts per Space for the switcher dots. SG:CMP-33
  Map<String, int> get spaceUnread =>
      spacesController?.unreadCounts ?? const <String, int>{};

  /// Space currently filtered in the chat list. SG:SPC-01
  SgSpace get currentSpace =>
      spacesController?.spaceById(spaceId) ??
      (spaceId == sgPersonalSpaceId
          ? SgSpace.personal
          : spaces.firstWhere(
              (space) => space.id == spaceId,
              orElse: () => SgSpace.personal,
            ));

  /// True when the current Space is locked for this session. SG:SPC-01
  bool get currentSpaceLocked =>
      spacesController?.isSpaceLocked(currentSpace) ?? _spaceLocked;

  void _onSpacesChanged() {
    final controller = spacesController;
    if (controller == null || _disposed) return;
    final locked = controller.isSpaceLocked(controller.activeSpace);
    if (controller.activeSpaceId == spaceId && locked == _spaceLocked) {
      return;
    }
    unawaited(_applySpaceState());
  }

  /// Switches to another Space and reloads its folders, density and page.
  /// SG:SPC-01 CMP-33
  Future<void> selectSpace(String spaceId) async {
    final controller = spacesController;
    if (controller != null) {
      controller.selectSpace(spaceId);
    } else {
      this.spaceId = spaceId;
    }
    await _applySpaceState();
  }

  /// Marks the current Space unlocked for this session after the app lock
  /// check succeeded, then loads its chats. SG:SPC-01 STE-32
  Future<void> unlockCurrentSpace() async {
    final controller = spacesController;
    controller?.markSpaceUnlocked(spaceId);
    await _applySpaceState();
  }

  Future<void> _applySpaceState() {
    final running = _spaceTask;
    if (running != null) return running;
    late final Future<void> task;
    task = _runSpaceState().whenComplete(() {
      if (identical(_spaceTask, task)) _spaceTask = null;
    });
    _spaceTask = task;
    return task;
  }

  bool get _spaceTargetChanged {
    final controller = spacesController;
    if (controller == null) return false;
    final targetId = controller.activeSpaceId;
    final locked = controller.isSpaceLocked(controller.activeSpace);
    return targetId != spaceId || locked != _spaceLocked;
  }

  Future<void> _runSpaceState() async {
    do {
      await _loadSpaceState();
    } while (!_disposed && _spaceTargetChanged);
  }

  Future<void> _loadSpaceState() async {
    final controller = spacesController;
    final nextId = controller?.activeSpaceId ?? spaceId;
    final locked =
        controller?.isSpaceLocked(controller.activeSpace) ?? _spaceLocked;
    spaceId = nextId;
    _spaceLocked = locked;
    folderId = null;
    folderRule = null;
    folderLabelId = null;
    if (locked) {
      pinned = <SgChatSummary>[];
      items = <SgChatSummary>[];
      _cursor = null;
      hasMore = false;
      _status = SgChatListStatus.locked;
      offlineBanner = false;
      permissionBanner = false;
      _notify();
      return;
    }
    try {
      if (bridge != null) {
        final target = bridge!;
        final global = await sgReadChatDensityGlobal(target);
        final perSpace = await backend.readSpaceDensity(spaceId);
        density = perSpace ?? global;
        archiveBehavior = await sgReadArchiveBehavior(target);
        final prefs = SgChatListPrefs(target);
        swipeMapping = await prefs.loadSwipeMapping();
        swipePreviewed = await prefs.swipePreviewed();
        peekEnabled = await sgReadPeekWithoutReceipt(target);
        forwardManyPause = await sgReadForwardManyPause(target);
        pakistaniFormats = await sgReadPakistaniFormats(target);
      } else {
        density =
            await backend.readSpaceDensity(spaceId) ??
            SgDensitySetting.defaultValue;
      }
      folders = await backend.listFolders(spaceId: spaceId);
      folderUnread = await backend.folderUnreadCounts(spaceId: spaceId);
      await _loadFirstPage();
      offlineBanner = false;
      permissionBanner = false;
    } on Object catch (error) {
      _status = _isOffline(error)
          ? SgChatListStatus.offline
          : _isPermission(error)
          ? SgChatListStatus.permissionDenied
          : SgChatListStatus.error;
    }
    _notify();
  }

  SgChatListFilter get _filter => SgChatListFilter(
    archived: archivedMode,
    unreadOnly: unreadOnly,
    spaceId: spaceId,
    folderId: folderId,
    folderRule: folderRule,
    folderLabelId: folderLabelId,
  );

  String _newId(String prefix, int nowMs) {
    final suffix = _random.nextInt(1 << 20).toRadixString(36);
    return '$prefix-${nowMs.toRadixString(36)}-$suffix';
  }

  /// Loads settings, folders, counts and the first cursor page. SG:PRF-04
  Future<void> load() async {
    _status = SgChatListStatus.loading;
    offlineBanner = false;
    permissionBanner = false;
    _notify();
    try {
      final spaces = spacesController;
      if (spaces != null) {
        await spaces.load();
        spaceId = spaces.activeSpaceId;
        _spaceLocked = spaces.isSpaceLocked(spaces.activeSpace);
      }
      if (_spaceLocked) {
        pinned = <SgChatSummary>[];
        items = <SgChatSummary>[];
        _cursor = null;
        hasMore = false;
        folders = <SgChatFolder>[];
        folderUnread = <String, int>{};
        _status = SgChatListStatus.locked;
        _notify();
        return;
      }
      if (bridge != null) {
        final global = await sgReadChatDensityGlobal(bridge!);
        final perSpace = await backend.readSpaceDensity(spaceId);
        density = perSpace ?? global;
        archiveBehavior = await sgReadArchiveBehavior(bridge);
        final prefs = SgChatListPrefs(bridge!);
        swipeMapping = await prefs.loadSwipeMapping();
        swipePreviewed = await prefs.swipePreviewed();
        peekEnabled = await sgReadPeekWithoutReceipt(bridge);
        forwardManyPause = await sgReadForwardManyPause(bridge);
        pakistaniFormats = await sgReadPakistaniFormats(bridge);
      } else {
        density =
            await backend.readSpaceDensity(spaceId) ??
            SgDensitySetting.defaultValue;
      }
      folders = await backend.listFolders(spaceId: spaceId);
      folderUnread = await backend.folderUnreadCounts(spaceId: spaceId);
      final org = organisation;
      if (org != null) labels = await org.listLabels();
      await _loadFirstPage();
    } on Object catch (error) {
      _status = _isOffline(error)
          ? SgChatListStatus.offline
          : _isPermission(error)
          ? SgChatListStatus.permissionDenied
          : SgChatListStatus.error;
    }
    _notify();
  }

  /// Turns Peek without read receipt on or off (STB-24). SG:MSG-34
  Future<void> setPeekEnabled(bool value) async {
    final target = bridge;
    if (target != null) {
      try {
        await sgWritePeekWithoutReceipt(target, value);
      } on Object {
        return;
      }
    }
    peekEnabled = value;
    _notify();
  }

  /// Turns the Forwarded many times pause on or off (STE-41). SG:MSG-35
  Future<void> setForwardManyPause(bool value) async {
    final target = bridge;
    if (target != null) {
      try {
        await sgWriteForwardManyPause(target, value);
      } on Object {
        return;
      }
    }
    forwardManyPause = value;
    _notify();
  }

  /// Turns Pakistani formats on or off (STL-07). SG:LOC-13
  Future<void> setPakistaniFormats(bool value) async {
    final target = bridge;
    if (target != null) {
      try {
        await sgWritePakistaniFormats(target, value);
      } on Object {
        return;
      }
    }
    pakistaniFormats = value;
    _notify();
  }

  /// Loads the newest message for Peek without reading or writing row state.
  /// Returns null when Peek is off or there is no message. SG:MSG-34
  Future<SgStoredMessage?> peekMessage(String chatId) async {
    if (!peekEnabled) return null;
    final loader = peekLoader;
    if (loader == null) return null;
    try {
      return await loader(chatId);
    } on Object {
      return null;
    }
  }

  Future<void> _loadFirstPage() async {
    final page = await backend.loadChats(_filter, limit: pageSize);
    pinned = List<SgChatSummary>.of(page.pinned);
    items = List<SgChatSummary>.of(page.items);
    _cursor = page.nextCursor;
    hasMore = page.hasMore;
    _status = pinned.isEmpty && items.isEmpty
        ? SgChatListStatus.empty
        : SgChatListStatus.ready;
  }

  /// Reloads the first page but keeps the current rows while it runs.
  Future<void> refresh() async {
    try {
      folders = await backend.listFolders(spaceId: spaceId);
      folderUnread = await backend.folderUnreadCounts(spaceId: spaceId);
      await _loadFirstPage();
      offlineBanner = false;
      permissionBanner = false;
    } on Object catch (error) {
      _mapError(error);
    }
    _notify();
  }

  /// Loads the next cursor page. SG:PRF-04
  Future<void> loadMore() async {
    final cursor = _cursor;
    if (loadingMore || !hasMore || cursor == null) return;
    loadingMore = true;
    _notify();
    try {
      final page = await backend.loadChats(
        _filter,
        cursor: cursor,
        limit: pageSize,
      );
      final known = items.map((chat) => chat.chatId).toSet();
      items = <SgChatSummary>[
        ...items,
        ...page.items.where((chat) => !known.contains(chat.chatId)),
      ];
      _cursor = page.nextCursor;
      hasMore = page.hasMore;
    } on Object catch (error) {
      _mapError(error);
    } finally {
      loadingMore = false;
      _notify();
    }
  }

  void _mapError(Object error) {
    if (_isOffline(error)) {
      offlineBanner = true;
    } else if (_isPermission(error)) {
      permissionBanner = true;
    }
  }

  /// Best-effort server sync after one state change. SG:ORG-01 ORG-07
  Future<void> _pullSync() async {
    final sync = onSync;
    if (sync == null) return;
    try {
      await sync();
    } on Object catch (error) {
      _mapError(error);
    }
  }

  Future<void> _run(Future<void> Function() action) async {
    if (busy) return;
    busy = true;
    _notify();
    try {
      await action();
      await _pullSync();
      folders = await backend.listFolders(spaceId: spaceId);
      folderUnread = await backend.folderUnreadCounts(spaceId: spaceId);
      final org = organisation;
      if (org != null) labels = await org.listLabels();
      await _loadFirstPage();
      await spacesController?.refreshUnread();
      offlineBanner = false;
      permissionBanner = false;
    } on Object catch (error) {
      _mapError(error);
    } finally {
      busy = false;
      _notify();
    }
  }

  /// Changes density for this Space and the global default. SG:ORG-13 STE-30
  Future<void> setDensity(SgChatDensity value) async {
    density = value;
    _notify();
    try {
      if (bridge != null) await sgWriteChatDensityGlobal(bridge!, value);
      await backend.writeSpaceDensity(spaceId, value, nowMs: clockMs());
    } on Object catch (error) {
      _mapError(error);
      _notify();
    }
  }

  /// Saves the STE-12 archive rule. SG:STE-12 ORG-01
  Future<void> setArchiveBehavior(SgArchiveBehavior value) async {
    archiveBehavior = value;
    _notify();
    if (bridge != null) {
      try {
        await sgWriteArchiveBehavior(bridge!, value);
      } on Object catch (error) {
        _mapError(error);
        _notify();
      }
    }
  }

  /// Toggles the unread filter. SG:ORG-05
  Future<void> toggleUnreadFilter() async {
    unreadOnly = !unreadOnly;
    await _run(() async {});
  }

  /// Opens one folder or clears the folder filter. SG:ORG-02
  Future<void> openFolder(SgChatFolder? folder) async {
    folderId = folder?.id;
    folderRule = folder?.rule;
    folderLabelId = folder?.labelId;
    await _run(() async {});
  }

  /// Pins or unpins a chat; the pin limit is five. SG:ORG-01
  Future<void> togglePin(SgChatSummary chat) async {
    if (chat.isPinned) {
      await _run(() => backend.unpinChat(chat.chatId));
      return;
    }
    if (pinned.length >= sgPinLimit) {
      pinLimitReached = true;
      _notify();
      return;
    }
    pinLimitReached = false;
    await _run(() => backend.pinChat(chat.chatId, nowMs: clockMs()));
  }

  /// Moves one pinned chat for drag-reorder. SG:ORG-01
  Future<void> reorderPins(int oldIndex, int newIndex) async {
    if (oldIndex < 0 || oldIndex >= pinned.length) return;
    final target = newIndex.clamp(0, pinned.length - 1);
    if (target == oldIndex) return;
    final next = List<SgChatSummary>.of(pinned);
    final moved = next.removeAt(oldIndex);
    next.insert(target, moved);
    pinned = next;
    _notify();
    try {
      await backend.reorderPins(
        next.map((chat) => chat.chatId).toList(growable: false),
      );
    } on Object catch (error) {
      _mapError(error);
      _notify();
    }
  }

  /// Applies a mute preset or until-I-read. SG:ORG-01 STF-03
  Future<void> muteChat(SgChatSummary chat, SgMuteChoice choice) =>
      _run(() => backend.muteChat(chat.chatId, choice, nowMs: clockMs()));

  /// Archives or unarchives one chat. SG:ORG-01
  Future<void> setArchived(SgChatSummary chat, bool archived) =>
      _run(() => backend.archiveChat(chat.chatId, archived, nowMs: clockMs()));

  /// One-tap mark as unread. SG:ORG-07
  Future<void> toggleMarkUnread(SgChatSummary chat) =>
      _run(() => backend.markUnread(chat.chatId, unread: !chat.markedUnread));

  /// Clears the unread count, unread mark and until-I-read mute. SG:ORG-07 ORG-01
  Future<void> markRead(SgChatSummary chat) =>
      _run(() => backend.markRead(chat.chatId));

  Future<void> assignFolder(SgChatSummary chat, String? folderId) =>
      _run(() => backend.assignFolder(chat.chatId, folderId));

  Future<void> setLabelColor(SgChatSummary chat, String? colorId) =>
      _run(() => backend.setLabelColor(chat.chatId, colorId));

  /// Replaces the many-label set of one chat. SG:ORG-08
  Future<void> setChatLabels(SgChatSummary chat, Set<String> labelIds) async {
    final org = organisation;
    if (org == null) return;
    await _run(() => org.setChatLabels(chat.chatId, labelIds));
  }

  /// Creates a colour label and reloads labels. SG:ORG-08
  Future<SgChatLabel?> createLabel({
    required String name,
    required String color,
  }) async {
    final org = organisation;
    if (org == null || !sgValidLabelName(name)) return null;
    final label = SgChatLabel(
      id: _newId('label', clockMs()),
      name: name.trim(),
      color: sgLabelColorIds.contains(color) ? color : sgLabelColorIds.first,
      createdAtMs: clockMs(),
    );
    await _run(() => org.saveLabel(label));
    if (labels.any((item) => item.id == label.id)) return label;
    return null;
  }

  /// Deletes a label and removes it from chats and folders. SG:ORG-08
  Future<void> deleteLabel(String labelId) async {
    final org = organisation;
    if (org == null) return;
    await _run(() => org.deleteLabel(labelId));
  }

  /// Applies one swipe action to a chat. SG:ORG-05
  Future<void> applySwipe(SgChatSummary chat, SgSwipeAction action) async {
    switch (action) {
      case SgSwipeAction.archive:
        await setArchived(chat, !chat.archived);
      case SgSwipeAction.pin:
        await togglePin(chat);
      case SgSwipeAction.mute:
        await muteChat(
          chat,
          chat.isMutedAt(clockMs()) ? SgMuteChoice.off : SgMuteChoice.oneWeek,
        );
      case SgSwipeAction.markUnread:
        await toggleMarkUnread(chat);
      case SgSwipeAction.none:
        break;
    }
  }

  /// Remembers the first-use swipe preview. SG:ORG-05
  Future<void> confirmSwipePreview() async {
    swipePreviewed = true;
    _notify();
    if (bridge == null) return;
    try {
      await SgChatListPrefs(bridge!).markSwipePreviewed();
    } on Object catch (error) {
      _mapError(error);
    }
  }

  /// Remaps the right or left swipe action. SG:ORG-05
  Future<void> remapSwipe({
    required bool startToEnd,
    required SgSwipeAction action,
  }) async {
    if (action == SgSwipeAction.none) return;
    swipeMapping = startToEnd
        ? swipeMapping.copyWith(startToEnd: action)
        : swipeMapping.copyWith(endToStart: action);
    _notify();
    if (bridge == null) return;
    try {
      await SgChatListPrefs(bridge!).saveSwipeMapping(swipeMapping);
    } on Object catch (error) {
      _mapError(error);
      _notify();
    }
  }

  /// Creates or updates a folder. SG:ORG-02 STE-13
  Future<void> saveFolder({
    String? id,
    required String name,
    required String icon,
    required String color,
    required SgFolderRule rule,
    String? labelId,
  }) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    final nowMs = clockMs();
    SgChatFolder? existing;
    if (id != null) {
      for (final folder in folders) {
        if (folder.id == id) existing = folder;
      }
    }
    final folder = SgChatFolder(
      id: existing?.id ?? _newId('folder', nowMs),
      name: trimmed,
      icon: icon,
      color: color,
      sortOrder: existing?.sortOrder ?? folders.length,
      rule: rule,
      labelId: rule == SgFolderRule.label ? labelId : null,
      spaceId: spaceId,
      createdAtMs: existing?.createdAtMs ?? nowMs,
      updatedAtMs: nowMs,
    );
    await _run(() => backend.saveFolder(folder));
  }

  /// Moves one folder up or down in the Space switcher order. SG:ORG-02
  Future<void> moveFolder(String folderId, int delta) async {
    final index = folders.indexWhere((folder) => folder.id == folderId);
    final target = index + delta;
    if (index < 0 || target < 0 || target >= folders.length) return;
    final next = List<SgChatFolder>.of(folders);
    final moved = next.removeAt(index);
    next.insert(target, moved);
    folders = next;
    _notify();
    try {
      await backend.reorderFolders(
        next.map((folder) => folder.id).toList(growable: false),
        nowMs: clockMs(),
      );
    } on Object catch (error) {
      _mapError(error);
      _notify();
    }
  }

  /// Deletes a folder; its chats stay and move back to All. SG:ORG-02
  Future<void> deleteFolder(String folderId) async {
    if (this.folderId == folderId) {
      this.folderId = null;
      folderRule = null;
    }
    await _run(() => backend.deleteFolder(folderId));
  }

  Future<void> retry() => refresh();
}
