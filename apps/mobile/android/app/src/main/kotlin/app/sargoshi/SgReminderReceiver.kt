// @summary Broadcast receiver for P07A-S05 message reminders (MSG-12): posts the local notification, handles the Snooze action and reschedules the alarm.
// SG:MSG-12 — reminder notifications with a Snooze action on the Android host; Do Not Disturb and Focus profiles stay in control.
package app.sargoshi

import android.app.AlarmManager
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat

class SgReminderReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val id = intent.getIntExtra("id", 0)
        if (id <= 0) return
        val title = intent.getStringExtra("title") ?: "Sargoshi"
        val body = intent.getStringExtra("body") ?: ""
        when (intent.action) {
            ACTION_SNOOZE -> {
                val until = System.currentTimeMillis() + SNOOZE_MS
                val next = Intent(context, SgReminderReceiver::class.java).apply {
                    action = ACTION_FIRE
                    putExtra("id", id)
                    putExtra("title", title)
                    putExtra("body", body)
                }
                val pending = PendingIntent.getBroadcast(
                    context,
                    id,
                    next,
                    PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
                )
                val alarms = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
                alarms.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, until, pending)
                NotificationManagerCompat.from(context).cancel(id)
            }
            ACTION_FIRE -> post(context, id, title, body)
        }
    }

    private fun post(context: Context, id: Int, title: String, body: String) {
        val manager = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        if (manager.getNotificationChannel(CHANNEL_ID) == null) {
            val channel = NotificationChannel(CHANNEL_ID, "Message reminders", NotificationManager.IMPORTANCE_DEFAULT)
            channel.description = "Reminders you set on messages"
            manager.createNotificationChannel(channel)
        }
        val open = Intent(context, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_SINGLE_TOP
        }
        val openPending = PendingIntent.getActivity(
            context,
            id,
            open,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        val snooze = Intent(context, SgReminderReceiver::class.java).apply {
            action = ACTION_SNOOZE
            putExtra("id", id)
            putExtra("title", title)
            putExtra("body", body)
        }
        val snoozePending = PendingIntent.getBroadcast(
            context,
            id + 1000000,
            snooze,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        val notification = NotificationCompat.Builder(context, CHANNEL_ID)
            .setSmallIcon(android.R.drawable.ic_dialog_info)
            .setContentTitle(title)
            .setContentText(body)
            .setContentIntent(openPending)
            .setAutoCancel(true)
            .addAction(0, "Snooze 10 min", snoozePending)
            .build()
        // When notification permission is denied the OS drops the notification;
        // catch the security error so the receiver never crashes. SG:MSG-12
        try {
            NotificationManagerCompat.from(context).notify(id, notification)
        } catch (_: SecurityException) {
        }
    }

    companion object {
        const val ACTION_FIRE = "app.sargoshi.REMINDER_FIRE"
        const val ACTION_SNOOZE = "app.sargoshi.REMINDER_SNOOZE"
        const val CHANNEL_ID = "sg_reminders"
        const val SNOOZE_MS = 10 * 60 * 1000L
    }
}
