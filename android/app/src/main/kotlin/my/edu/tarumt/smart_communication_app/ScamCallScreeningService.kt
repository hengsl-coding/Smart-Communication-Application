package my.edu.tarumt.smart_communication_app

import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.telecom.Call
import android.telecom.CallScreeningService
import android.telecom.TelecomManager
import org.json.JSONArray
import org.json.JSONObject

/**
 * Warns about possible scam calls while the phone rings (Android's call
 * screening, granted by the user as the "caller ID & spam" app).
 *
 * Calls are never blocked, silenced or rejected: the call always rings, and
 * a heads-up notification says why it may be a scam. The kinds, strongest
 * first: a number the user blocked after a scam check, a hidden number, an
 * overseas number, and a number that is not one of their trusted contacts.
 * The trusted and blocked numbers and the texts (in the app's language)
 * come from the app ([ScamCalls.configure]).
 */
class ScamCallScreeningService : CallScreeningService() {
    override fun onScreenCall(details: Call.Details) {
        // Always let the call through, straight away.
        respondToCall(details, CallResponse.Builder().build())
        if (details.callDirection != Call.Details.DIRECTION_INCOMING) return
        val prefs = ScamCalls.prefs(this)
        if (!prefs.getBoolean(ScamCalls.KEY_ENABLED, false)) return
        val number = details.handle?.schemeSpecificPart.orEmpty()
        val hidden = number.isBlank() ||
            details.handlePresentation != TelecomManager.PRESENTATION_ALLOWED
        val kind = ScamCalls.kindOf(prefs, number, hidden) ?: return
        ScamCalls.warn(this, kind, number)
    }
}

/** Settings shared by the app (MainActivity) and the screening service. */
object ScamCalls {
    const val KEY_ENABLED = "enabled"
    private const val PREFS = "scam_calls"
    private const val KEY_TRUSTED = "trusted"
    private const val KEY_BLOCKED = "blocked"
    private const val KEY_TEXTS = "texts"
    private const val KEY_RECENT = "recent"
    private const val CHANNEL_ID = "scam_calls"
    private const val NOTIFICATION_ID = 7101
    private const val MAX_RECENT = 20

    fun prefs(context: Context) =
        context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)

    /** The last 9 digits, so +60 12-345 6789 and 012-3456789 match. */
    fun key(number: String): String {
        val digits = number.filter { it.isDigit() }
        return if (digits.length <= 9) digits else digits.takeLast(9)
    }

    /** `blocked`, `hidden`, `overseas`, `unknown`, or null (trusted). */
    fun kindOf(
        prefs: android.content.SharedPreferences,
        number: String,
        hidden: Boolean,
    ): String? {
        if (hidden) return "hidden"
        val key = key(number)
        val blocked = prefs.getStringSet(KEY_BLOCKED, emptySet()) ?: emptySet()
        if (key.length >= 8 && key in blocked) return "blocked"
        val trusted = prefs.getStringSet(KEY_TRUSTED, emptySet()) ?: emptySet()
        if (key.length >= 8 && key in trusted) return null
        val compact = number.filter { it.isDigit() || it == '+' }
        if ((compact.startsWith("+") && !compact.startsWith("+60")) ||
            compact.startsWith("00")
        ) {
            return "overseas"
        }
        return "unknown"
    }

    fun configure(
        context: Context,
        enabled: Boolean,
        trusted: List<String>,
        blocked: List<String>,
        texts: Map<String, String>,
    ) {
        prefs(context).edit()
            .putBoolean(KEY_ENABLED, enabled)
            .putStringSet(KEY_TRUSTED, trusted.map(::key).filter { it.length >= 8 }.toSet())
            .putStringSet(KEY_BLOCKED, blocked.map(::key).filter { it.length >= 8 }.toSet())
            .putString(KEY_TEXTS, JSONObject(texts).toString())
            .apply()
    }

    fun warn(context: Context, kind: String, number: String) {
        val prefs = prefs(context)
        val texts = try {
            JSONObject(prefs.getString(KEY_TEXTS, "{}") ?: "{}")
        } catch (e: Exception) {
            JSONObject()
        }
        val title = texts.optString("title_$kind", "Possible scam call")
        val body = texts.optString(
            "body",
            "Do not share your OTP, PIN, password or bank details. Hang up if unsure.",
        )
        val shown = if (number.isBlank()) title else "$title: $number"

        val manager = context.getSystemService(NotificationManager::class.java)
        if (manager.getNotificationChannel(CHANNEL_ID) == null) {
            manager.createNotificationChannel(
                NotificationChannel(
                    CHANNEL_ID,
                    "Scam call warnings",
                    NotificationManager.IMPORTANCE_HIGH,
                ).apply {
                    description = "Warnings about possible scam calls while the phone rings"
                    // The phone is ringing already.
                    setSound(null, null)
                },
            )
        }
        val open = PendingIntent.getActivity(
            context,
            NOTIFICATION_ID,
            Intent(context, MainActivity::class.java)
                .addFlags(Intent.FLAG_ACTIVITY_SINGLE_TOP),
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
        )
        val notification = android.app.Notification.Builder(context, CHANNEL_ID)
            .setSmallIcon(R.drawable.ic_stat_notify)
            .setContentTitle(shown)
            .setContentText(body)
            .setStyle(android.app.Notification.BigTextStyle().bigText(body))
            .setCategory(android.app.Notification.CATEGORY_CALL)
            .setContentIntent(open)
            .setAutoCancel(true)
            .build()
        manager.notify(NOTIFICATION_ID, notification)
        remember(context, kind, number)
    }

    /** The warned calls, newest first, for the app's scam page. */
    fun recent(context: Context): List<Map<String, Any>> {
        val raw = prefs(context).getString(KEY_RECENT, "[]") ?: "[]"
        val list = try { JSONArray(raw) } catch (e: Exception) { JSONArray() }
        return (0 until list.length()).map { i ->
            val item = list.getJSONObject(i)
            mapOf(
                "number" to item.optString("number"),
                "kind" to item.optString("kind"),
                "at" to item.optLong("at"),
            )
        }
    }

    fun clearRecent(context: Context) {
        prefs(context).edit().putString(KEY_RECENT, "[]").apply()
    }

    private fun remember(context: Context, kind: String, number: String) {
        val prefs = prefs(context)
        val old = try {
            JSONArray(prefs.getString(KEY_RECENT, "[]") ?: "[]")
        } catch (e: Exception) {
            JSONArray()
        }
        val updated = JSONArray().put(
            JSONObject()
                .put("number", number)
                .put("kind", kind)
                .put("at", System.currentTimeMillis()),
        )
        for (i in 0 until minOf(old.length(), MAX_RECENT - 1)) {
            updated.put(old.get(i))
        }
        prefs.edit().putString(KEY_RECENT, updated.toString()).apply()
    }
}
