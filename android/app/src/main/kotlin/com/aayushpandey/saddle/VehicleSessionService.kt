package com.aayushpandey.saddle

import android.Manifest
import android.annotation.SuppressLint
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.bluetooth.BluetoothAdapter
import android.bluetooth.BluetoothManager
import android.bluetooth.le.ScanCallback
import android.bluetooth.le.ScanFilter
import android.bluetooth.le.ScanResult
import android.bluetooth.le.ScanSettings
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.pm.PackageManager
import android.content.pm.ServiceInfo
import android.os.Build
import android.os.IBinder
import android.util.Log

/**
 * Keeps the process, and with it the Dart vehicle link, alive while Saddle looks for
 * or talks to the paired vehicle.
 *
 * Persistent mode (background search on) survives the task being swiped away and is
 * restarted after a reboot by [BootReceiver]. While searching it runs a low-power BLE
 * scan filtered to the paired address (offloaded to the controller on most phones);
 * a hit tells Dart to dial straight away instead of waiting out its retry backoff.
 * The display stops advertising once connected, so the scan only runs while searching.
 *
 * Without persistent mode the service only covers a session the rider started in the
 * app, and stops with the task as before.
 */
class VehicleSessionService : Service() {
    private var scanning: String? = null

    private val callback = object : ScanCallback() {
        override fun onScanResult(callbackType: Int, result: ScanResult) = VehicleSearchChannel.nearby()

        override fun onBatchScanResults(results: MutableList<ScanResult>) {
            if (results.isNotEmpty()) VehicleSearchChannel.nearby()
        }

        override fun onScanFailed(errorCode: Int) {
            Log.w(TAG, "Vehicle scan failed: $errorCode")
            scanning = null
        }
    }

    private val adapterState = object : BroadcastReceiver() {
        override fun onReceive(context: Context, intent: Intent) {
            when (intent.getIntExtra(BluetoothAdapter.EXTRA_STATE, BluetoothAdapter.ERROR)) {
                BluetoothAdapter.STATE_OFF -> scanning = null
                BluetoothAdapter.STATE_ON -> {
                    scanning = null
                    val prefs = VehicleSearchPrefs(context)
                    if (prefs.active && !prefs.connected) startScan(prefs.address)
                }
            }
        }
    }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onCreate() {
        super.onCreate()
        val filter = IntentFilter(BluetoothAdapter.ACTION_STATE_CHANGED)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            registerReceiver(adapterState, filter, Context.RECEIVER_NOT_EXPORTED)
        } else {
            registerReceiver(adapterState, filter)
        }
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        val prefs = VehicleSearchPrefs(this)
        if (!enterForeground(prefs)) {
            stopSelf(startId)
            return START_NOT_STICKY
        }
        if (!prefs.active) {
            stopScan()
            stopSelf(startId)
            return START_NOT_STICKY
        }
        SaddleEngine.obtain(this)
        if (prefs.connected) stopScan() else startScan(prefs.address)
        return if (prefs.persistent) START_STICKY else START_NOT_STICKY
    }

    override fun onTaskRemoved(rootIntent: Intent?) {
        if (!VehicleSearchPrefs(this).persistent) stopSelf()
        super.onTaskRemoved(rootIntent)
    }

    override fun onDestroy() {
        runCatching { unregisterReceiver(adapterState) }
        stopScan()
        super.onDestroy()
    }

    /**
     * Adds the location type when location is granted so ride recording keeps GPS with
     * the screen off. Android refuses it when started from the background (boot), so
     * fall back to a Bluetooth-only session.
     */
    private fun startSession(notification: Notification) {
        val device = ServiceInfo.FOREGROUND_SERVICE_TYPE_CONNECTED_DEVICE
        if (hasLocation()) {
            try {
                startForeground(NOTIFICATION_ID, notification, device or ServiceInfo.FOREGROUND_SERVICE_TYPE_LOCATION)
                return
            } catch (error: RuntimeException) {
                Log.w(TAG, "Location session type unavailable", error)
            }
        }
        startForeground(NOTIFICATION_ID, notification, device)
    }

    private fun hasLocation(): Boolean = listOf(
        Manifest.permission.ACCESS_FINE_LOCATION,
        Manifest.permission.ACCESS_COARSE_LOCATION,
    ).any { checkSelfPermission(it) == PackageManager.PERMISSION_GRANTED }

    private fun enterForeground(prefs: VehicleSearchPrefs): Boolean {
        val notification = notification(prefs)
        return try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                startSession(notification)
            } else {
                startForeground(NOTIFICATION_ID, notification)
            }
            true
        } catch (error: RuntimeException) {
            Log.w(TAG, "Foreground service unavailable", error)
            false
        }
    }

    private fun notification(prefs: VehicleSearchPrefs): Notification {
        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            getSystemService(NotificationManager::class.java).createNotificationChannel(
                NotificationChannel(CHANNEL, getString(R.string.vehicle_search_channel), NotificationManager.IMPORTANCE_LOW)
                    .apply { setShowBadge(false) },
            )
            Notification.Builder(this, CHANNEL)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(this)
        }
        builder.setSmallIcon(R.drawable.ic_notification)
            .setContentTitle(if (prefs.connected) prefs.connectedTitle else prefs.searchingTitle)
            .setOngoing(true)
            .setOnlyAlertOnce(true)
            .setShowWhen(false)
            .setCategory(Notification.CATEGORY_SERVICE)
        prefs.hint?.takeIf { it.isNotBlank() }?.let(builder::setContentText)
        packageManager.getLaunchIntentForPackage(packageName)?.let { launch ->
            builder.setContentIntent(PendingIntent.getActivity(this, 0, launch, PendingIntent.FLAG_IMMUTABLE))
        }
        if (prefs.persistent) {
            val stop = PendingIntent.getBroadcast(
                this,
                0,
                Intent(this, VehicleSearchReceiver::class.java).setAction(VehicleSearchReceiver.ACTION_STOP),
                PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
            )
            @Suppress("DEPRECATION")
            builder.addAction(0, prefs.stopLabel, stop)
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            builder.setForegroundServiceBehavior(Notification.FOREGROUND_SERVICE_IMMEDIATE)
        }
        return builder.build()
    }

    @SuppressLint("MissingPermission")
    private fun startScan(address: String?) {
        if (address == null || !BluetoothAdapter.checkBluetoothAddress(address)) return stopScan()
        if (scanning == address) return
        stopScan()
        if (!canScan(this)) return
        val scanner = getSystemService(BluetoothManager::class.java)?.adapter?.bluetoothLeScanner ?: return
        runCatching {
            scanner.startScan(
                listOf(ScanFilter.Builder().setDeviceAddress(address).build()),
                ScanSettings.Builder().setScanMode(ScanSettings.SCAN_MODE_LOW_POWER).build(),
                callback,
            )
            scanning = address
        }.onFailure { Log.w(TAG, "Vehicle scan not started", it) }
    }

    @SuppressLint("MissingPermission")
    private fun stopScan() {
        if (scanning == null) return
        scanning = null
        runCatching {
            getSystemService(BluetoothManager::class.java)?.adapter?.bluetoothLeScanner?.stopScan(callback)
        }.onFailure { Log.d(TAG, "Vehicle scan not stopped: $it") }
    }

    companion object {
        private const val TAG = "VehicleSession"
        private const val CHANNEL = "vehicle_connection"
        private const val NOTIFICATION_ID = 8104

        /** Starts, refreshes or stops the service to match [VehicleSearchPrefs]. */
        fun sync(context: Context): Boolean {
            val intent = Intent(context, VehicleSessionService::class.java)
            if (!VehicleSearchPrefs(context).active) {
                context.stopService(intent)
                return true
            }
            if (!canConnect(context)) return false
            return try {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                    context.startForegroundService(intent)
                } else {
                    context.startService(intent)
                }
                true
            } catch (error: RuntimeException) {
                Log.w(TAG, "Vehicle service not started", error)
                false
            }
        }

        private fun canConnect(context: Context) =
            Build.VERSION.SDK_INT < Build.VERSION_CODES.S || granted(context, Manifest.permission.BLUETOOTH_CONNECT)

        private fun canScan(context: Context) = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            granted(context, Manifest.permission.BLUETOOTH_SCAN)
        } else {
            granted(context, Manifest.permission.ACCESS_FINE_LOCATION)
        }

        private fun granted(context: Context, permission: String) =
            context.checkSelfPermission(permission) == PackageManager.PERMISSION_GRANTED
    }
}
