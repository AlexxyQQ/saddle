package com.aayushpandey.saddle

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

/** "I am OK" on the crash notification. Not exported: only our PendingIntent reaches it. */
class CrashAlertReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action == ACTION_OK) CrashAlertChannel.okPressed(context)
    }

    companion object {
        const val ACTION_OK = "com.aayushpandey.saddle.CRASH_ALERT_OK"
    }
}
