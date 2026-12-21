package com.aayushpandey.saddle

import android.content.Context

/**
 * The native copy of the background-search state that Dart sends over
 * `saddle/vehicle_search`. The boot receiver and the foreground service read it
 * before any Dart code runs. The rider's setting itself lives in Dart preferences.
 */
class VehicleSearchPrefs(context: Context) {
    private val app = context.applicationContext
    private val prefs = app.getSharedPreferences(NAME, Context.MODE_PRIVATE)

    var persistent: Boolean
        get() = prefs.getBoolean(PERSISTENT, false)
        set(value) = prefs.edit().putBoolean(PERSISTENT, value).apply()

    var active: Boolean
        get() = prefs.getBoolean(ACTIVE, false)
        set(value) = prefs.edit().putBoolean(ACTIVE, value).apply()

    var connected: Boolean
        get() = prefs.getBoolean(CONNECTED, false)
        set(value) = prefs.edit().putBoolean(CONNECTED, value).apply()

    var stopRequested: Boolean
        get() = prefs.getBoolean(STOP_REQUESTED, false)
        set(value) = prefs.edit().putBoolean(STOP_REQUESTED, value).apply()

    val address: String? get() = prefs.getString(ADDRESS, null)?.takeIf { it.isNotBlank() }
    val searchingTitle: String get() = prefs.getString(SEARCHING, null) ?: app.getString(R.string.vehicle_search_searching)
    val connectedTitle: String get() = prefs.getString(CONNECTED_TITLE, null) ?: app.getString(R.string.vehicle_search_connected)
    val hint: String? get() = prefs.getString(HINT, null)
    val stopLabel: String get() = prefs.getString(STOP, null) ?: app.getString(R.string.vehicle_search_stop)

    fun update(arguments: Map<*, *>) {
        prefs.edit()
            .putBoolean(ACTIVE, arguments["active"] as? Boolean ?: false)
            .putBoolean(PERSISTENT, arguments["persistent"] as? Boolean ?: false)
            .putBoolean(CONNECTED, arguments["connected"] as? Boolean ?: false)
            .putString(ADDRESS, arguments["address"] as? String)
            .putString(SEARCHING, arguments["searching"] as? String)
            .putString(CONNECTED_TITLE, arguments["connectedTitle"] as? String)
            .putString(HINT, arguments["hint"] as? String)
            .putString(STOP, arguments["stop"] as? String)
            .apply()
    }

    /** After a reboot nothing is connected yet: resume searching if the rider left it on. */
    fun resumeAfterBoot(): Boolean {
        if (!persistent || address == null) return false
        prefs.edit().putBoolean(ACTIVE, true).putBoolean(CONNECTED, false).apply()
        return true
    }

    /** "Stop searching" from the notification: off until Dart confirms it. */
    fun stopFromNotification() {
        prefs.edit()
            .putBoolean(PERSISTENT, false)
            .putBoolean(ACTIVE, false)
            .putBoolean(STOP_REQUESTED, true)
            .apply()
    }

    private companion object {
        const val NAME = "saddle_vehicle_search"
        const val PERSISTENT = "persistent"
        const val ACTIVE = "active"
        const val CONNECTED = "connected"
        const val STOP_REQUESTED = "stopRequested"
        const val ADDRESS = "address"
        const val SEARCHING = "searchingTitle"
        const val CONNECTED_TITLE = "connectedTitle"
        const val HINT = "hint"
        const val STOP = "stopLabel"
    }
}
