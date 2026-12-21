package com.aayushpandey.saddle

import android.app.Notification
import android.app.Person
import android.content.ComponentName
import android.os.Build
import android.service.notification.NotificationListenerService
import android.service.notification.StatusBarNotification

class RideNotificationListener : NotificationListenerService() {
    private val turnIcons by lazy { MapsTurnIcons(applicationContext) }
    private var music: NowPlayingWatcher? = null

    override fun onListenerConnected() {
        val shade = runCatching { activeNotifications }.getOrNull().orEmpty()
        NotificationRelay.sync(
            shade.filter(::isMaps).associate { it.key to mapsEvent(it) },
            shade.filter(::isCall).associate { it.key to callEvent(it) },
        )
        CallStateWatcher.hold(this, HOLDER)
        music?.stop()
        music = NowPlayingWatcher(this, ComponentName(this, RideNotificationListener::class.java)).also { it.start() }
    }

    override fun onListenerDisconnected() {
        CallStateWatcher.release(HOLDER)
        music?.stop()
        music = null
        NotificationRelay.sync(emptyMap(), emptyMap())
    }

    override fun onNotificationPosted(sbn: StatusBarNotification) {
        when {
            isMaps(sbn) -> NotificationRelay.mapsPosted(sbn.key, mapsEvent(sbn))
            isCall(sbn) -> NotificationRelay.callPosted(sbn.key, callEvent(sbn))
        }
    }

    override fun onNotificationRemoved(sbn: StatusBarNotification) {
        when {
            isMaps(sbn) -> NotificationRelay.mapsRemoved(sbn.key)
            isCall(sbn) -> {
                val left = runCatching { activeNotifications }.getOrNull().orEmpty()
                    .any { it.key != sbn.key && isCall(it) }
                NotificationRelay.callRemoved(sbn.key, left)
            }
        }
    }

    private fun isMaps(sbn: StatusBarNotification) = sbn.packageName == MapsTurnIcons.MAPS_PACKAGE

    private fun isCall(sbn: StatusBarNotification) = sbn.notification.category == Notification.CATEGORY_CALL

    private fun mapsEvent(sbn: StatusBarNotification): Map<String, Any?> {
        val n = sbn.notification
        val turn = runCatching { turnIcons.classify(n.getLargeIcon(), n.smallIcon) }.getOrNull()
        return mapOf(
            "type" to "maps",
            "key" to sbn.key,
            "title" to text(n, Notification.EXTRA_TITLE),
            "text" to text(n, Notification.EXTRA_TEXT),
            "subText" to text(n, Notification.EXTRA_SUB_TEXT),
            "maneuverIcon" to turn?.name,
        )
    }

    private fun callEvent(sbn: StatusBarNotification): Map<String, Any?> {
        val n = sbn.notification
        return mapOf(
            "type" to "call",
            "key" to sbn.key,
            "title" to text(n, Notification.EXTRA_TITLE),
            "text" to text(n, Notification.EXTRA_TEXT),
            "person" to callPerson(n),
            "callType" to n.extras.getInt(EXTRA_CALL_TYPE, -1),
            "fullScreen" to (n.fullScreenIntent != null),
            "flags" to n.flags,
        )
    }

    private fun callPerson(n: Notification): String? {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S) return null
        @Suppress("DEPRECATION")
        return runCatching { n.extras.getParcelable<Person>(Notification.EXTRA_CALL_PERSON)?.name?.toString() }
            .getOrNull()
    }

    private fun text(n: Notification, key: String): String? = n.extras.getCharSequence(key)?.toString()

    private companion object {
        const val EXTRA_CALL_TYPE = "android.callType"
        const val HOLDER = "notificationListener"
    }
}
