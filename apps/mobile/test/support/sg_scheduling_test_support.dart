// @summary Test double for the P07A-S05 scheduling backend used by widget and golden tests: scheduled messages, reminders, message info and chat appearance in memory.
// SG:MSG-11 SG:MSG-12 SG:MSG-13 SG:MSG-15 STE-14 STE-15 SCR-033
import 'dart:async';
import 'dart:typed_data';

import 'package:sargoshi/data/sg_message_info.dart';
import 'package:sargoshi/data/sg_scheduling.dart';
import 'package:sargoshi/data/sg_scheduling_repository.dart';
import 'package:sargoshi/data/sg_wallpapers.dart';

class FakeSchedulingBackend implements SgSchedulingBackend {
  FakeSchedulingBackend({
    List<SgScheduledMessage>? scheduled,
    List<SgReminder>? reminders,
    this.appearance = const SgChatAppearance(),
    SgMessageInfo? info,
    this.messageInfo = true,
  }) : scheduledList = List<SgScheduledMessage>.of(
         scheduled ?? const <SgScheduledMessage>[],
       ),
       remindersList = List<SgReminder>.of(reminders ?? const <SgReminder>[]),
       info = info ?? SgMessageInfo.empty('none');

  final List<SgScheduledMessage> scheduledList;
  final List<SgReminder> remindersList;
  SgChatAppearance appearance;
  SgMessageInfo info;
  bool messageInfo;
  Object? scheduleError;
  Object? infoError;
  Completer<SgMessageInfo>? infoGate;
  int _seq = 0;
  int scheduleCalls = 0;
  int cancelCalls = 0;
  int reminderSaves = 0;
  int reminderSnoozes = 0;
  int reminderCancels = 0;
  int infoLoads = 0;
  int messageInfoWrites = 0;

  @override
  Future<List<SgScheduledMessage>> loadScheduled(String chatId) async =>
      scheduledList
          .where((item) => item.chatId == chatId)
          .toList(growable: false);

  @override
  Future<SgScheduledMessage> scheduleMessage({
    required String chatId,
    required String body,
    required int releaseAtMs,
    required int tzOffsetMin,
    int? opensAtMs,
    required int nowMs,
  }) async {
    scheduleCalls++;
    final error = scheduleError;
    if (error != null) throw error;
    final id = 'sch-fake-${++_seq}';
    final capsule = opensAtMs != null;
    final saved = SgScheduledMessage(
      id: id,
      chatId: chatId,
      body: body,
      payload: Uint8List.fromList(const <int>[1, 2, 3]),
      releaseAtMs: capsule ? nowMs : releaseAtMs,
      tzOffsetMin: tzOffsetMin,
      capsule: capsule,
      opensAtMs: opensAtMs,
      serverId: 'srv-$_seq',
      state: SgScheduleState.scheduled,
      createdAtMs: nowMs,
    );
    scheduledList.add(saved);
    return saved;
  }

  @override
  Future<void> cancelScheduled(String scheduledId) async {
    cancelCalls++;
    final index = scheduledList.indexWhere((item) => item.id == scheduledId);
    if (index < 0) return;
    final item = scheduledList[index];
    scheduledList[index] = SgScheduledMessage(
      id: item.id,
      chatId: item.chatId,
      body: item.body,
      payload: item.payload,
      releaseAtMs: item.releaseAtMs,
      tzOffsetMin: item.tzOffsetMin,
      capsule: item.capsule,
      opensAtMs: item.opensAtMs,
      state: SgScheduleState.cancelled,
      createdAtMs: item.createdAtMs,
    );
  }

  @override
  Future<List<SgReminder>> loadReminders(String chatId) async => remindersList
      .where((item) => item.chatId == chatId)
      .toList(growable: false);

  @override
  Future<List<SgReminder>> upcomingReminders({
    required int fromMs,
    int limit = 50,
  }) async => remindersList
      .where(
        (item) =>
            (item.state == SgReminderState.pending ||
                item.state == SgReminderState.snoozed) &&
            item.remindAtMs >= fromMs,
      )
      .take(limit)
      .toList(growable: false);

  @override
  Future<SgReminder> saveReminder({
    required String messageId,
    required String chatId,
    required String preview,
    required int remindAtMs,
    required int nowMs,
  }) async {
    reminderSaves++;
    final saved = SgReminder(
      id: 'rem-fake-${++_seq}',
      messageId: messageId,
      chatId: chatId,
      preview: preview,
      remindAtMs: remindAtMs,
      state: SgReminderState.pending,
      createdAtMs: nowMs,
      updatedAtMs: nowMs,
    );
    remindersList.add(saved);
    return saved;
  }

  @override
  Future<void> snoozeReminder(
    String reminderId, {
    required int untilMs,
    required int nowMs,
  }) async {
    reminderSnoozes++;
    final index = remindersList.indexWhere((item) => item.id == reminderId);
    if (index < 0) return;
    final item = remindersList[index];
    remindersList[index] = SgReminder(
      id: item.id,
      messageId: item.messageId,
      chatId: item.chatId,
      preview: item.preview,
      remindAtMs: untilMs,
      state: SgReminderState.snoozed,
      createdAtMs: item.createdAtMs,
      updatedAtMs: nowMs,
    );
  }

  @override
  Future<void> cancelReminder(String reminderId, {required int nowMs}) async {
    reminderCancels++;
    final index = remindersList.indexWhere((item) => item.id == reminderId);
    if (index < 0) return;
    final item = remindersList[index];
    remindersList[index] = SgReminder(
      id: item.id,
      messageId: item.messageId,
      chatId: item.chatId,
      preview: item.preview,
      remindAtMs: item.remindAtMs,
      state: SgReminderState.done,
      createdAtMs: item.createdAtMs,
      updatedAtMs: nowMs,
    );
  }

  @override
  Future<SgMessageInfo> loadMessageInfo(
    String messageId, {
    List<String> members = const <String>[],
  }) async {
    infoLoads++;
    final gate = infoGate;
    if (gate != null) return gate.future;
    final error = infoError;
    if (error != null) throw error;
    if (info.messageId != messageId) return SgMessageInfo.empty(messageId);
    return info;
  }

  @override
  Future<void> recordReceipt({
    required String messageId,
    required String memberId,
    int? deliveredAtMs,
    int? readAtMs,
  }) async {}

  @override
  Future<SgChatAppearance> loadAppearance(String chatId) async => appearance;

  @override
  Future<void> saveAppearance(
    String chatId, {
    required bool perChat,
    String? wallpaperId,
    String? accentId,
  }) async {
    if (!perChat) {
      appearance = const SgChatAppearance();
      return;
    }
    final preset = sgWallpaperById(wallpaperId);
    appearance = SgChatAppearance(
      perChat: true,
      wallpaperId: preset.id == sgWallpaperDefaultId ? null : preset.id,
      accentId: accentId != null && sgIsKnownAccent(accentId) ? accentId : null,
    );
  }

  @override
  Future<bool> messageInfoEnabled() async => messageInfo;

  @override
  Future<void> setMessageInfoEnabled(bool value) async {
    messageInfoWrites++;
    messageInfo = value;
  }

  @override
  Future<void> close() async {}
}
