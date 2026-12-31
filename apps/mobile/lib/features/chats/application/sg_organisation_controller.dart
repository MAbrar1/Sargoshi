// @summary Controllers for P07A-S06 organisation: starred view, Saved Messages, personas and burners, chat info and chat media gallery.
// SG:ORG-03 — starred view state: search, grouping, selection and bulk unstar.
// SG:ORG-04 — Saved Messages state: quick capture, tags, voice notes, files and delete.
// SG:ORG-06 — chat info exposes pinned messages for the full list sheet.
// SG:PER-01 STA-06 — personas manager state: create, edit, photo, colour ring, delete.
// SG:PER-02 STA-05 — burner usernames state: create, countdown, one-time auto-extend, revoke and expiry archiving.
// SG:SCR-031 — chat info screen controller.
// SG:SCR-032 — chat media gallery controller with kind filters.
import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';

import '../../../data/sg_gateway_http.dart';
import '../../../data/sg_organisation.dart';
import '../../../data/sg_organisation_repository.dart';
import '../../../data/sg_transport.dart';
import '../../../platform/sg_identity_platform.dart';
import '../../../platform/sg_quick_capture.dart';

enum SgOrgStatus { loading, ready, empty, error, offline, permissionDenied }

bool _isOffline(Object error) =>
    (error is SgGatewayHttpException && error.offline) ||
    error is SgTransientSendError;

bool _isPermission(Object error) =>
    error is SgGatewayHttpException &&
    (error.statusCode == 401 || error.statusCode == 403);

SgOrgStatus _statusFor(Object error) => _isOffline(error)
    ? SgOrgStatus.offline
    : _isPermission(error)
    ? SgOrgStatus.permissionDenied
    : SgOrgStatus.error;

/// Drives the Starred messages screen SCR-037. SG:ORG-03
class SgStarredController extends ChangeNotifier {
  SgStarredController({
    required this.backend,
    int Function()? clockMs,
    this.onSync,
  }) : clockMs = clockMs ?? (() => DateTime.now().millisecondsSinceEpoch);

  final SgOrganisationBackend backend;
  final int Function() clockMs;
  final Future<void> Function()? onSync;

  SgOrgStatus _status = SgOrgStatus.loading;
  SgOrgStatus get status => _status;
  String _query = '';
  String get query => _query;
  List<SgStarredItem> _items = const <SgStarredItem>[];
  List<SgStarredItem> get items => List<SgStarredItem>.unmodifiable(_items);
  final Set<String> _selected = <String>{};
  Set<String> get selected => Set<String>.unmodifiable(_selected);
  bool _selecting = false;
  bool get selecting => _selecting;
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

  List<SgStarredItem> get visibleItems =>
      sgFilterStarred(_items, _query);

  List<SgStarredGroup> get groups => sgGroupStarred(visibleItems);

  Future<void> load() async {
    _status = SgOrgStatus.loading;
    offlineBanner = false;
    permissionBanner = false;
    _notify();
    try {
      _items = await backend.listStarred();
      _status = visibleItems.isEmpty ? SgOrgStatus.empty : SgOrgStatus.ready;
    } on Object catch (error) {
      _status = _statusFor(error);
    }
    _notify();
  }

  Future<void> refresh() => load();

  void setQuery(String value) {
    _query = value;
    if (_items.isEmpty) {
      _status = SgOrgStatus.empty;
    } else {
      _status = visibleItems.isEmpty ? SgOrgStatus.empty : SgOrgStatus.ready;
    }
    _notify();
  }

  void toggleSelecting() {
    _selecting = !_selecting;
    if (!_selecting) _selected.clear();
    _notify();
  }

  void toggleSelected(String messageId) {
    if (_selected.contains(messageId)) {
      _selected.remove(messageId);
    } else {
      _selected.add(messageId);
    }
    _notify();
  }

  void selectAllVisible() {
    _selected
      ..clear()
      ..addAll(visibleItems.map((item) => item.messageId));
    _notify();
  }

  /// Bulk action: unstars every selected message. SG:ORG-03
  Future<int> unstarSelected() async {
    final ids = List<String>.of(_selected);
    if (ids.isEmpty || busy) return 0;
    busy = true;
    _notify();
    try {
      await backend.unstarMessages(ids);
      final sync = onSync;
      if (sync != null) {
        try {
          await sync();
        } on Object catch (error) {
          if (_isOffline(error)) offlineBanner = true;
          if (_isPermission(error)) permissionBanner = true;
        }
      }
      _selected.clear();
      _items = await backend.listStarred();
      _status = visibleItems.isEmpty ? SgOrgStatus.empty : SgOrgStatus.ready;
      return ids.length;
    } on Object catch (error) {
      final status = _statusFor(error);
      if (status == SgOrgStatus.error) {
        _status = status;
      } else {
        _status = status;
      }
      return 0;
    } finally {
      busy = false;
      _notify();
    }
  }
}

/// Drives the Saved Messages screen SCR-038. SG:ORG-04
class SgSavedController extends ChangeNotifier {
  SgSavedController({
    required this.backend,
    this.capture,
    this.recorder,
    int Function()? clockMs,
  }) : clockMs = clockMs ?? (() => DateTime.now().millisecondsSinceEpoch);

  final SgOrganisationBackend backend;
  final SgQuickCapturePlatform? capture;
  final SgIdentityPlatform? recorder;
  final int Function() clockMs;

  SgOrgStatus _status = SgOrgStatus.loading;
  SgOrgStatus get status => _status;
  List<SgSavedItem> _items = const <SgSavedItem>[];
  List<SgSavedItem> get items => List<SgSavedItem>.unmodifiable(_items);
  String _query = '';
  String get query => _query;
  String? _tagFilter;
  String? get tagFilter => _tagFilter;
  String _captureText = '';
  String get captureText => _captureText;
  bool busy = false;
  bool recording = false;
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

  List<String> get allTags {
    final tags = <String>{};
    for (final item in _items) {
      tags.addAll(item.tags);
    }
    final sorted = tags.toList()..sort();
    return sorted;
  }

  List<SgSavedItem> get visibleItems {
    final clean = _query.trim().toLowerCase();
    return _items.where((item) {
      if (_tagFilter != null && !item.tags.contains(_tagFilter)) return false;
      if (clean.isEmpty) return true;
      if (item.body.toLowerCase().contains(clean)) return true;
      for (final tag in item.tags) {
        if (tag.contains(clean)) return true;
      }
      return false;
    }).toList(growable: false);
  }

  Future<void> load() async {
    _status = SgOrgStatus.loading;
    offlineBanner = false;
    permissionBanner = false;
    _notify();
    try {
      _items = await backend.listSaved();
      _status = visibleItems.isEmpty ? SgOrgStatus.empty : SgOrgStatus.ready;
    } on Object catch (error) {
      _status = _statusFor(error);
    }
    _notify();
  }

  Future<void> refresh() => load();

  void setQuery(String value) {
    _query = value;
    _syncStatus();
  }

  void setTagFilter(String? tag) {
    _tagFilter = _tagFilter == tag ? null : tag;
    _syncStatus();
  }

  void _syncStatus() {
    if (_items.isEmpty) {
      _status = SgOrgStatus.empty;
    } else {
      _status = visibleItems.isEmpty ? SgOrgStatus.empty : SgOrgStatus.ready;
    }
    _notify();
  }

  void setCaptureText(String value) {
    _captureText = value;
  }

  /// Quick capture of text into Saved Messages. SG:ORG-04
  Future<SgSavedItem?> quickCapture(String text) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty || busy) return null;
    busy = true;
    _notify();
    try {
      final item = await backend.saveSavedItem(
        body: trimmed,
        kind: SgSavedKind.text,
        nowMs: clockMs(),
      );
      _captureText = '';
      _items = await backend.listSaved();
      _status = visibleItems.isEmpty ? SgOrgStatus.empty : SgOrgStatus.ready;
      offlineBanner = false;
      return item;
    } on Object catch (error) {
      _status = _statusFor(error);
      return null;
    } finally {
      busy = false;
      _notify();
    }
  }

  /// Consumes a text or file shared into the app and saves it once.
  /// SG:ORG-04
  Future<SgSavedItem?> consumeQuickCapture() async {
    final platform = capture;
    if (platform == null) return null;
    String? raw;
    try {
      raw = await platform.consumeQuickCapture();
    } on Object {
      return null;
    }
    final payload = SgQuickCapture.decode(raw);
    if (payload == null) return null;
    return saveSharedCapture(payload);
  }

  /// Saves one decoded share-sheet or widget capture. SG:ORG-04
  Future<SgSavedItem?> saveSharedCapture(SgQuickCapture payload) async {
    busy = true;
    _notify();
    try {
      final item = await backend.saveSavedItem(
        body: (payload.text ?? payload.name ?? '').trim(),
        kind: payload.kind,
        attachmentName: payload.name,
        attachmentPath: payload.path,
        nowMs: clockMs(),
      );
      _items = await backend.listSaved();
      _status = visibleItems.isEmpty ? SgOrgStatus.empty : SgOrgStatus.ready;
      return item;
    } on Object catch (error) {
      _status = _statusFor(error);
      return null;
    } finally {
      busy = false;
      _notify();
    }
  }

  /// Starts or stops a voice note recording into Saved Messages. SG:ORG-04
  Future<void> toggleVoiceRecording() async {
    final platform = recorder;
    if (platform == null || busy) return;
    if (!recording) {
      try {
        recording = await platform.startAudioRecording();
      } on Object {
        recording = false;
      }
      _notify();
      return;
    }
    SgRecordedAudio? clip;
    try {
      clip = await platform.stopAudioRecording();
    } on Object {
      clip = null;
    }
    recording = false;
    if (clip != null && clip.path.isNotEmpty) {
      busy = true;
      _notify();
      try {
        await backend.saveSavedItem(
          body: '',
          kind: SgSavedKind.voice,
          attachmentName: clip.path.split('/').last,
          attachmentPath: clip.path,
          durationMs: clip.durationMs,
          nowMs: clockMs(),
        );
        _items = await backend.listSaved();
        _status = visibleItems.isEmpty ? SgOrgStatus.empty : SgOrgStatus.ready;
      } on Object catch (error) {
        _status = _statusFor(error);
      } finally {
        busy = false;
      }
    }
    _notify();
  }

  Future<void> deleteItem(String id) async {
    if (busy) return;
    busy = true;
    _notify();
    try {
      await backend.deleteSavedItem(id);
      _items = await backend.listSaved();
      _status = visibleItems.isEmpty ? SgOrgStatus.empty : SgOrgStatus.ready;
    } on Object catch (error) {
      _status = _statusFor(error);
    } finally {
      busy = false;
      _notify();
    }
  }

  Future<void> addTag(SgSavedItem item, String tag) =>
      _saveTags(item, <String>[...item.tags, tag]);

  Future<void> removeTag(SgSavedItem item, String tag) =>
      _saveTags(item, item.tags.where((t) => t != tag).toList());

  Future<void> _saveTags(SgSavedItem item, List<String> tags) async {
    final clean = sgNormalizeSavedTags(tags);
    if (busy) return;
    busy = true;
    _notify();
    try {
      await backend.setSavedTags(item.id, clean);
      _items = await backend.listSaved();
      _status = visibleItems.isEmpty ? SgOrgStatus.empty : SgOrgStatus.ready;
    } on Object catch (error) {
      _status = _statusFor(error);
    } finally {
      busy = false;
      _notify();
    }
  }
}

/// Drives the Personas manager screen SCR-039: personas and burner usernames.
/// SG:PER-01 SG:PER-02 SG:STA-05 SG:STA-06
class SgPersonasController extends ChangeNotifier {
  SgPersonasController({
    required this.backend,
    this.api,
    int Function()? clockMs,
    Random? random,
  }) : clockMs = clockMs ?? (() => DateTime.now().millisecondsSinceEpoch),
       _random = random ?? Random();

  final SgOrganisationBackend backend;
  final SgBurnerApi? api;
  final int Function() clockMs;
  final Random _random;

  SgOrgStatus _status = SgOrgStatus.loading;
  SgOrgStatus get status => _status;
  List<SgPersona> _personas = const <SgPersona>[];
  List<SgPersona> get personas => List<SgPersona>.unmodifiable(_personas);
  List<SgBurnerUsername> _burners = const <SgBurnerUsername>[];
  List<SgBurnerUsername> get burners =>
      List<SgBurnerUsername>.unmodifiable(_burners);
  bool busy = false;
  bool offlineBanner = false;
  bool permissionBanner = false;
  int pendingAutoExtends = 0;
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

  Future<void> load() async {
    _status = SgOrgStatus.loading;
    offlineBanner = false;
    permissionBanner = false;
    _notify();
    try {
      await _expireAndAutoExtend();
      _personas = await backend.listPersonas();
      _burners = await backend.listBurners();
      _status = _personas.isEmpty && _burners.isEmpty
          ? SgOrgStatus.empty
          : SgOrgStatus.ready;
    } on Object catch (error) {
      _status = _statusFor(error);
    }
    _notify();
  }

  Future<void> refresh() => load();

  Future<void> _expireAndAutoExtend() async {
    final nowMs = clockMs();
    await backend.expireBurnerChats(nowMs);
    _burners = await backend.listBurners();
    final client = api;
    pendingAutoExtends = 0;
    if (client == null) return;
    for (final burner in _burners) {
      if (!burner.needsAutoExtendAt(nowMs)) continue;
      pendingAutoExtends++;
      try {
        final extended = await client.extendOnce(
          username: burner.username,
          nowMs: nowMs,
        );
        await backend.saveBurner(extended);
      } on Object catch (error) {
        if (_isOffline(error)) offlineBanner = true;
        if (_isPermission(error)) permissionBanner = true;
      }
    }
    await backend.expireBurnerChats(clockMs());
    _burners = await backend.listBurners();
  }

  /// Creates or updates one persona. SG:PER-01 STA-06
  Future<SgPersona?> savePersona({
    String? id,
    required String name,
    required String bio,
    required String colorRing,
    Uint8List? photo,
    bool clearPhoto = false,
  }) async {
    if (busy) return null;
    if (!sgValidPersonaName(name) || !sgValidPersonaBio(bio)) return null;
    busy = true;
    _notify();
    try {
      final nowMs = clockMs();
      SgPersona? existing;
      for (final item in _personas) {
        if (item.id == id) existing = item;
      }
      final persona = SgPersona(
        id: existing?.id ?? _newId('persona'),
        name: name.trim(),
        bio: bio.trim(),
        colorRing: sgPersonaColorRings.contains(colorRing)
            ? colorRing
            : sgPersonaColorRings.first,
        photo: clearPhoto ? null : (photo ?? existing?.photo),
        createdAtMs: existing?.createdAtMs ?? nowMs,
        updatedAtMs: nowMs,
      );
      await backend.savePersona(persona);
      _personas = await backend.listPersonas();
      _status = _personas.isEmpty && _burners.isEmpty
          ? SgOrgStatus.empty
          : SgOrgStatus.ready;
      return persona;
    } on Object catch (error) {
      _status = _statusFor(error);
      return null;
    } finally {
      busy = false;
      _notify();
    }
  }

  Future<void> deletePersona(String personaId) async {
    if (busy) return;
    busy = true;
    _notify();
    try {
      await backend.deletePersona(personaId);
      _personas = await backend.listPersonas();
      _status = _personas.isEmpty && _burners.isEmpty
          ? SgOrgStatus.empty
          : SgOrgStatus.ready;
    } on Object catch (error) {
      _status = _statusFor(error);
    } finally {
      busy = false;
      _notify();
    }
  }

  /// Creates a burner username on the gateway and caches it locally.
  /// SG:PER-02 STA-05
  Future<SgBurnerUsername?> createBurner({
    required String username,
    required int ttlSeconds,
  }) async {
    final clean = username.trim().toLowerCase();
    if (busy) return null;
    if (!sgValidBurnerUsername(clean) || !sgValidBurnerTtl(ttlSeconds)) {
      return null;
    }
    final client = api;
    if (client == null) {
      _status = SgOrgStatus.permissionDenied;
      _notify();
      return null;
    }
    busy = true;
    _notify();
    try {
      final created = await client.create(
        username: clean,
        ttlSeconds: ttlSeconds,
        nowMs: clockMs(),
      );
      await backend.saveBurner(created);
      _burners = await backend.listBurners();
      _status = SgOrgStatus.ready;
      offlineBanner = false;
      permissionBanner = false;
      return created;
    } on Object catch (error) {
      final status = _statusFor(error);
      if (status == SgOrgStatus.offline) offlineBanner = true;
      if (status == SgOrgStatus.permissionDenied) permissionBanner = true;
      if (status == SgOrgStatus.error) _status = status;
      return null;
    } finally {
      busy = false;
      _notify();
    }
  }

  /// Extends a burner once from the gateway. SG:PER-02
  Future<SgBurnerUsername?> extendBurner(String username) async {
    final client = api;
    if (client == null || busy) return null;
    busy = true;
    _notify();
    try {
      final extended = await client.extendOnce(
        username: username,
        nowMs: clockMs(),
      );
      await backend.saveBurner(extended);
      _burners = await backend.listBurners();
      return extended;
    } on Object catch (error) {
      final status = _statusFor(error);
      if (status == SgOrgStatus.offline) offlineBanner = true;
      if (status == SgOrgStatus.permissionDenied) permissionBanner = true;
      if (status == SgOrgStatus.error) _status = status;
      return null;
    } finally {
      busy = false;
      _notify();
    }
  }

  /// Revokes a burner now and archives its chats. SG:PER-02
  Future<void> revokeBurner(String username) async {
    final client = api;
    if (client == null || busy) return;
    busy = true;
    _notify();
    try {
      final nowMs = clockMs();
      await client.revoke(username, nowMs: nowMs);
      final burners = await backend.listBurners();
      for (final burner in burners) {
        if (burner.username == username) {
          await backend.saveBurner(burner.copyWith(revokedAtMs: nowMs));
        }
      }
      await backend.expireBurnerChats(nowMs);
      _burners = await backend.listBurners();
    } on Object catch (error) {
      final status = _statusFor(error);
      if (status == SgOrgStatus.offline) offlineBanner = true;
      if (status == SgOrgStatus.permissionDenied) permissionBanner = true;
      if (status == SgOrgStatus.error) _status = status;
    } finally {
      busy = false;
      _notify();
    }
  }
}

/// Drives the chat info screen SCR-031. SG:SCR-031
class SgChatInfoController extends ChangeNotifier {
  SgChatInfoController({required this.backend, required this.chatId});

  final SgOrganisationBackend backend;
  final String chatId;

  SgOrgStatus _status = SgOrgStatus.loading;
  SgOrgStatus get status => _status;
  SgChatInfoData? _data;
  SgChatInfoData? get data => _data;
  bool busy = false;
  bool _disposed = false;

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  Future<void> load() async {
    _status = SgOrgStatus.loading;
    _notify();
    try {
      _data = await backend.chatInfo(chatId);
      _status = SgOrgStatus.ready;
    } on Object catch (error) {
      _status = _statusFor(error);
    }
    _notify();
  }

  Future<void> refresh() => load();

  Future<void> unpin(String messageId) async {
    if (busy) return;
    busy = true;
    _notify();
    try {
      await backend.unpinMessage(messageId);
      _data = await backend.chatInfo(chatId);
      _status = SgOrgStatus.ready;
    } on Object catch (error) {
      _status = _statusFor(error);
    } finally {
      busy = false;
      _notify();
    }
  }
}

/// Drives the chat media gallery SCR-032. SG:SCR-032
class SgMediaGalleryController extends ChangeNotifier {
  SgMediaGalleryController({required this.backend, required this.chatId});

  final SgOrganisationBackend backend;
  final String chatId;

  SgOrgStatus _status = SgOrgStatus.loading;
  SgOrgStatus get status => _status;
  List<SgMediaItem> _items = const <SgMediaItem>[];
  List<SgMediaItem> get items => List<SgMediaItem>.unmodifiable(_items);
  SgMediaKind? _kind;
  SgMediaKind? get kind => _kind;
  bool _disposed = false;

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  List<SgMediaItem> get visibleItems =>
      _kind == null ? _items : _items.where((item) => item.kind == _kind).toList();

  Future<void> load() async {
    _status = SgOrgStatus.loading;
    _notify();
    try {
      _items = await backend.listMedia(chatId);
      _status = visibleItems.isEmpty ? SgOrgStatus.empty : SgOrgStatus.ready;
    } on Object catch (error) {
      _status = _statusFor(error);
    }
    _notify();
  }

  Future<void> refresh() => load();

  void setKind(SgMediaKind? kind) {
    _kind = _kind == kind ? null : kind;
    _status = visibleItems.isEmpty ? SgOrgStatus.empty : SgOrgStatus.ready;
    _notify();
  }
}
