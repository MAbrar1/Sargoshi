// @summary In-memory Spaces and audience list backend plus builders for P07B-S07 controller, screen and widget tests.
// SG:SPC-01 SG:ORG-16 SG:STB-26 SG:STE-31 SG:STE-32 SG:CMP-33 SG:CMP-41 SG:SCR-187 SG:SCR-188 SG:SCR-208
import 'package:sargoshi/data/sg_spaces_models.dart';
import 'package:sargoshi/data/sg_spaces_repository.dart';

class RecordingSpacesBackend implements SgSpacesBackend {
  RecordingSpacesBackend({
    List<SgSpace>? spaces,
    List<SgAudienceList>? audienceLists,
    List<String>? people,
    Map<String, int>? unread,
    Map<String, Set<String>>? memberships,
  }) : spaces = List<SgSpace>.of(
           spaces ?? <SgSpace>[_space('personal', name: 'Personal', builtin: true)],
         ),
       audienceLists = List<SgAudienceList>.of(
         audienceLists ?? const <SgAudienceList>[],
       ),
       people = List<String>.of(people ?? const <String>[]),
       unread = <String, int>{...?unread},
       memberships = <String, Set<String>>{
         for (final entry in (memberships ?? const <String, Set<String>>{}).entries)
           entry.key: Set<String>.of(entry.value),
       };

  final List<SgSpace> spaces;
  final List<SgAudienceList> audienceLists;
  final List<String> people;
  final Map<String, int> unread;
  final Map<String, Set<String>> memberships;

  Object? loadError;
  Object? mutateError;
  bool closed = false;
  int nowMs = 1700000000000;
  final List<List<String>> reorderCalls = <List<String>>[];
  final List<(String, Set<String>)> chatSpaceCalls = <(String, Set<String>)>[];
  final List<String> deletedSpaces = <String>[];
  final List<String> deletedAudienceLists = <String>[];

  @override
  Future<List<SgSpace>> listSpaces() async {
    final error = loadError;
    if (error != null) throw error;
    final sorted = List<SgSpace>.of(spaces)
      ..sort((a, b) {
        final byOrder = a.sortOrder.compareTo(b.sortOrder);
        return byOrder != 0 ? byOrder : a.id.compareTo(b.id);
      });
    return sorted;
  }

  @override
  Future<void> saveSpace(SgSpace space) async {
    final error = mutateError;
    if (error != null) throw error;
    final index = spaces.indexWhere((item) => item.id == space.id);
    if (index >= 0) {
      spaces[index] = space;
    } else {
      spaces.add(space);
    }
  }

  @override
  Future<void> deleteSpace(String spaceId) async {
    final error = mutateError;
    if (error != null) throw error;
    final target = spaces.where((item) => item.id == spaceId).firstOrNull;
    if (target == null || target.builtin) return;
    deletedSpaces.add(spaceId);
    spaces.removeWhere((item) => item.id == spaceId);
    for (final entry in memberships.entries) {
      if (!entry.value.remove(spaceId)) continue;
      if (entry.value.isEmpty) entry.value.add(sgPersonalSpaceId);
    }
  }

  @override
  Future<void> reorderSpaces(List<String> spaceIds, {required int nowMs}) async {
    final error = mutateError;
    if (error != null) throw error;
    reorderCalls.add(List<String>.of(spaceIds));
    for (var index = 0; index < spaceIds.length; index++) {
      final position = spaces.indexWhere((item) => item.id == spaceIds[index]);
      if (position >= 0) {
        spaces[position] = spaces[position].copyWith(
          sortOrder: index,
          updatedAtMs: nowMs,
        );
      }
    }
  }

  @override
  Future<Map<String, int>> spaceUnreadCounts() async {
    final error = loadError;
    if (error != null) throw error;
    return Map<String, int>.of(unread);
  }

  @override
  Future<bool> chatAllowsNotification(
    String chatId, {
    required int nowMs,
  }) async {
    final ids = memberships[chatId];
    final scoped = ids == null || ids.isEmpty
        ? spaces.where((space) => space.id == sgPersonalSpaceId).toList()
        : spaces.where((space) => ids.contains(space.id)).toList();
    return sgSpacesAllowNotification(scoped, nowMs);
  }

  @override
  Future<List<String>> chatSpaces(String chatId) async {
    final error = loadError;
    if (error != null) throw error;
    final linked = memberships[chatId];
    if (linked != null && linked.isNotEmpty) return linked.toList();
    return const <String>[sgPersonalSpaceId];
  }

  @override
  Future<void> setChatSpaces(
    String chatId,
    Set<String> spaceIds, {
    required int nowMs,
  }) async {
    final error = mutateError;
    if (error != null) throw error;
    final known = spaces.map((item) => item.id).toSet();
    final chosen = spaceIds.where(known.contains).toSet();
    final next = chosen.isEmpty ? <String>{sgPersonalSpaceId} : chosen;
    memberships[chatId] = Set<String>.of(next);
    chatSpaceCalls.add((chatId, Set<String>.of(next)));
  }

  @override
  Future<List<SgAudienceList>> listAudienceLists() async {
    final error = loadError;
    if (error != null) throw error;
    return List<SgAudienceList>.of(audienceLists);
  }

  @override
  Future<void> saveAudienceList(SgAudienceList list) async {
    final error = mutateError;
    if (error != null) throw error;
    final index = audienceLists.indexWhere((item) => item.id == list.id);
    if (index >= 0) {
      audienceLists[index] = list;
    } else {
      audienceLists.add(list);
    }
  }

  @override
  Future<void> deleteAudienceList(String listId) async {
    final error = mutateError;
    if (error != null) throw error;
    deletedAudienceLists.add(listId);
    audienceLists.removeWhere((item) => item.id == listId);
  }

  @override
  Future<void> setAudienceListMembers(
    String listId,
    Set<String> usernames, {
    required int nowMs,
  }) async {
    final error = mutateError;
    if (error != null) throw error;
    final index = audienceLists.indexWhere((item) => item.id == listId);
    if (index < 0) return;
    final clean = usernames
        .map((name) => name.trim().toLowerCase())
        .where((name) => name.isNotEmpty)
        .toList(growable: false)
      ..sort();
    audienceLists[index] = audienceLists[index].copyWith(
      members: clean,
      updatedAtMs: nowMs,
    );
  }

  @override
  Future<List<String>> audiencePeople() async => List<String>.of(people);

  @override
  Future<void> close() async {
    closed = true;
  }
}

SgSpace _space(
  String id, {
  required String name,
  String icon = 'user-circle',
  String color = 'accent',
  int sortOrder = 0,
  bool builtin = false,
  bool locked = false,
  SgSpaceNotifyProfile notifyProfile = SgSpaceNotifyProfile.all,
  int? quietStartMin,
  int? quietEndMin,
}) => SgSpace(
  id: id,
  name: name,
  icon: icon,
  color: color,
  sortOrder: sortOrder,
  builtin: builtin,
  locked: locked,
  notifyProfile: notifyProfile,
  quietStartMin: quietStartMin,
  quietEndMin: quietEndMin,
  createdAtMs: 1000 + sortOrder,
  updatedAtMs: 1000 + sortOrder,
);

SgSpace testSpace(
  String id, {
  String? name,
  String icon = 'user-circle',
  String color = 'accent',
  int sortOrder = 0,
  bool builtin = false,
  bool locked = false,
  SgSpaceNotifyProfile notifyProfile = SgSpaceNotifyProfile.all,
  int? quietStartMin,
  int? quietEndMin,
}) => _space(
  id,
  name: name ?? id,
  icon: icon,
  color: color,
  sortOrder: sortOrder,
  builtin: builtin,
  locked: locked,
  notifyProfile: notifyProfile,
  quietStartMin: quietStartMin,
  quietEndMin: quietEndMin,
);

SgAudienceList testAudienceList(
  String id, {
  String? name,
  String color = 'accent',
  bool useLastSeen = false,
  bool useMoments = false,
  bool useCalls = false,
  bool useStatus = false,
  bool useBroadcast = false,
  List<String> members = const <String>[],
}) => SgAudienceList(
  id: id,
  name: name ?? id,
  color: color,
  useLastSeen: useLastSeen,
  useMoments: useMoments,
  useCalls: useCalls,
  useStatus: useStatus,
  useBroadcast: useBroadcast,
  members: List<String>.of(members),
  createdAtMs: 1000,
  updatedAtMs: 1000,
);
