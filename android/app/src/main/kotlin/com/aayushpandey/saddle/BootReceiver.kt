package com.aayushpandey.saddle

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

/**
 * Resumes background search after a reboot or an app update, so the paired vehicle
 * connects without the rider opening Saddle first. Both broadcasts are exempt from
 * Android's background foreground-service start limits.
 */
class BootReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action != Intent.ACTION_BOOT_COMPLETED &&
            intent.action != Intent.ACTION_MY_PACKAGE_REPLACED
        ) {
            return
        }
        if (VehicleSearchPrefs(context).resumeAfterBoot()) VehicleSessionService.sync(context)
    }
}
