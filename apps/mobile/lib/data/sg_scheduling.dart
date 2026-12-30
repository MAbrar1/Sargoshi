// @summary Scheduling models for P07A-S05: fixed local-hour presets for scheduled send and reminders that are time-zone aware, time capsule fields, STE-14/STE-15 setting metadata and the real gateway scheduled-message client.
// SG:MSG-11 — scheduled send and time capsules with Tonight, Tomorrow morning and After Fajr presets stored as UTC milliseconds with the local offset, uploaded with an Idempotency-Key.
// SG:MSG-12 — reminder presets: in 1 hour, tonight, tomorrow morning and a custom date and time.
// SG:STE-14 — Wallpaper and accent setting metadata (Per chat, default Theme default, scope C).
// SG:STE-15 — Message info setting metadata (On, Off, default On, scope G).
import 'dart:typed_data';

import '../platform/sg_platform_bridge.dart';
import 'sg_gateway_http.dart';
import 'sg_signup_api.dart' show SgSignupConfig;

/// Fixed local hour for the Tonight schedule and reminder preset. SG:MSG-11 SG:MSG-12
const int sgPresetTonightHour = 20;

/// Fixed local hour for the Tomorrow morning preset. SG:MSG-11 SG:MSG-12
const int sgPresetMorningHour = 8;

/// Fixed local hour for the After Fajr preset (no prayer-time library is used). SG:MSG-11
const int sgPresetAfterFajrHour = 5;

/// STE-15 Chats Message info setting metadata. SG:MSG-13
abstract final class SgMessageInfoSetting {
  static const String id = 'STE-15';
  static const String groupLetter = 'E';
  static const String group = 'Chats';
  static const String scope = 'G';
  static const String featureId = 'MSG-13';
  static const String settingText = 'Message info';
  static const String optionsText = 'On, Off';
  static const bool defaultValue = true;
}

/// STE-14 Chats Wallpaper and accent setting metadata. SG:MSG-15
abstract final class SgWallpaperAccentSetting {
  static const String id = 'STE-14';
  static const String groupLetter = 'E';
  static const String group = 'Chats';
  static const String scope = 'C';
  static const String featureId = 'MSG-15';
  static const String settingText = 'Wallpaper and accent';
  static const String optionsText = 'Per chat';
  static const String defaultValueText = 'Theme default';
}

Future<bool> _readOnOff(
  SgPlatformBridge? bridge,
  String key, {
  required bool fallback,
}) async {
  if (bridge == null) return fallback;
  try {
    final raw = await bridge.readSetting(key);
    if (raw == 'on') return true;
    if (raw == 'off') return false;
    return fallback;
  } on Object {
    return fallback;
  }
}

/// Reads the global STE-15 Message info switch; default On. SG:MSG-13
Future<bool> sgReadMessageInfoEnabled(SgPlatformBridge? bridge) => _readOnOff(
  bridge,
  SgSettingKeys.messageInfo,
  fallback: SgMessageInfoSetting.defaultValue,
);

/// Writes the global STE-15 Message info switch. SG:MSG-13
Future<void> sgWriteMessageInfoEnabled(
  SgPlatformBridge bridge,
  bool value,
) => bridge.writeSetting(SgSettingKeys.messageInfo, value ? 'on' : 'off');

/// Resolves minutes from UTC for a local wall-clock hour in the device zone.
typedef SgZoneOffsetResolver =
    int Function(int year, int month, int day, int hour);

/// Default zone resolver: the device time zone offset at that local hour.
int sgDefaultZoneOffsetMinutes(int year, int month, int day, int hour) =>
    DateTime(year, month, day, hour).timeZoneOffset.inMinutes;

/// Converts local wall-clock fields to UTC milliseconds with the zone offset
/// for that calendar date. This keeps presets correct across DST changes,
/// because the offset is looked up for the chosen day, not for today.
/// SG:MSG-11 SG:MSG-12
int sgWallClockUtcMs(
  int year,
  int month,
  int day,
  int hour, {
  SgZoneOffsetResolver offsetAt = sgDefaultZoneOffsetMinutes,
}) {
  final naiveUtcMs = DateTime.utc(year, month, day, hour).millisecondsSinceEpoch;
  return naiveUtcMs - offsetAt(year, month, day, hour) * 60000;
}

/// One schedule choice with its local wall-clock time, UTC milliseconds and
/// zone offset in minutes. SG:MSG-11
class SgScheduleSuggestion {
  const SgScheduleSuggestion({
    required this.preset,
    required this.year,
    required this.month,
    required this.day,
    required this.hour,
    required this.atMs,
    required this.tzOffsetMin,
  });

  final SgSchedulePreset preset;
  final int year;
  final int month;
  final int day;
  final int hour;
  final int atMs;
  final int tzOffsetMin;

  /// Local wall-clock date and time for display in pickers.
  DateTime get localDateTime => DateTime(year, month, day, hour);
}

enum SgSchedulePreset { tonight, tomorrowMorning, afterFajr, custom }

(int, int, int) _nextCalendarDay(int year, int month, int day) {
  final next = DateTime.utc(year, month, day + 1);
  return (next.year, next.month, next.day);
}

/// Local-hour preset list for scheduled send. Tonight moves to the next day
/// when 20:00 has passed, Tomorrow morning is the next calendar day at 08:00
/// and After Fajr is the next 05:00 local time. The offset is resolved for the
/// target calendar date so a DST change on that date does not shift the hour.
/// SG:MSG-11
List<SgScheduleSuggestion> sgSchedulePresets(
  DateTime nowLocal, {
  SgZoneOffsetResolver offsetAt = sgDefaultZoneOffsetMinutes,
}) {
  final year = nowLocal.year;
  final month = nowLocal.month;
  final day = nowLocal.day;
  // Compare the wall-clock "now" in the same zone as the preset instant so a
  // zone other than the host clock still rolls over at the right local hour.
  final nowNaiveMs = DateTime.utc(
    year,
    month,
    day,
    nowLocal.hour,
    nowLocal.minute,
    nowLocal.second,
  ).millisecondsSinceEpoch;
  final nowMs =
      nowNaiveMs - offsetAt(year, month, day, nowLocal.hour) * 60000;

  SgScheduleSuggestion atNext(
    SgSchedulePreset preset,
    int hour, {
    bool alwaysTomorrow = false,
  }) {
    var y = year;
    var m = month;
    var d = day;
    if (alwaysTomorrow) {
      (y, m, d) = _nextCalendarDay(year, month, day);
    }
    var atMs = sgWallClockUtcMs(y, m, d, hour, offsetAt: offsetAt);
    if (!alwaysTomorrow && atMs <= nowMs) {
      (y, m, d) = _nextCalendarDay(year, month, day);
      atMs = sgWallClockUtcMs(y, m, d, hour, offsetAt: offsetAt);
    }
    return SgScheduleSuggestion(
      preset: preset,
      year: y,
      month: m,
      day: d,
      hour: hour,
      atMs: atMs,
      tzOffsetMin: offsetAt(y, m, d, hour),
    );
  }

  return <SgScheduleSuggestion>[
    atNext(SgSchedulePreset.tonight, sgPresetTonightHour),
    atNext(
      SgSchedulePreset.tomorrowMorning,
      sgPresetMorningHour,
      alwaysTomorrow: true,
    ),
    atNext(SgSchedulePreset.afterFajr, sgPresetAfterFajrHour),
  ];
}

/// Builds a custom suggestion from a picked local date and time. SG:MSG-11
SgScheduleSuggestion sgScheduleSuggestionAt(DateTime local) =>
    SgScheduleSuggestion(
      preset: SgSchedulePreset.custom,
      year: local.year,
      month: local.month,
      day: local.day,
      hour: local.hour,
      atMs: local.millisecondsSinceEpoch,
      tzOffsetMin: local.timeZoneOffset.inMinutes,
    );

/// Formats an offset in minutes as UTC+05:00 or UTC-04:00 for the schedule
/// time-zone note. SG:MSG-11
String sgFormatUtcOffset(int offsetMin) {
  final sign = offsetMin < 0 ? '-' : '+';
  final abs = offsetMin.abs();
  final h = (abs ~/ 60).toString().padLeft(2, '0');
  final m = (abs % 60).toString().padLeft(2, '0');
  return 'UTC$sign$h:$m';
}

enum SgScheduleState { scheduled, failed, cancelled, sent }

extension SgScheduleStateWire on SgScheduleState {
  String get wireValue => name;
  static SgScheduleState fromWire(String? value) {
    for (final item in SgScheduleState.values) {
      if (item.name == value) return item;
    }
    return SgScheduleState.scheduled;
  }
}

/// One scheduled message or time capsule stored in SQLCipher. SG:MSG-11
class SgScheduledMessage {
  const SgScheduledMessage({
    required this.id,
    required this.chatId,
    required this.body,
    required this.payload,
    required this.releaseAtMs,
    required this.tzOffsetMin,
    required this.capsule,
    this.opensAtMs,
    this.serverId,
    required this.state,
    required this.createdAtMs,
  });

  final String id;
  final String chatId;
  final String body;
  final Uint8List payload;
  final int releaseAtMs;
  final int tzOffsetMin;
  final bool capsule;
  final int? opensAtMs;
  final String? serverId;
  final SgScheduleState state;
  final int createdAtMs;
}

/// Server answer to a scheduled upload. SG:MSG-11
class SgScheduleUpload {
  const SgScheduleUpload({required this.serverId, required this.releaseAtMs});
  final String serverId;
  final int releaseAtMs;
}

/// Gateway scheduled-message endpoints. SG:MSG-11
abstract interface class SgScheduleApi {
  Future<SgScheduleUpload> create({
    required String username,
    required String idempotencyKey,
    required List<Map<String, Object?>> envelopes,
    required int releaseAtSec,
  });
  Future<void> cancel({required String scheduleId});
  void close();
}

/// Real HTTP client for `POST /v1/messages/{username}/scheduled` and
/// `DELETE /v1/scheduled/{id}`. SG:MSG-11
class SgGatewayScheduleApi implements SgScheduleApi {
  SgGatewayScheduleApi({
    Uri? baseUri,
    required this.accessToken,
    SgGatewayHttp? http,
  }) : _http = http ??
           SgGatewayHttp(
             baseUri: baseUri ?? Uri.parse(SgSignupConfig.gatewayBaseUrl),
           );

  final String accessToken;
  final SgGatewayHttp _http;

  @override
  Future<SgScheduleUpload> create({
    required String username,
    required String idempotencyKey,
    required List<Map<String, Object?>> envelopes,
    required int releaseAtSec,
  }) async {
    final json = await _http.send(
      'POST',
      '/v1/messages/${Uri.encodeComponent(username)}/scheduled',
      token: accessToken,
      idempotencyKey: idempotencyKey,
      body: <String, Object?>{
        'envelopes': envelopes,
        'release_at': releaseAtSec,
      },
    );
    final id = json?['id'];
    final release = json?['release_at'];
    if (id is! String || id.isEmpty) {
      throw const SgGatewayHttpException.invalidResponse();
    }
    return SgScheduleUpload(
      serverId: id,
      releaseAtMs: release is int ? release * 1000 : releaseAtSec * 1000,
    );
  }

  @override
  Future<void> cancel({required String scheduleId}) async {
    await _http.send(
      'DELETE',
      '/v1/scheduled/${Uri.encodeComponent(scheduleId)}',
      token: accessToken,
    );
  }

  @override
  void close() => _http.close();
}

enum SgReminderPreset { inOneHour, tonight, tomorrowMorning, custom }

class SgReminderSuggestion {
  const SgReminderSuggestion({required this.preset, required this.atMs});
  final SgReminderPreset preset;
  final int atMs;
}

/// One hour reminder lead time. SG:MSG-12
const int sgReminderHourMs = 3600000;

/// Reminder presets: in 1 hour, tonight at 20:00, tomorrow morning at 08:00.
/// SG:MSG-12
List<SgReminderSuggestion> sgReminderPresets(
  int nowMs, {
  SgZoneOffsetResolver offsetAt = sgDefaultZoneOffsetMinutes,
}) {
  final nowLocal = DateTime.fromMillisecondsSinceEpoch(nowMs);
  final schedule = sgSchedulePresets(nowLocal, offsetAt: offsetAt);
  return <SgReminderSuggestion>[
    SgReminderSuggestion(
      preset: SgReminderPreset.inOneHour,
      atMs: nowMs + sgReminderHourMs,
    ),
    SgReminderSuggestion(
      preset: SgReminderPreset.tonight,
      atMs: schedule[0].atMs,
    ),
    SgReminderSuggestion(
      preset: SgReminderPreset.tomorrowMorning,
      atMs: schedule[1].atMs,
    ),
  ];
}

enum SgReminderState { pending, fired, snoozed, done }

extension SgReminderStateWire on SgReminderState {
  String get wireValue => name;
  static SgReminderState fromWire(String? value) {
    for (final item in SgReminderState.values) {
      if (item.name == value) return item;
    }
    return SgReminderState.pending;
  }
}

/// One reminder on a message, stored in SQLCipher and scheduled as a local
/// notification. SG:MSG-12
class SgReminder {
  const SgReminder({
    required this.id,
    required this.messageId,
    required this.chatId,
    required this.preview,
    required this.remindAtMs,
    required this.state,
    required this.createdAtMs,
    required this.updatedAtMs,
  });

  final String id;
  final String messageId;
  final String chatId;
  final String preview;
  final int remindAtMs;
  final SgReminderState state;
  final int createdAtMs;
  final int updatedAtMs;
}

/// Snooze length used by the notification action and the in-chat sheet. SG:MSG-12
const int sgReminderSnoozeMs = 10 * 60000;

/// Stable positive notification id for one reminder id (Android request code).
/// SG:MSG-12
int sgReminderNotificationId(String reminderId) {
  var hash = 0x811c9dc5;
  for (final unit in reminderId.codeUnits) {
    hash ^= unit;
    hash = (hash * 0x01000193) & 0x7fffffff;
  }
  final id = hash % 900000;
  return id <= 0 ? id + 1 : id;
}

/// Capsule body visibility: covered until the open time arrives. The lock is
/// client-side on the recipient device; the recipient holds the key. SG:MSG-11
bool sgCapsuleOpen(int opensAtMs, int nowMs) => nowMs >= opensAtMs;

/// True when a stored message is still a closed time capsule. SG:MSG-11
bool sgCapsuleCovered(int? opensAtMs, int nowMs) =>
    opensAtMs != null && nowMs < opensAtMs;
