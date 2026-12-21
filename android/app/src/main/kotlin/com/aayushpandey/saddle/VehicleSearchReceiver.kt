package com.aayushpandey.saddle

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

/** "Stop searching" on the vehicle notification. Not exported: only our PendingIntent reaches it. */
class VehicleSearchReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action != ACTION_STOP) return
        VehicleSearchPrefs(context).stopFromNotification()
        VehicleSessionService.sync(context)
        VehicleSearchChannel.stopRequested()
    }

    companion object {
        const val ACTION_STOP = "com.aayushpandey.saddle.STOP_VEHICLE_SEARCH"
    }
}
