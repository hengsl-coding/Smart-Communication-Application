package my.edu.tarumt.smart_communication_app

import android.app.role.RoleManager
import android.content.Intent
import android.os.Build
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

// A FlutterFragmentActivity: Health Connect asks for its permissions with
// registerForActivityResult, which needs a ComponentActivity.
class MainActivity : FlutterFragmentActivity() {
    /** The answer to "requestRole", sent when the user has decided. */
    private var pendingRole: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // Countdown notification to the next reminder (see LiveUpdates.kt).
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "smart_communication/live_updates")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "schedule" -> {
                        LiveUpdates.schedule(
                            applicationContext,
                            call.argument<String>("title") ?: "",
                            call.argument<String>("text") ?: "",
                            call.argument<Number>("startAt")?.toLong() ?: 0L,
                            call.argument<Number>("dueAt")?.toLong() ?: 0L,
                        )
                        result.success(null)
                    }
                    "cancel" -> {
                        LiveUpdates.cancel(applicationContext)
                        result.success(null)
                    }
                    "status" -> result.success(LiveUpdates.status(applicationContext))
                    else -> result.notImplemented()
                }
            }

        // Scam call warnings (see ScamCallScreeningService.kt).
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "smart_communication/scam_calls")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "status" -> result.success(
                        mapOf(
                            "supported" to (Build.VERSION.SDK_INT >= 29),
                            "hasRole" to hasScreeningRole(),
                            "enabled" to ScamCalls.prefs(applicationContext)
                                .getBoolean(ScamCalls.KEY_ENABLED, false),
                        ),
                    )
                    "requestRole" -> requestScreeningRole(result)
                    "configure" -> {
                        ScamCalls.configure(
                            applicationContext,
                            call.argument<Boolean>("enabled") ?: false,
                            call.argument<List<String>>("trusted") ?: emptyList(),
                            call.argument<List<String>>("blocked") ?: emptyList(),
                            call.argument<Map<String, String>>("texts") ?: emptyMap(),
                        )
                        result.success(null)
                    }
                    "recent" -> result.success(ScamCalls.recent(applicationContext))
                    "clearRecent" -> {
                        ScamCalls.clearRecent(applicationContext)
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun hasScreeningRole(): Boolean {
        if (Build.VERSION.SDK_INT < 29) return false
        val roles = getSystemService(RoleManager::class.java) ?: return false
        return roles.isRoleAvailable(RoleManager.ROLE_CALL_SCREENING) &&
            roles.isRoleHeld(RoleManager.ROLE_CALL_SCREENING)
    }

    /** Android's own prompt: "Set PulseChat as your caller ID & spam app?" */
    private fun requestScreeningRole(result: MethodChannel.Result) {
        if (Build.VERSION.SDK_INT < 29) {
            result.success(false)
            return
        }
        if (hasScreeningRole()) {
            result.success(true)
            return
        }
        val roles = getSystemService(RoleManager::class.java)
        if (roles == null || !roles.isRoleAvailable(RoleManager.ROLE_CALL_SCREENING)) {
            result.success(false)
            return
        }
        pendingRole?.success(false)
        pendingRole = result
        @Suppress("DEPRECATION")
        startActivityForResult(
            roles.createRequestRoleIntent(RoleManager.ROLE_CALL_SCREENING),
            REQUEST_SCREENING_ROLE,
        )
    }

    @Deprecated("Deprecated in Java")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        @Suppress("DEPRECATION")
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode == REQUEST_SCREENING_ROLE) {
            pendingRole?.success(hasScreeningRole())
            pendingRole = null
        }
    }

    companion object {
        private const val REQUEST_SCREENING_ROLE = 7102
    }
}
