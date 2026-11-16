package my.edu.tarumt.smart_communication_app

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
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
    }
}
