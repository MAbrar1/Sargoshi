// @summary Reminder local-notification bridge for P07A-S05 (MSG-12): schedules, cancels and snoozes one Android AlarmManager alarm per reminder, using the OS notification channel so Focus and Do Not Disturb stay in control.
// SG:MSG-12 — reminders appear as real local notifications; snoozing from the notification keeps OS Focus profiles and Do Not Disturb in charge.
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'sg_scheduling.dart';

/// Schedules and cancels one device reminder notification. SG:MSG-12
abstract interface class SgReminderScheduler {
  Future<void> schedule(SgReminder reminder);
  Future<void> cancel(String reminderId);
}

/// Method-channel scheduler over `app.sargoshi/platform`. The Android host
/// uses AlarmManager + NotificationManager without a new plugin. Non-Android
/// hosts ignore the call. SG:MSG-12
class MethodChannelSgReminderScheduler implements SgReminderScheduler {
  const MethodChannelSgReminderScheduler();

  static const MethodChannel _channel = MethodChannel('app.sargoshi/platform');

  @override
  Future<void> schedule(SgReminder reminder) async {
    final preview = reminder.preview.length > 140
        ? reminder.preview.substring(0, 140)
        : reminder.preview;
    try {
      await _channel.invokeMethod<void>('scheduleReminder', <String, Object>{
        'id': sgReminderNotificationId(reminder.id),
        'atMs': reminder.remindAtMs,
        'title': 'Sargoshi',
        'body': preview,
      });
    } on MissingPluginException {
      // Non-Android hosts have no alarm service.
    } on PlatformException {
      // A refused alarm leaves the reminder stored so the next open retries.
    }
  }

  @override
  Future<void> cancel(String reminderId) async {
    try {
      await _channel.invokeMethod<void>('cancelReminder', <String, Object>{
        'id': sgReminderNotificationId(reminderId),
      });
    } on MissingPluginException {
      // Non-Android hosts have no alarm service.
    } on PlatformException {
      // Nothing to cancel when the alarm is already gone.
    }
  }
}

final sgReminderSchedulerProvider = Provider<SgReminderScheduler>(
  (ref) => const MethodChannelSgReminderScheduler(),
);
