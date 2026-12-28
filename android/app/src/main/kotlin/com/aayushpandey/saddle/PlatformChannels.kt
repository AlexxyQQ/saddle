package com.aayushpandey.saddle

import android.Manifest
import android.annotation.SuppressLint
import android.bluetooth.BluetoothManager
import android.bluetooth.BluetoothProfile
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.os.BatteryManager
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import android.provider.CallLog
import android.provider.Settings
import android.telephony.SubscriptionManager
import android.telephony.TelephonyManager
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors

/**
 * The app's own platform channels, registered once per engine with the application
 * context, so they work the same whether the engine was started by the activity or
 * headless by [VehicleSessionService] after a reboot.
 */
class PlatformChannels(private val context: Context, private val messenger: BinaryMessenger) {
    private var missedCalls = 0
    private var missedCallsAt = 0L
    private val calls by lazy { CallControl(context) }
    private val worker: ExecutorService = Executors.newSingleThreadExecutor()
    private val main = Handler(Looper.getMainLooper())

    fun register() {
        MethodChannel(messenger, CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "connectedDevices" -> result.success(connectedDevices())
                else -> result.notImplemented()
            }
        }
        MethodChannel(messenger, PHONE_CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "status" -> result.success(phoneStatus())
                else -> result.notImplemented()
            }
        }
        EventChannel(messenger, NotificationRelay.CHANNEL).setStreamHandler(NotificationRelay)
        EventChannel(messenger, NowPlayingRelay.CHANNEL).setStreamHandler(NowPlayingRelay)
        CallStateWatcher.hold(context, CALL_STATE_HOLDER)
        MethodChannel(messenger, RIDE_CHANNEL).setMethodCallHandler(::onRideCall)
        VehicleSearchChannel.attach(context, messenger)
        CrashAlertChannel.attach(context, messenger)
    }

    /** Engine teardown: stop the SMS/call-log worker so threads don't pile up per engine. */
    fun shutdown() {
        worker.shutdown()
    }

    private fun onRideCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "isListenerEnabled" -> result.success(listenerEnabled())
            "openListenerSettings" -> openListenerSettings(result)
            "acceptCall" -> guarded(result, CallControl.ANSWER) { calls.accept() }
            "endCall" -> guarded(result, CallControl.ANSWER) { calls.end() }
            "sendSms" -> {
                val number = call.argument<String>("number")
                val text = call.argument<String>("text")
                if (number.isNullOrBlank() || text.isNullOrBlank()) {
                    result.error(INVALID, "number and text are required", null)
                } else {
                    guarded(result, CallControl.SMS, background = true) { calls.sendSms(number, text) }
                }
            }
            "lastCallNumber" -> {
                val within = call.argument<Number>("withinMs")?.toLong() ?: DEFAULT_WITHIN_MS
                guarded(result, CallControl.CALL_LOG, background = true) { calls.lastCallNumber(within) }
            }
            else -> result.notImplemented()
        }
    }

    private fun guarded(
        result: MethodChannel.Result,
        permission: String,
        background: Boolean = false,
        action: () -> Any?,
    ) {
        if (!granted(permission)) {
            result.error(PERMISSION_DENIED, "Missing $permission", null)
            return
        }
        val run = Runnable {
            val outcome = runCatching(action)
            main.post {
                outcome.fold(
                    onSuccess = { result.success(it) },
                    onFailure = { result.error(FAILED, it.message, null) },
                )
            }
        }
        if (background) {
            if (worker.isShutdown) {
                result.error(FAILED, "Channel shut down", null)
                return
            }
            runCatching { worker.execute(run) }.onFailure {
                result.error(FAILED, it.message, null)
            }
        } else {
            run.run()
        }
    }

    private fun listenerEnabled(): Boolean {
        val flat = Settings.Secure.getString(context.contentResolver, ENABLED_LISTENERS) ?: return false
        return flat.split(':').mapNotNull(ComponentName::unflattenFromString)
            .any { it.packageName == context.packageName }
    }

    private fun openListenerSettings(result: MethodChannel.Result) {
        val opened = runCatching {
            context.startActivity(
                Intent(Settings.ACTION_NOTIFICATION_LISTENER_SETTINGS).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK),
            )
        }.isSuccess
        if (opened) result.success(true) else result.error(UNAVAILABLE, "No listener settings screen", null)
    }

    private fun connectedDevices(): List<Map<String, String>> {
        val granted = Build.VERSION.SDK_INT < Build.VERSION_CODES.S ||
            granted(Manifest.permission.BLUETOOTH_CONNECT)
        if (!granted) return emptyList()
        val manager = context.getSystemService(BluetoothManager::class.java) ?: return emptyList()
        return runCatching {
            manager.getConnectedDevices(BluetoothProfile.GATT).map { device ->
                mapOf("address" to device.address, "name" to (device.name ?: ""))
            }
        }.getOrDefault(emptyList())
    }

    private fun phoneStatus(): Map<String, Int> {
        val telephony = dataTelephony()
        return mapOf(
            "battery" to batteryPercent(),
            "signal" to signalLevel(telephony),
            "network" to networkType(telephony),
            "missedCalls" to missedCallCount(),
        )
    }

    private fun batteryPercent(): Int = runCatching {
        context.getSystemService(BatteryManager::class.java)
            ?.getIntProperty(BatteryManager.BATTERY_PROPERTY_CAPACITY) ?: 0
    }.getOrDefault(0).coerceIn(0, 100)

    private fun dataTelephony(): TelephonyManager? {
        val base = context.getSystemService(TelephonyManager::class.java) ?: return null
        val subscription = SubscriptionManager.getDefaultDataSubscriptionId()
        if (subscription == SubscriptionManager.INVALID_SUBSCRIPTION_ID) return base
        return runCatching { base.createForSubscriptionId(subscription) }.getOrDefault(base)
    }

    private fun signalLevel(telephony: TelephonyManager?): Int {
        if (telephony == null || Build.VERSION.SDK_INT < Build.VERSION_CODES.P) return 0
        val strength = runCatching { telephony.signalStrength }.getOrNull() ?: return 0
        val best = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            runCatching { strength.cellSignalStrengths.maxOfOrNull { it.level } }.getOrNull()
        } else {
            null
        }
        return maxOf(strength.level, best ?: 0).coerceIn(0, 4)
    }

    @SuppressLint("MissingPermission")
    private fun networkType(telephony: TelephonyManager?): Int {
        if (telephony == null || !granted(Manifest.permission.READ_PHONE_STATE)) return 0
        return runCatching { telephony.dataNetworkType }.getOrDefault(0)
    }

    private fun missedCallCount(): Int {
        if (!granted(Manifest.permission.READ_CALL_LOG)) return 0
        val now = SystemClock.elapsedRealtime()
        if (missedCallsAt != 0L && now - missedCallsAt < MISSED_CALLS_CACHE_MS) return missedCalls
        missedCalls = runCatching {
            context.contentResolver.query(
                CallLog.Calls.CONTENT_URI,
                arrayOf(CallLog.Calls._ID),
                "${CallLog.Calls.TYPE} = ? AND ${CallLog.Calls.NEW} = 1",
                arrayOf(CallLog.Calls.MISSED_TYPE.toString()),
                null,
            )?.use { it.count } ?: 0
        }.getOrDefault(0)
        missedCallsAt = now
        return missedCalls
    }

    private fun granted(permission: String) =
        context.checkSelfPermission(permission) == PackageManager.PERMISSION_GRANTED

    companion object {
        const val CALL_STATE_HOLDER = "app"
        private const val CHANNEL = "saddle/bluetooth"
        private const val PHONE_CHANNEL = "saddle/phone"
        private const val RIDE_CHANNEL = "saddle/ride_assist"
        private const val ENABLED_LISTENERS = "enabled_notification_listeners"
        private const val PERMISSION_DENIED = "permission_denied"
        private const val FAILED = "failed"
        private const val INVALID = "invalid_arguments"
        private const val UNAVAILABLE = "unavailable"
        private const val DEFAULT_WITHIN_MS = 120_000L
        private const val MISSED_CALLS_CACHE_MS = 30_000L
    }
}
