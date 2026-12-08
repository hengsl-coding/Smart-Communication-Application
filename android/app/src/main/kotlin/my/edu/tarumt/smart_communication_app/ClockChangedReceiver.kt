package my.edu.tarumt.smart_communication_app

import android.app.NotificationManager
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Handler
import android.os.Looper
import android.util.Log
import java.time.Duration
import java.time.LocalDateTime
import java.time.ZoneId
import java.time.ZonedDateTime

/**
 * The phone's time or time zone was changed by hand. A daily or weekly
 * reminder is an alarm for one fixed moment (say, tomorrow 15:00 once
 * today's has passed), so after the clock is changed it could wait for the
 * wrong day. For each repeating reminder:
 *
 * - the clock is now at its time or just after it (up to [JUST_PASSED]),
 *   e.g. set to 15:00 or 15:03 for a 15:00 reminder: it is shown now;
 * - otherwise it is moved to its next time from the new clock, e.g. set
 *   to 14:50: it rings at 15:00 today.
 *
 * Moving the clock forward also makes Android fire every alarm it jumped
 * over, all at once (08:00, 10:00 and 12:00 reminders all showing at
 * 17:00). Those were missed, not due now, so they are taken away again;
 * the app still lists them as not done.
 *
 * Uses the notification plugin's own saved reminders, showing and
 * rescheduling (not public, so reached by reflection; kept by
 * proguard-rules.pro). The app also reschedules all reminders when it is
 * opened again.
 */
class ClockChangedReceiver : BroadcastReceiver() {
    companion object {
        private const val TAG = "ClockChangedReceiver"
        private val JUST_PASSED: Duration = Duration.ofMinutes(10)

        /** Notifications posted this recently were fired by the change. */
        private const val FIRED_BY_CHANGE_MS = 20_000L

        /** Jumped-over alarms can arrive a little after this broadcast. */
        private val CLEAN_UP_AFTER_MS = longArrayOf(0L, 2_000L, 5_000L)
    }

    override fun onReceive(context: Context, intent: Intent) {
        val action = intent.action
        if (action != Intent.ACTION_TIME_CHANGED &&
            action != Intent.ACTION_TIMEZONE_CHANGED
        ) {
            return
        }
        val repeating = mutableSetOf<Int>()
        val dueNow = mutableSetOf<Int>()
        try {
            moveReminders(context, repeating, dueNow)
        } catch (e: Exception) {
            Log.w(TAG, "Reminders not moved: $e")
        }
        if (repeating.isEmpty()) return
        val pending = goAsync()
        val handler = Handler(Looper.getMainLooper())
        CLEAN_UP_AFTER_MS.forEachIndexed { i, delay ->
            handler.postDelayed({
                try {
                    removeJumpedOver(context, repeating, dueNow)
                } catch (e: Exception) {
                    Log.w(TAG, "Jumped-over reminders not removed: $e")
                }
                if (i == CLEAN_UP_AFTER_MS.lastIndex) pending.finish()
            }, delay)
        }
    }

    private fun moveReminders(
        context: Context,
        repeating: MutableSet<Int>,
        dueNow: MutableSet<Int>,
    ) {
        val plugin = Class.forName(
            "com.dexterous.flutterlocalnotifications.FlutterLocalNotificationsPlugin"
        )
        val details = Class.forName(
            "com.dexterous.flutterlocalnotifications.models.NotificationDetails"
        )
        fun method(name: String, vararg types: Class<*>) =
            plugin.getDeclaredMethod(name, *types).apply { isAccessible = true }
        val load = method("loadScheduledNotifications", Context::class.java)
        val moveToNext = method(
            "zonedScheduleNextNotificationMatchingDateComponents",
            Context::class.java,
            details,
        )
        val show = method("showNotification", Context::class.java, details)
        val scheduleNext = method("scheduleNextNotification", Context::class.java, details)
        val idField = details.getField("id")
        val repeatsField = details.getField("matchDateTimeComponents")
        val atField = details.getField("scheduledDateTime")
        val zoneField = details.getField("timeZoneName")

        val saved = load.invoke(null, context) as? List<*> ?: return
        for (reminder in saved) {
            if (reminder == null) continue
            val repeats = (repeatsField.get(reminder) as? Enum<*>)?.name ?: continue
            val id = idField.get(reminder) as? Int ?: continue
            repeating.add(id)
            try {
                val zone = ZoneId.of(zoneField.get(reminder) as String)
                val at = LocalDateTime.parse(atField.get(reminder) as String)
                val now = ZonedDateTime.now(zone)
                val today = now.with(at.toLocalTime())
                val dayMatches = when (repeats) {
                    "Time" -> true
                    "DayOfWeekAndTime" -> today.dayOfWeek == at.dayOfWeek
                    else -> false
                }
                val since = Duration.between(today, now)
                if (dayMatches && !since.isNegative && since <= JUST_PASSED) {
                    // What the alarm itself would have done.
                    dueNow.add(id)
                    show.invoke(null, context, reminder)
                    scheduleNext.invoke(null, context, reminder)
                } else {
                    moveToNext.invoke(null, context, reminder)
                }
            } catch (e: Exception) {
                Log.w(TAG, "Reminder not moved: $e")
            }
        }
    }

    /** Takes away reminders Android just fired only because the clock
     *  jumped past their time. */
    private fun removeJumpedOver(context: Context, repeating: Set<Int>, dueNow: Set<Int>) {
        val manager = context.getSystemService(NotificationManager::class.java) ?: return
        val now = System.currentTimeMillis()
        for (shown in manager.activeNotifications) {
            if (shown.id in repeating &&
                shown.id !in dueNow &&
                now - shown.postTime in 0..FIRED_BY_CHANGE_MS
            ) {
                manager.cancel(shown.tag, shown.id)
            }
        }
    }
}
