// @summary Controllers for P07B-S05: saved collections screen state (normal and shared read-only) and repeating schedules screen state with loading, empty, offline, error and permission states.
// SG:MSG-26 — collections controller: load, create, rename, recolour, delete, reorder, item toggle/move, share and offline export.
// SG:MSG-27 — repeating schedules controller: load, save, pause/resume, skip-next and delete.
// SG:SCR-043 SCR-045 — screen controllers for scheduled messages and collections.
import 'package:flutter/foundation.dart';

import '../../../data/sg_expressions.dart';
import '../../../data/sg_expressions_repository.dart';

/// Load state shared by the expression screens. SG:SCR-043 SCR-045
enum SgExpressionsStatus {
  loading,
  ready,
  empty,
  offline,
  error,
  permissionDenied,
}

/// True when [error] looks like a connectivity failure. SG:SCR-043 SCR-045
bool sgExpressionsIsOffline(Object error) {
  final text = error.toString().toLowerCase();
  return text.contains('socketexception') ||
      text.contains('offline') ||
      text.contains('failed host lookup') ||
      text.contains('network is unreachable');
}

/// True when [error] is a permission failure. SG:SCR-043 SCR-045
bool sgExpressionsIsPermissionDenied(Object error) {
  final text = error.toString().toLowerCase();
  return text.contains('permission') || text.contains('denied');
}

/// Collections screen controller. [sharedToken] opens a read-only view.
/// SG:MSG-26
class SgCollectionsController extends ChangeNotifier {
  SgCollectionsController({
    required this.backend,
    this.sharedToken,
    this.clockMs = _defaultClock,
  });

  static int _defaultClock() => DateTime.now().millisecondsSinceEpoch;

  final SgExpressionsBackend backend;
  final String? sharedToken;
  final int Function() clockMs;

  SgExpressionsStatus status = SgExpressionsStatus.loading;
  List<SgCollection> collections = const <SgCollection>[];
  String? errorMessage;
  bool busy = false;
  String? lastExportPath;

  bool get isReadOnly => sharedToken != null && sharedToken!.isNotEmpty;

  SgCollection? collectionById(String id) {
    for (final item in collections) {
      if (item.id == id) return item;
    }
    return null;
  }

  Future<void> load() async {
    status = SgExpressionsStatus.loading;
    errorMessage = null;
    notifyListeners();
    try {
      if (isReadOnly) {
        final shared = await backend.resolveSharedCollection(sharedToken!);
        if (shared == null) {
          collections = const <SgCollection>[];
          status = SgExpressionsStatus.permissionDenied;
          errorMessage = 'not_found';
        } else {
          collections = <SgCollection>[shared];
          status = SgExpressionsStatus.ready;
        }
      } else {
        collections = await backend.loadCollections();
        status = collections.isEmpty
            ? SgExpressionsStatus.empty
            : SgExpressionsStatus.ready;
      }
    } on Object catch (error) {
      collections = const <SgCollection>[];
      errorMessage = error.toString();
      status = sgExpressionsIsOffline(error)
          ? SgExpressionsStatus.offline
          : sgExpressionsIsPermissionDenied(error)
          ? SgExpressionsStatus.permissionDenied
          : SgExpressionsStatus.error;
    }
    notifyListeners();
  }

  Future<SgCollection?> createCollection({
    required String name,
    String colorId = 'slate',
  }) async {
    if (isReadOnly) return null;
    busy = true;
    notifyListeners();
    try {
      final created = await backend.createCollection(
        name: name,
        colorId: colorId,
        nowMs: clockMs(),
      );
      await _reloadQuietly();
      return created;
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<void> updateCollection(
    String id, {
    String? name,
    String? colorId,
  }) async {
    if (isReadOnly) return;
    busy = true;
    notifyListeners();
    try {
      await backend.updateCollection(
        id,
        name: name,
        colorId: colorId,
        nowMs: clockMs(),
      );
      await _reloadQuietly();
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<void> deleteCollection(String id) async {
    if (isReadOnly) return;
    busy = true;
    notifyListeners();
    try {
      await backend.deleteCollection(id);
      await _reloadQuietly();
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<void> reorderCollections(int oldIndex, int newIndex) async {
    if (isReadOnly) return;
    if (oldIndex < 0 || oldIndex >= collections.length) return;
    var target = newIndex;
    if (target > oldIndex) target -= 1;
    if (target < 0) target = 0;
    if (target >= collections.length) target = collections.length - 1;
    if (target == oldIndex) return;
    final next = List<SgCollection>.of(collections);
    final moved = next.removeAt(oldIndex);
    next.insert(target, moved);
    collections = List<SgCollection>.unmodifiable(next);
    notifyListeners();
    try {
      await backend.reorderCollections(
        collections.map((item) => item.id).toList(growable: false),
      );
      await _reloadQuietly();
    } on Object {
      await _reloadQuietly();
    }
  }

  Future<void> moveCollection(int index, int delta) =>
      reorderCollections(index, delta > 0 ? index + 2 : index - 1);

  /// Moves the dragged collection to [targetIndex]. SG:MSG-26
  Future<void> moveCollectionTo(String movedId, int targetIndex) async {
    if (isReadOnly) return;
    final from = collections.indexWhere((item) => item.id == movedId);
    if (from < 0 || targetIndex < 0 || targetIndex >= collections.length) {
      return;
    }
    if (from == targetIndex) return;
    final next = List<SgCollection>.of(collections);
    final moved = next.removeAt(from);
    next.insert(targetIndex, moved);
    collections = List<SgCollection>.unmodifiable(next);
    notifyListeners();
    try {
      await backend.reorderCollections(
        collections.map((item) => item.id).toList(growable: false),
      );
      await _reloadQuietly();
    } on Object {
      await _reloadQuietly();
    }
    notifyListeners();
  }

  Future<void> toggleItem(String collectionId, SgCollectionItemRef ref) async {
    if (isReadOnly) return;
    final collection = collectionById(collectionId);
    if (collection == null) return;
    final refs = <SgCollectionItemRef>[
      for (final item in collection.items)
        SgCollectionItemRef(item.kind, item.itemId),
    ];
    if (refs.contains(ref)) {
      refs.remove(ref);
    } else {
      refs.add(ref);
    }
    busy = true;
    notifyListeners();
    try {
      await backend.setCollectionItems(collectionId, refs, nowMs: clockMs());
      await _reloadQuietly();
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  /// Moves an item inside its collection; returns true when the order changed.
  /// SG:MSG-26
  Future<bool> moveItem(String collectionId, int index, int delta) async {
    if (isReadOnly) return false;
    final collection = collectionById(collectionId);
    if (collection == null) return false;
    final target = index + delta;
    if (index < 0 || index >= collection.items.length) return false;
    if (target < 0 || target >= collection.items.length) return false;
    final items = List<SgCollectionItem>.of(collection.items);
    final moved = items.removeAt(index);
    items.insert(target, moved);
    await backend.setCollectionItems(
      collectionId,
      <SgCollectionItemRef>[
        for (final item in items) SgCollectionItemRef(item.kind, item.itemId),
      ],
      nowMs: clockMs(),
    );
    await _reloadQuietly();
    notifyListeners();
    return true;
  }

  Future<String?> shareCollection(String collectionId, String chatId) async {
    if (isReadOnly) return null;
    busy = true;
    notifyListeners();
    try {
      final url = await backend.shareCollection(
        collectionId,
        chatId,
        nowMs: clockMs(),
      );
      await _reloadQuietly();
      return url;
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<String?> exportCollection(String collectionId) async {
    busy = true;
    notifyListeners();
    try {
      final path = await backend.writeCollectionExport(collectionId);
      lastExportPath = path;
      return path;
    } on Object {
      return null;
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<void> _reloadQuietly() async {
    try {
      collections = await backend.loadCollections();
      status = collections.isEmpty
          ? SgExpressionsStatus.empty
          : SgExpressionsStatus.ready;
      errorMessage = null;
    } on Object catch (error) {
      errorMessage = error.toString();
      status = sgExpressionsIsOffline(error)
          ? SgExpressionsStatus.offline
          : SgExpressionsStatus.error;
    }
  }
}

/// Repeating schedules screen controller. SG:MSG-27
class SgRepeatingController extends ChangeNotifier {
  SgRepeatingController({
    required this.backend,
    required this.chatId,
    this.clockMs = _defaultClock,
  });

  static int _defaultClock() => DateTime.now().millisecondsSinceEpoch;

  final SgExpressionsBackend backend;
  final String chatId;
  final int Function() clockMs;

  SgExpressionsStatus status = SgExpressionsStatus.loading;
  List<SgRepeatingSchedule> items = const <SgRepeatingSchedule>[];
  String? errorMessage;
  bool busy = false;

  Future<void> load() async {
    status = SgExpressionsStatus.loading;
    errorMessage = null;
    notifyListeners();
    try {
      items = await backend.loadRepeating(chatId);
      status = items.isEmpty
          ? SgExpressionsStatus.empty
          : SgExpressionsStatus.ready;
    } on Object catch (error) {
      items = const <SgRepeatingSchedule>[];
      errorMessage = error.toString();
      status = sgExpressionsIsOffline(error)
          ? SgExpressionsStatus.offline
          : sgExpressionsIsPermissionDenied(error)
          ? SgExpressionsStatus.permissionDenied
          : SgExpressionsStatus.error;
    }
    notifyListeners();
  }

  Future<SgRepeatingSchedule> save({
    String? id,
    required String body,
    required SgRepeatFrequency frequency,
    required int hour,
    required int minute,
    int? weekday,
    int? dayOfMonth,
    int? endAtMs,
    required int tzOffsetMin,
  }) async {
    busy = true;
    notifyListeners();
    try {
      final saved = await backend.saveRepeating(
        id: id,
        chatId: chatId,
        body: body,
        frequency: frequency,
        hour: hour,
        minute: minute,
        weekday: weekday,
        dayOfMonth: dayOfMonth,
        endAtMs: endAtMs,
        tzOffsetMin: tzOffsetMin,
        nowMs: clockMs(),
      );
      await _reloadQuietly();
      return saved;
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<void> setPaused(SgRepeatingSchedule schedule, bool paused) async {
    busy = true;
    notifyListeners();
    try {
      await backend.setRepeatingPaused(
        schedule.id,
        paused,
        nowMs: clockMs(),
      );
      await _reloadQuietly();
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<void> skipNext(SgRepeatingSchedule schedule) async {
    busy = true;
    notifyListeners();
    try {
      await backend.skipRepeatingNext(schedule.id, nowMs: clockMs());
      await _reloadQuietly();
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<void> delete(SgRepeatingSchedule schedule) async {
    busy = true;
    notifyListeners();
    try {
      await backend.deleteRepeating(schedule.id);
      await _reloadQuietly();
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<void> _reloadQuietly() async {
    try {
      items = await backend.loadRepeating(chatId);
      status = items.isEmpty
          ? SgExpressionsStatus.empty
          : SgExpressionsStatus.ready;
      errorMessage = null;
    } on Object catch (error) {
      errorMessage = error.toString();
      status = sgExpressionsIsOffline(error)
          ? SgExpressionsStatus.offline
          : SgExpressionsStatus.error;
    }
  }
}
