// @summary Spaces and audience list models for P07B-S07: Space profiles, quiet hours, presets, audience lists with usage flags and members, picker selection and setting metadata.
// SG:SPC-01 — Personal, Work, Family, School and custom Spaces with folders, notification profile, lock and accent colour; a chat belongs to one or more Spaces.
// SG:ORG-16 — named audience lists reused by Status, Moments, Broadcast, last seen and call permissions.
// SG:STB-26 — privacy audience lists setting metadata from settings.csv.
// SG:STE-31 — chats setting metadata: Space for this chat, one or more Spaces, default Personal.
// SG:STE-32 — chats setting metadata: Spaces, create, reorder, per-Space lock and notifications, default Personal only.
// SG:CMP-33 — Space switcher chip and sheet data: unread dots per Space.
// SG:CMP-41 — audience picker selection of lists and people.
import 'sg_chat_list_models.dart';

/// Id of the built-in Personal Space that every install starts with.
/// SG:SPC-01 STE-32
const String sgPersonalSpaceId = 'personal';

/// Preset Space ids offered for quick creation. SG:SPC-01
const String sgWorkSpaceId = 'work';
const String sgFamilySpaceId = 'family';
const String sgSchoolSpaceId = 'school';

/// Longest Space name and audience list name accepted locally.
/// SG:SPC-01 ORG-16
const int sgSpaceNameMax = 24;
const int sgAudienceListNameMax = 32;

/// Default quiet window for the "After hours" notification profile: 18:00 to
/// 08:00 local time. SG:STE-32 SPC-01
const int sgSpaceAfterHoursStartMin = 18 * 60;
const int sgSpaceAfterHoursEndMin = 8 * 60;

/// Icons a Space can use, all from the generated icon table. SG:SPC-01
const List<String> sgSpaceIconIds = <String>[
  'user-circle',
  'star',
  'users-three',
  'heartbeat',
];

/// Accent colour ids a Space can use, mapped to theme tokens. SG:SPC-01
const List<String> sgSpaceColorIds = <String>[
  'accent',
  'info',
  'success',
  'warning',
  'danger',
  'vault',
];

/// Notification profile of one Space. STE-32 allows per-Space notifications.
/// SG:SPC-01 STE-32
enum SgSpaceNotifyProfile { all, afterHours, muted }

extension SgSpaceNotifyProfileWire on SgSpaceNotifyProfile {
  String get wireValue => switch (this) {
    SgSpaceNotifyProfile.all => 'all',
    SgSpaceNotifyProfile.afterHours => 'after_hours',
    SgSpaceNotifyProfile.muted => 'muted',
  };

  String get labelKey => switch (this) {
    SgSpaceNotifyProfile.all => 'spaceNotifyAll',
    SgSpaceNotifyProfile.afterHours => 'spaceNotifyAfterHours',
    SgSpaceNotifyProfile.muted => 'spaceNotifyMuted',
  };

  static SgSpaceNotifyProfile fromWire(String? value) {
    for (final item in SgSpaceNotifyProfile.values) {
      if (item.wireValue == value) return item;
    }
    return SgSpaceNotifyProfile.all;
  }
}

/// One Space with its accent, order, lock and notification profile.
/// SG:SPC-01 STE-32
class SgSpace {
  const SgSpace({
    required this.id,
    required this.name,
    required this.icon,
    required this.color,
    this.sortOrder = 0,
    this.builtin = false,
    this.locked = false,
    this.notifyProfile = SgSpaceNotifyProfile.all,
    this.quietStartMin,
    this.quietEndMin,
    required this.createdAtMs,
    required this.updatedAtMs,
  });

  final String id;
  final String name;
  final String icon;
  final String color;
  final int sortOrder;
  final bool builtin;
  final bool locked;
  final SgSpaceNotifyProfile notifyProfile;
  final int? quietStartMin;
  final int? quietEndMin;
  final int createdAtMs;
  final int updatedAtMs;

  SgSpace copyWith({
    String? name,
    String? icon,
    String? color,
    int? sortOrder,
    bool? builtin,
    bool? locked,
    SgSpaceNotifyProfile? notifyProfile,
    int? quietStartMin,
    int? quietEndMin,
    int? updatedAtMs,
  }) => SgSpace(
    id: id,
    name: name ?? this.name,
    icon: icon ?? this.icon,
    color: color ?? this.color,
    sortOrder: sortOrder ?? this.sortOrder,
    builtin: builtin ?? this.builtin,
    locked: locked ?? this.locked,
    notifyProfile: notifyProfile ?? this.notifyProfile,
    quietStartMin: quietStartMin ?? this.quietStartMin,
    quietEndMin: quietEndMin ?? this.quietEndMin,
    createdAtMs: createdAtMs,
    updatedAtMs: updatedAtMs ?? this.updatedAtMs,
  );

  /// Fallback Personal Space shown before the encrypted store opens.
  /// SG:SPC-01
  static const SgSpace personal = SgSpace(
    id: sgPersonalSpaceId,
    name: 'Personal',
    icon: 'user-circle',
    color: 'accent',
    builtin: true,
    createdAtMs: 0,
    updatedAtMs: 0,
  );
}

/// True when [space] is muted at [nowMs]. Muted Spaces never notify; the
/// After hours profile silences notifications inside its quiet window, which
/// may cross midnight. SG:SPC-01 STE-32
bool sgSpaceMutedAt(SgSpace space, int nowMs) {
  switch (space.notifyProfile) {
    case SgSpaceNotifyProfile.all:
      return false;
    case SgSpaceNotifyProfile.muted:
      return true;
    case SgSpaceNotifyProfile.afterHours:
      final start = space.quietStartMin ?? sgSpaceAfterHoursStartMin;
      final end = space.quietEndMin ?? sgSpaceAfterHoursEndMin;
      if (start == end) return false;
      final local = DateTime.fromMillisecondsSinceEpoch(nowMs);
      final minute = local.hour * 60 + local.minute;
      if (start < end) return minute >= start && minute < end;
      return minute >= start || minute < end;
  }
}

/// True when at least one of [spaces] allows a notification at [nowMs]. A
/// chat only stays quiet when every Space it belongs to is muted. SG:SPC-01 STE-32
bool sgSpacesAllowNotification(List<SgSpace> spaces, int nowMs) {
  if (spaces.isEmpty) return true;
  for (final space in spaces) {
    if (!sgSpaceMutedAt(space, nowMs)) return true;
  }
  return false;
}

/// True when [name] is an acceptable Space name. SG:SPC-01
bool sgValidSpaceName(String name) {
  final trimmed = name.trim();
  return trimmed.isNotEmpty && trimmed.length <= sgSpaceNameMax;
}

/// True when [name] is an acceptable audience list name. SG:ORG-16
bool sgValidAudienceListName(String name) {
  final trimmed = name.trim();
  return trimmed.isNotEmpty && trimmed.length <= sgAudienceListNameMax;
}

/// Quick-create preset for a Space. SG:SPC-01
class SgSpacePreset {
  const SgSpacePreset({
    required this.id,
    required this.name,
    required this.icon,
    required this.color,
    required this.labelKey,
  });

  final String id;
  final String name;
  final String icon;
  final String color;
  final String labelKey;
}

/// Presets offered for Work, Family and School; Personal is built in.
/// SG:SPC-01
const List<SgSpacePreset> sgSpacePresets = <SgSpacePreset>[
  SgSpacePreset(
    id: sgWorkSpaceId,
    name: 'Work',
    icon: 'star',
    color: 'info',
    labelKey: 'spaceWork',
  ),
  SgSpacePreset(
    id: sgFamilySpaceId,
    name: 'Family',
    icon: 'users-three',
    color: 'success',
    labelKey: 'spaceFamily',
  ),
  SgSpacePreset(
    id: sgSchoolSpaceId,
    name: 'School',
    icon: 'heartbeat',
    color: 'warning',
    labelKey: 'spaceSchool',
  ),
];

/// Usage places an audience list can fill. SG:ORG-16
enum SgAudienceUse { lastSeen, moments, calls, status, broadcast }

extension SgAudienceUseWire on SgAudienceUse {
  String get labelKey => switch (this) {
    SgAudienceUse.lastSeen => 'audienceUseLastSeen',
    SgAudienceUse.moments => 'audienceUseMoments',
    SgAudienceUse.calls => 'audienceUseCalls',
    SgAudienceUse.status => 'audienceUseStatus',
    SgAudienceUse.broadcast => 'audienceUseBroadcast',
  };
}

/// Named audience list (Family, Colleagues) with its usage flags and members.
/// SG:ORG-16 STB-26 CMP-41
class SgAudienceList {
  const SgAudienceList({
    required this.id,
    required this.name,
    required this.color,
    this.useLastSeen = false,
    this.useMoments = false,
    this.useCalls = false,
    this.useStatus = false,
    this.useBroadcast = false,
    this.members = const <String>[],
    required this.createdAtMs,
    required this.updatedAtMs,
  });

  final String id;
  final String name;
  final String color;
  final bool useLastSeen;
  final bool useMoments;
  final bool useCalls;
  final bool useStatus;
  final bool useBroadcast;
  final List<String> members;
  final int createdAtMs;
  final int updatedAtMs;

  bool uses(SgAudienceUse use) => switch (use) {
    SgAudienceUse.lastSeen => useLastSeen,
    SgAudienceUse.moments => useMoments,
    SgAudienceUse.calls => useCalls,
    SgAudienceUse.status => useStatus,
    SgAudienceUse.broadcast => useBroadcast,
  };

  SgAudienceList copyWith({
    String? name,
    String? color,
    bool? useLastSeen,
    bool? useMoments,
    bool? useCalls,
    bool? useStatus,
    bool? useBroadcast,
    List<String>? members,
    int? updatedAtMs,
  }) => SgAudienceList(
    id: id,
    name: name ?? this.name,
    color: color ?? this.color,
    useLastSeen: useLastSeen ?? this.useLastSeen,
    useMoments: useMoments ?? this.useMoments,
    useCalls: useCalls ?? this.useCalls,
    useStatus: useStatus ?? this.useStatus,
    useBroadcast: useBroadcast ?? this.useBroadcast,
    members: members ?? this.members,
    createdAtMs: createdAtMs,
    updatedAtMs: updatedAtMs ?? this.updatedAtMs,
  );

  /// Returns a copy with one usage flag set. SG:ORG-16
  SgAudienceList withUse(SgAudienceUse use, bool enabled) => switch (use) {
    SgAudienceUse.lastSeen => copyWith(useLastSeen: enabled),
    SgAudienceUse.moments => copyWith(useMoments: enabled),
    SgAudienceUse.calls => copyWith(useCalls: enabled),
    SgAudienceUse.status => copyWith(useStatus: enabled),
    SgAudienceUse.broadcast => copyWith(useBroadcast: enabled),
  };
}

/// Selection returned by the audience picker: list ids and people.
/// SG:CMP-41 ORG-16
class SgAudienceSelection {
  const SgAudienceSelection({
    this.listIds = const <String>{},
    this.people = const <String>{},
  });

  final Set<String> listIds;
  final Set<String> people;

  bool get isEmpty => listIds.isEmpty && people.isEmpty;

  SgAudienceSelection copyWith({Set<String>? listIds, Set<String>? people}) =>
      SgAudienceSelection(
        listIds: listIds ?? this.listIds,
        people: people ?? this.people,
      );
}

/// Metadata for `Spaces` from settings.csv. SG:STE-32 SPC-01
abstract final class SgSpacesSetting {
  static const String id = 'STE-32';
  static const String groupLetter = 'E';
  static const String group = 'Chats';
  static const String labelKey = 'ste32Label';
  static const String scope = 'G';
  static const String featureId = 'SPC-01';
  static const String settingText = 'Spaces';
  static const String optionsText =
      'Create, reorder, per-Space lock and notifications';
  static const String defaultValueText = 'Personal only';
  static const String defaultValue = 'Personal only';
}

/// Metadata for `Space for this chat` from settings.csv. SG:STE-31 SPC-01
abstract final class SgChatSpaceSetting {
  static const String id = 'STE-31';
  static const String groupLetter = 'E';
  static const String group = 'Chats';
  static const String labelKey = 'ste31Label';
  static const String scope = 'C';
  static const String featureId = 'SPC-01';
  static const String settingText = 'Space for this chat';
  static const String optionsText = 'One or more Spaces';
  static const String defaultValueText = 'Personal';
  static const String defaultValue = 'Personal';
}

/// Metadata for `Audience lists` from settings.csv. SG:STB-26 ORG-16
abstract final class SgAudienceListsSetting {
  static const String id = 'STB-26';
  static const String groupLetter = 'B';
  static const String group = 'Privacy';
  static const String labelKey = 'stb26Label';
  static const String scope = 'G';
  static const String featureId = 'ORG-16';
  static const String settingText = 'Audience lists';
  static const String optionsText =
      'Create, edit, use for last seen, Moments, calls';
  static const String defaultValueText = 'None';
  static const String defaultValue = 'None';
}

/// Default space id alias used by chat list filters. SG:SPC-01
const String sgSpaceFallbackId = sgDefaultSpaceId;
