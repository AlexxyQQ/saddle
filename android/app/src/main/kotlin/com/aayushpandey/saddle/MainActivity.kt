package com.aayushpandey.saddle

import android.content.Context
import android.content.Intent
import android.os.Build
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine

/**
 * Hosts the process-wide [SaddleEngine]. While background search is on the engine
 * outlives the activity, so the vehicle link keeps running after the task is swiped
 * away; with it off, the engine is destroyed with the activity as before.
 */
class MainActivity : FlutterActivity() {
    override fun provideFlutterEngine(context: Context): FlutterEngine = SaddleEngine.obtain(context)

    override fun shouldDestroyEngineWithHost(): Boolean =
        !isChangingConfigurations && !VehicleSearchPrefs(this).persistent

    override fun onCreate(savedInstanceState: android.os.Bundle?) {
        super.onCreate(savedInstanceState)
        showOverLockScreen(intent)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        showOverLockScreen(intent)
    }

    override fun onStop() {
        showOverLockScreen(null)
        super.onStop()
    }

    private fun showOverLockScreen(source: Intent?) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O_MR1) return
        val crash = source?.getBooleanExtra(CrashAlertChannel.EXTRA_CRASH, false) == true
        setShowWhenLocked(crash)
        setTurnScreenOn(crash)
    }

    override fun onResume() {
        super.onResume()
        // Starts the call state watcher once the phone permission was just granted.
        CallStateWatcher.refresh()
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        if (shouldDestroyEngineWithHost()) {
            stopService(Intent(this, VehicleSessionService::class.java))
            NotificationRelay.detach()
            SaddleEngine.release()
        }
        super.cleanUpFlutterEngine(flutterEngine)
    }
}
