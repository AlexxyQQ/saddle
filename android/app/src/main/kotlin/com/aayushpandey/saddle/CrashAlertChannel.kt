package com.aayushpandey.saddle

import android.Manifest
import android.annotation.SuppressLint
import android.app.Activity
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.pm.PackageManager
import android.media.AudioAttributes
import android.media.RingtoneManager
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.PowerManager
import android.telephony.SmsManager
import android.telephony.TelephonyManager
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel

/**
 * `saddle/crash_alert`. Dart decides when a crash happened; native only samples the
 * accelerometer ([CrashSensor]), shows the full-screen countdown notification, keeps the
 * CPU awake for the countdown, and sends the texts while reporting what happened to each.
 */
object CrashAlertChannel : EventChannel.StreamHandler {
    const val NAME = "saddle/crash_alert"
    const val EVENTS = "saddle/crash_alert/events"
    const val EXTRA_CRASH = "saddle_crash_alert"
    private const val NOTIFICATION_CHANNEL = "crash_alert"
    private const val NOTIFICATION_ID = 8105
    private const val PREFS = "saddle_crash_alert"
    private const val KEY_OK = "ok_pressed"
    private const val WAKE_MS = 90_000L
    private const val SMS_TIMEOUT_MS = 30_000L
    private val VIBRATION = longArrayOf(0, 600, 300, 600, 300, 600)

    private val main = Handler(Looper.getMainLooper())
    @Volatile private var sink: EventChannel.EventSink? = null
    @Volatile private var sensor: CrashSensor? = null
    private var wakeLock: PowerManager.WakeLock? = null
    private var smsCounter = 0

    fun attach(context: Context, messenger: BinaryMessenger) {
        val app = context.applicationContext
        MethodChannel(messenger, NAME).setMethodCallHandler { call, result ->
            when (call.method) {
                "setSampling" -> result.success(setSampling(app, call.argument<Boolean>("on") == true))
                "showAlert" -> {
                    show(app, call)
                    result.success(true)
                }
                "clearAlert" -> {
                    clear(app)
                    result.success(true)
                }
                "takeOkPressed" -> result.success(takeOk(app))
                "sendSms" -> {
                    val number = call.argument<String>("number")
                    val text = call.argument<String>("text")
                    if (number.isNullOrBlank() || text.isNullOrBlank()) {
                        result.error("invalid_arguments", "number and text are required", null)
                    } else {
                        sendSms(app, number, text) { result.success(it) }
                    }
                }
                else -> result.notImplemented()
            }
        }
        EventChannel(messenger, EVENTS).setStreamHandler(this)
    }

    override fun onListen(arguments: Any?, events: EventChannel.EventSink) {
        sink = events
    }

    override fun onCancel(arguments: Any?) {
        sink = null
    }

    /** Engine teardown: stops the 100 Hz sampler and drops the dead engine's sink. */
    fun stop() {
        sensor?.stop()
        sensor = null
        main.post { sink = null }
    }

    fun okPressed(context: Context) {
        val app = context.applicationContext
        clear(app)
        main.post {
            val target = sink
            if (target != null) {
                target.success(mapOf("type" to "ok"))
            } else {
                prefs(app).edit().putBoolean(KEY_OK, true).apply()
            }
        }
    }

    private fun setSampling(app: Context, on: Boolean): Boolean {
        if (!on) {
            sensor?.stop()
            return false
        }
        val active = sensor ?: CrashSensor(app) { event ->
            main.post { runCatching { sink?.success(event) } }
        }.also { sensor = it }
        return active.start()
    }

    private fun takeOk(app: Context): Boolean {
        val pressed = prefs(app).getBoolean(KEY_OK, false)
        prefs(app).edit().putBoolean(KEY_OK, false).apply()
        return pressed
    }

    @Suppress("DEPRECATION")
    @SuppressLint("WakelockTimeout")
    private fun show(app: Context, call: io.flutter.plugin.common.MethodCall) {
        prefs(app).edit().putBoolean(KEY_OK, false).apply()
        val title = call.argument<String>("title").orEmpty()
        val body = call.argument<String>("body").orEmpty()
        val okLabel = call.argument<String>("okLabel").orEmpty()
        val deadline = call.argument<Number>("deadlineMs")?.toLong() ?: (System.currentTimeMillis() + WAKE_MS)
        val manager = app.getSystemService(NotificationManager::class.java)
        val open = PendingIntent.getActivity(
            app,
            0,
            Intent(app, MainActivity::class.java)
                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP)
                .putExtra(EXTRA_CRASH, true),
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
        )
        val ok = PendingIntent.getBroadcast(
            app,
            1,
            Intent(app, CrashAlertReceiver::class.java).setAction(CrashAlertReceiver.ACTION_OK),
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
        )
        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            ensureChannel(app, manager)
            Notification.Builder(app, NOTIFICATION_CHANNEL)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(app)
                .setPriority(Notification.PRIORITY_MAX)
                .setSound(RingtoneManager.getDefaultUri(RingtoneManager.TYPE_ALARM))
                .setVibrate(VIBRATION)
        }
        builder.setSmallIcon(R.drawable.ic_notification)
            .setContentTitle(title)
            .setContentText(body)
            .setStyle(Notification.BigTextStyle().bigText(body))
            .setCategory(Notification.CATEGORY_ALARM)
            .setOngoing(true)
            .setAutoCancel(false)
            .setOnlyAlertOnce(false)
            .setContentIntent(open)
            .setWhen(deadline)
            .setShowWhen(true)
            .setUsesChronometer(true)
            .addAction(Notification.Action.Builder(0, okLabel, ok).build())
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) builder.setChronometerCountDown(true)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) builder.setTimeoutAfter(WAKE_MS)
        if (canFullScreen(manager)) builder.setFullScreenIntent(open, true)
        manager.notify(NOTIFICATION_ID, builder.build())
        acquireWake(app)
    }

    private fun clear(app: Context) {
        app.getSystemService(NotificationManager::class.java).cancel(NOTIFICATION_ID)
        wakeLock?.takeIf { it.isHeld }?.release()
        wakeLock = null
    }

    @SuppressLint("WakelockTimeout")
    private fun acquireWake(app: Context) {
        if (app.checkSelfPermission(Manifest.permission.WAKE_LOCK) != PackageManager.PERMISSION_GRANTED) return
        wakeLock?.takeIf { it.isHeld }?.release()
        wakeLock = app.getSystemService(PowerManager::class.java)
            ?.newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "saddle:crash_alert")
            ?.also { it.acquire(WAKE_MS) }
    }

    private fun canFullScreen(manager: NotificationManager): Boolean =
        Build.VERSION.SDK_INT < Build.VERSION_CODES.UPSIDE_DOWN_CAKE || manager.canUseFullScreenIntent()

    @android.annotation.TargetApi(Build.VERSION_CODES.O)
    private fun ensureChannel(app: Context, manager: NotificationManager) {
        val sound = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_ALARM)
        val channel = NotificationChannel(
            NOTIFICATION_CHANNEL,
            app.getString(R.string.crash_alert_channel),
            NotificationManager.IMPORTANCE_HIGH,
        ).apply {
            setSound(
                sound,
                AudioAttributes.Builder()
                    .setUsage(AudioAttributes.USAGE_ALARM)
                    .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                    .build(),
            )
            enableVibration(true)
            vibrationPattern = VIBRATION
            lockscreenVisibility = Notification.VISIBILITY_PUBLIC
        }
        manager.createNotificationChannel(channel)
    }

    @SuppressLint("MissingPermission", "UnspecifiedRegisterReceiverFlag")
    private fun sendSms(app: Context, number: String, text: String, done: (String) -> Unit) {
        if (app.checkSelfPermission(Manifest.permission.SEND_SMS) != PackageManager.PERMISSION_GRANTED) {
            done("no_permission")
            return
        }
        val telephony = app.getSystemService(TelephonyManager::class.java)
        if (telephony == null || telephony.simState != TelephonyManager.SIM_STATE_READY) {
            done("no_sim")
            return
        }
        val sms = smsManager(app)
        if (sms == null) {
            done("failed")
            return
        }
        // finish() is the only way to reply: it is idempotent, so a failure after the
        // receiver is registered (or the timeout) cannot answer the channel twice.
        var finished = false
        var receiver: BroadcastReceiver? = null
        var timeout: Runnable? = null
        fun finish(result: String) {
            if (finished) return
            finished = true
            timeout?.let { main.removeCallbacks(it) }
            receiver?.let { runCatching { app.unregisterReceiver(it) } }
            done(result)
        }
        runCatching {
            val parts = sms.divideMessage(text)
            val action = "com.aayushpandey.saddle.CRASH_SMS_SENT.${smsCounter++}"
            var remaining = parts.size
            var code = "sent"
            val sentReceiver = object : BroadcastReceiver() {
                override fun onReceive(context: Context, intent: Intent) {
                    val outcome = when (resultCode) {
                        Activity.RESULT_OK -> "sent"
                        SmsManager.RESULT_ERROR_NO_SERVICE -> "no_service"
                        SmsManager.RESULT_ERROR_RADIO_OFF -> "radio_off"
                        else -> "failed"
                    }
                    if (outcome != "sent") code = outcome
                    remaining--
                    if (remaining <= 0) finish(code)
                }
            }
            receiver = sentReceiver
            val filter = IntentFilter(action)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                app.registerReceiver(sentReceiver, filter, Context.RECEIVER_NOT_EXPORTED)
            } else {
                app.registerReceiver(sentReceiver, filter)
            }
            val sent = PendingIntent.getBroadcast(
                app,
                smsCounter,
                Intent(action).setPackage(app.packageName),
                PendingIntent.FLAG_IMMUTABLE,
            )
            val timer = Runnable { finish("failed") }
            timeout = timer
            main.postDelayed(timer, SMS_TIMEOUT_MS)
            if (parts.size > 1) {
                sms.sendMultipartTextMessage(number, null, parts, ArrayList(parts.map { sent }), null)
            } else {
                sms.sendTextMessage(number, null, text, sent, null)
            }
        }.onFailure { finish("failed") }
    }

    @Suppress("DEPRECATION")
    private fun smsManager(app: Context): SmsManager? =
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            app.getSystemService(SmsManager::class.java)
        } else {
            SmsManager.getDefault()
        }

    private fun prefs(app: Context) = app.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
}
