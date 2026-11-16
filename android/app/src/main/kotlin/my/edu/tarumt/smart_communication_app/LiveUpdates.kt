package my.edu.tarumt.smart_communication_app

import android.app.AlarmManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Build

/**
 * Android 16 "Live Updates": an ongoing countdown notification that asks to
 * be promoted, so the system shows it as a chip (or the phone's own island)
 * in the status bar, also outside the app.
 *
 * [schedule] sets an exact alarm for [startAt]; [LiveUpdateReceiver] then
 * posts the notification, so it appears even when the app is closed. It
 * counts down by itself and removes itself shortly after [dueAt], when the
 * reminder's own alarm notification takes over.
 */
object LiveUpdates {
    private const val CHANNEL_ID = "live_updates"
    private const val NOTIFICATION_ID = 7001
    private const val REQUEST_CODE = 7001

    const val EXTRA_TITLE = "title"
    const val EXTRA_TEXT = "text"
    const val EXTRA_DUE_AT = "dueAt"

    /** Keeps the update for this long after the due time. */
    private const val LINGER_MS = 60_000L

    fun schedule(context: Context, title: String, text: String, startAt: Long, dueAt: Long) {
        cancel(context)
        if (dueAt <= System.currentTimeMillis()) return
        if (startAt <= System.currentTimeMillis()) {
            post(context, title, text, dueAt)
            return
        }
        val alarms = context.getSystemService(AlarmManager::class.java)
        val pending = alarmIntent(context, title, text, dueAt)
        if (Build.VERSION.SDK_INT < 31 || alarms.canScheduleExactAlarms()) {
            alarms.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, startAt, pending)
        } else {
            alarms.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, startAt, pending)
        }
    }

    fun cancel(context: Context) {
        context.getSystemService(AlarmManager::class.java)
            .cancel(alarmIntent(context, "", "", 0L))
        context.getSystemService(NotificationManager::class.java).cancel(NOTIFICATION_ID)
    }

    /** What the phone allows: posting at all, and promotion to the status bar. */
    fun status(context: Context): Map<String, Any> {
        val manager = context.getSystemService(NotificationManager::class.java)
        return mapOf(
            "sdk" to Build.VERSION.SDK_INT,
            "notificationsEnabled" to manager.areNotificationsEnabled(),
            "canPromote" to (Build.VERSION.SDK_INT >= 36 && manager.canPostPromotedNotifications()),
        )
    }

    fun post(context: Context, title: String, text: String, dueAt: Long) {
        val now = System.currentTimeMillis()
        if (dueAt + LINGER_MS <= now) return
        val manager = context.getSystemService(NotificationManager::class.java)
        if (manager.getNotificationChannel(CHANNEL_ID) == null) {
            // Above "min" importance (required for promotion), but silent:
            // the reminder itself rings at the due time.
            val channel = NotificationChannel(
                CHANNEL_ID,
                "Coming up",
                NotificationManager.IMPORTANCE_DEFAULT,
            ).apply {
                description = "Countdown to your next reminder"
                setSound(null, null)
                enableVibration(false)
            }
            manager.createNotificationChannel(channel)
        }
        val open = PendingIntent.getActivity(
            context,
            REQUEST_CODE,
            Intent(context, MainActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_SINGLE_TOP),
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
        )
        val builder = Notification.Builder(context, CHANNEL_ID)
            .setSmallIcon(R.drawable.ic_stat_notify)
            .setContentTitle(title)
            .setContentText(text)
            .setContentIntent(open)
            .setCategory(Notification.CATEGORY_REMINDER)
            .setOngoing(true)
            .setOnlyAlertOnce(true)
            // Counts down to the due time by itself.
            .setWhen(dueAt)
            .setShowWhen(true)
            .setUsesChronometer(true)
            .setChronometerCountDown(true)
            .setTimeoutAfter(dueAt + LINGER_MS - now)
        if (Build.VERSION.SDK_INT >= 36) {
            builder.setRequestPromotedOngoing(true)
        }
        manager.notify(NOTIFICATION_ID, builder.build())
    }

    private fun alarmIntent(context: Context, title: String, text: String, dueAt: Long): PendingIntent =
        PendingIntent.getBroadcast(
            context,
            REQUEST_CODE,
            Intent(context, LiveUpdateReceiver::class.java)
                .putExtra(EXTRA_TITLE, title)
                .putExtra(EXTRA_TEXT, text)
                .putExtra(EXTRA_DUE_AT, dueAt),
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
        )
}

/** Posts the scheduled Live Update when its alarm goes off. */
class LiveUpdateReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        LiveUpdates.post(
            context,
            intent.getStringExtra(LiveUpdates.EXTRA_TITLE) ?: return,
            intent.getStringExtra(LiveUpdates.EXTRA_TEXT) ?: "",
            intent.getLongExtra(LiveUpdates.EXTRA_DUE_AT, 0L),
        )
    }
}
