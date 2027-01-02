// @summary Spaces and audience list controller for P07B-S07: load Spaces with unread dots, select and unlock a Space for the session, create, edit, reorder and delete Spaces, and manage audience lists with usage flags and members.
// SG:SPC-01 — Space list, active Space, per-Space lock session state and unread counts.
// SG:STE-31 — one chat belongs to one or more Spaces; setting memberships reloads unread counts.
// SG:STE-32 — Spaces can be created, reordered, locked and given a notification profile.
// SG:ORG-16 — audience lists create, edit, delete, usage flags and members.
// SG:STB-26 — privacy audience lists.
// SG:CMP-33 — unread dots per Space for the Space switcher chip and sheet.
// SG:CMP-41 — people and list sources for the audience picker.
import 'dart:math';

import 'package:flutter/foundation.dart';

import '../../../data/sg_gateway_http.dart';
import '../../../data/sg_spaces_models.dart';
import '../../../data/sg_spaces_repository.dart';
import '../../../data/sg_transport.dart';

enum SgSpacesStatus { loading, ready, empty, error, offline, permissionDenied }

bool _isOffline(Object error) =>
    (error is SgGatewayHttpException && error.offline) ||
    error is SgTransientSendError;

bool _isPermission(Object error) =>
    error is SgGatewayHttpException &&
    (error.statusCode == 401 || error.statusCode == 403);

SgSpacesStatus _statusFor(Object error) => _isOffline(error)
    ? SgSpacesStatus.offline
    : _isPermission(error)
    ? SgSpacesStatus.permissionDenied
    : SgSpacesStatus.error;

/// Drives the Space switcher SCR-187, the Space editor SCR-188, the chat Space
/// setting STE-31 and the audience lists manager SCR-208. SG:SPC-01 ORG-16
class SgSpacesController extends ChangeNotifier {
  SgSpacesController({
    required this.backend,
    int Function()? clockMs,
    Random? random,
  }) : clockMs = clockMs ?? (() => DateTime.now().millisecondsSinceEpoch),
       _random = random ?? Random();

  final SgSpacesBackend backend;
  final int Function() clockMs;
  final Random _random;

  SgSpacesStatus _status = SgSpacesStatus.loading;
  SgSpacesStatus get status => _status;

  List<SgSpace> spaces = const <SgSpace>[];
  List<SgAudienceList> audienceLists = const <SgAudienceList>[];
  List<String> contacts = const <String>[];
  Map<String, int> unreadCounts = const <String, int>{};

  /// Space selected in the chat list top bar for this session. SG:SPC-01
  String activeSpaceId = sgPersonalSpaceId;

  /// Spaces unlocked in this session; per-Space lock is session-only.
  /// SG:SPC-01 STE-32
  final Set<String> unlockedSpaceIds = <String>{};

  bool busy = false;
  bool offlineBanner = false;
  bool permissionBanner = false;
  bool _disposed = false;

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  String _newId(String prefix) =>
      '$prefix-${clockMs().toRadixString(36)}-${_random.nextInt(1 << 20).toRadixString(36)}';

  SgSpace? spaceById(String id) {
    for (final space in spaces) {
      if (space.id == id) return space;
    }
    return null;
  }

  SgSpace get activeSpace => spaceById(activeSpaceId) ?? SgSpace.personal;

  /// True when [space] has lock on and was not unlocked this session.
  /// SG:SPC-01 STE-32
  bool isSpaceLocked(SgSpace space) =>
      space.locked && !unlockedSpaceIds.contains(space.id);

  /// True when the active Space is locked for this session. SG:SPC-01
  bool get activeSpaceLocked => isSpaceLocked(activeSpace);

  /// Changes the active Space for this session. Locked Spaces become the
  /// active Space so the chat list can ask for the app lock unlock.
  /// SG:SPC-01 CMP-33
  void selectSpace(String id) {
    if (spaceById(id) == null) return;
    if (activeSpaceId == id) return;
    activeSpaceId = id;
    _notify();
  }

  /// Marks [spaceId] unlocked for this session after a real app lock check.
  /// SG:SPC-01 STE-32
  void markSpaceUnlocked(String spaceId) {
    unlockedSpaceIds.add(spaceId);
    _notify();
  }

  Future<void> load() async {
    _status = SgSpacesStatus.loading;
    offlineBanner = false;
    permissionBanner = false;
    _notify();
    try {
      await _reload();
    } on Object catch (error) {
      _status = _statusFor(error);
    }
    _notify();
  }

  Future<void> refresh() => load();

  Future<void> _reload() async {
    spaces = await backend.listSpaces();
    audienceLists = await backend.listAudienceLists();
    contacts = await backend.audiencePeople();
    unreadCounts = await backend.spaceUnreadCounts();
    if (spaces.isNotEmpty && spaceById(activeSpaceId) == null) {
      activeSpaceId = spaces.any((space) => space.id == sgPersonalSpaceId)
          ? sgPersonalSpaceId
          : spaces.first.id;
    }
    _status = spaces.isEmpty ? SgSpacesStatus.empty : SgSpacesStatus.ready;
    offlineBanner = false;
    permissionBanner = false;
  }

  Future<T?> _run<T>(Future<T?> Function() action) async {
    if (busy) return null;
    busy = true;
    _notify();
    try {
      final result = await action();
      await _reload();
      return result;
    } on Object catch (error) {
      final status = _statusFor(error);
      if (status == SgSpacesStatus.offline) offlineBanner = true;
      if (status == SgSpacesStatus.permissionDenied) permissionBanner = true;
      if (status == SgSpacesStatus.error) _status = status;
      return null;
    } finally {
      busy = false;
      _notify();
    }
  }

  /// Refreshes only the unread dots after a chat state change. SG:CMP-33
  Future<void> refreshUnread() async {
    try {
      unreadCounts = await backend.spaceUnreadCounts();
      _notify();
    } on Object {
      // Unread dots are best effort and must not block the chat action.
    }
  }

  /// Creates a Space from a preset or custom form. Returns the saved Space
  /// or null when the name is invalid or the save failed. SG:SPC-01 STE-32
  Future<SgSpace?> createSpace({
    String? id,
    required String name,
    required String icon,
    required String color,
    SgSpaceNotifyProfile notifyProfile = SgSpaceNotifyProfile.all,
    bool locked = false,
  }) async {
    final trimmed = name.trim();
    if (!sgValidSpaceName(trimmed)) return null;
    final nowMs = clockMs();
    final spaceId = (id == null || id.trim().isEmpty) ? _newId('space') : id;
    if (spaceById(spaceId) != null) return null;
    final space = SgSpace(
      id: spaceId,
      name: trimmed,
      icon: sgSpaceIconIds.contains(icon) ? icon : sgSpaceIconIds.first,
      color: sgSpaceColorIds.contains(color) ? color : sgSpaceColorIds.first,
      sortOrder: spaces.length,
      notifyProfile: notifyProfile,
      quietStartMin: notifyProfile == SgSpaceNotifyProfile.afterHours
          ? sgSpaceAfterHoursStartMin
          : null,
      quietEndMin: notifyProfile == SgSpaceNotifyProfile.afterHours
          ? sgSpaceAfterHoursEndMin
          : null,
      createdAtMs: nowMs,
      updatedAtMs: nowMs,
    );
    final saved = await _run<SgSpace>(() async {
      await backend.saveSpace(space);
      return space;
    });
    return saved == null ? null : spaceById(spaceId);
  }

  /// Saves an edited Space: name, icon, colour, lock and notifications.
  /// SG:SPC-01 STE-32 SCR-188
  Future<bool> saveSpace(SgSpace space) async {
    final trimmed = space.name.trim();
    if (!sgValidSpaceName(trimmed)) return false;
    final afterHours = space.notifyProfile == SgSpaceNotifyProfile.afterHours;
    final updated = SgSpace(
      id: space.id,
      name: trimmed,
      icon: sgSpaceIconIds.contains(space.icon)
          ? space.icon
          : sgSpaceIconIds.first,
      color: sgSpaceColorIds.contains(space.color)
          ? space.color
          : sgSpaceColorIds.first,
      sortOrder: space.sortOrder,
      builtin: space.builtin,
      locked: space.locked,
      notifyProfile: space.notifyProfile,
      quietStartMin: afterHours
          ? (space.quietStartMin ?? sgSpaceAfterHoursStartMin)
          : null,
      quietEndMin: afterHours
          ? (space.quietEndMin ?? sgSpaceAfterHoursEndMin)
          : null,
      createdAtMs: space.createdAtMs,
      updatedAtMs: clockMs(),
    );
    final saved = await _run<bool>(() async {
      await backend.saveSpace(updated);
      return true;
    });
    return saved == true;
  }

  /// Deletes a custom Space. The built-in Personal Space cannot be deleted.
  /// SG:SPC-01 STE-32
  Future<bool> deleteSpace(String spaceId) async {
    final target = spaceById(spaceId);
    if (target == null || target.builtin || spaceId == sgPersonalSpaceId) {
      return false;
    }
    final deleted = await _run<bool>(() async {
      await backend.deleteSpace(spaceId);
      return true;
    });
    if (deleted == true && activeSpaceId == spaceId) {
      activeSpaceId = sgPersonalSpaceId;
      _notify();
    }
    return deleted == true;
  }

  /// Moves one Space up or down in the switcher order. SG:STE-32
  Future<void> moveSpace(String spaceId, int delta) async {
    final index = spaces.indexWhere((space) => space.id == spaceId);
    final target = index + delta;
    if (index < 0 || target < 0 || target >= spaces.length) return;
    final previous = spaces;
    final next = List<SgSpace>.of(spaces);
    final moved = next.removeAt(index);
    next.insert(target, moved);
    spaces = List<SgSpace>.unmodifiable(next);
    _notify();
    try {
      await backend.reorderSpaces(
        next.map((space) => space.id).toList(growable: false),
        nowMs: clockMs(),
      );
    } on Object catch (error) {
      spaces = previous;
      final status = _statusFor(error);
      if (status == SgSpacesStatus.offline) offlineBanner = true;
      if (status == SgSpacesStatus.permissionDenied) permissionBanner = true;
      _notify();
    }
  }

  /// Spaces of one chat for STE-31. SG:STE-31
  Future<List<String>> chatSpaces(String chatId) => backend.chatSpaces(chatId);

  /// Replaces the Spaces of one chat and refreshes unread dots. SG:STE-31
  Future<bool> setChatSpaces(String chatId, Set<String> spaceIds) async {
    final saved = await _run<bool>(() async {
      await backend.setChatSpaces(chatId, spaceIds, nowMs: clockMs());
      return true;
    });
    return saved == true;
  }

  /// Creates one audience list. SG:ORG-16 STB-26
  Future<SgAudienceList?> createAudienceList({
    required String name,
    required String color,
  }) async {
    final trimmed = name.trim();
    if (!sgValidAudienceListName(trimmed)) return null;
    final nowMs = clockMs();
    final id = _newId('audience');
    final list = SgAudienceList(
      id: id,
      name: trimmed,
      color: sgSpaceColorIds.contains(color) ? color : sgSpaceColorIds.first,
      createdAtMs: nowMs,
      updatedAtMs: nowMs,
    );
    final saved = await _run<bool>(() async {
      await backend.saveAudienceList(list);
      return true;
    });
    if (saved != true) return null;
    for (final item in audienceLists) {
      if (item.id == id) return item;
    }
    return null;
  }

  /// Saves an edited audience list name, colour or usage flags. SG:ORG-16
  Future<bool> saveAudienceList(SgAudienceList list) async {
    final trimmed = list.name.trim();
    if (!sgValidAudienceListName(trimmed)) return false;
    final updated = list.copyWith(
      name: trimmed,
      color: sgSpaceColorIds.contains(list.color)
          ? list.color
          : sgSpaceColorIds.first,
      updatedAtMs: clockMs(),
    );
    final saved = await _run<bool>(() async {
      await backend.saveAudienceList(updated);
      return true;
    });
    return saved == true;
  }

  /// Turns one usage flag on or off for an audience list. SG:ORG-16 STB-26
  Future<bool> setAudienceUse(
    SgAudienceList list,
    SgAudienceUse use,
    bool enabled,
  ) => saveAudienceList(
    list.withUse(use, enabled).copyWith(updatedAtMs: clockMs()),
  );

  /// Replaces the people on one audience list. SG:ORG-16 CMP-41
  Future<bool> setAudienceMembers(SgAudienceList list, Set<String> members) async {
    final saved = await _run<bool>(() async {
      await backend.setAudienceListMembers(
        list.id,
        members,
        nowMs: clockMs(),
      );
      return true;
    });
    return saved == true;
  }

  /// Deletes one audience list and its links. SG:ORG-16
  Future<bool> deleteAudienceList(String listId) async {
    final saved = await _run<bool>(() async {
      await backend.deleteAudienceList(listId);
      return true;
    });
    return saved == true;
  }
}
