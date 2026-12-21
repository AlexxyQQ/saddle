package com.aayushpandey.saddle

import android.content.Context
import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel

/**
 * `saddle/vehicle_search`. Dart calls `update` whenever the background-search state
 * changes and `takeStopRequest` on start; native calls `stopRequested` when the rider
 * taps "Stop searching" and `nearby` when the low-power scan sees the paired vehicle.
 */
object VehicleSearchChannel {
    const val NAME = "saddle/vehicle_search"
    private const val NEARBY_EVERY_MS = 5_000L

    private val main = Handler(Looper.getMainLooper())
    private var channel: MethodChannel? = null
    private var nearbyAt = 0L

    fun attach(context: Context, messenger: BinaryMessenger) {
        val app = context.applicationContext
        channel = MethodChannel(messenger, NAME).apply {
            setMethodCallHandler { call, result ->
                when (call.method) {
                    "update" -> {
                        val arguments = call.arguments as? Map<*, *>
                        if (arguments == null) {
                            result.error("invalid_arguments", "update needs a map", null)
                        } else {
                            VehicleSearchPrefs(app).update(arguments)
                            result.success(VehicleSessionService.sync(app))
                        }
                    }
                    "takeStopRequest" -> {
                        val prefs = VehicleSearchPrefs(app)
                        val requested = prefs.stopRequested
                        prefs.stopRequested = false
                        result.success(requested)
                    }
                    else -> result.notImplemented()
                }
            }
        }
    }

    fun detach() = post { channel = null }

    fun stopRequested() = post { runCatching { channel?.invokeMethod("stopRequested", null) } }

    fun nearby() = post {
        val now = SystemClock.elapsedRealtime()
        if (now - nearbyAt < NEARBY_EVERY_MS) return@post
        nearbyAt = now
        runCatching { channel?.invokeMethod("nearby", null) }
    }

    private fun post(action: () -> Unit) {
        if (Looper.myLooper() == Looper.getMainLooper()) action() else main.post(action)
    }
}
