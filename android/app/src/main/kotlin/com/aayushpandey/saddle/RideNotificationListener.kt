package com.aayushpandey.saddle

import android.app.Notification
import android.app.Person
import android.content.ComponentName
import android.os.Build
import android.os.SystemClock
import android.provider.Telephony
import android.service.notification.NotificationListenerService
import android.service.notification.StatusBarNotification

class RideNotificationListener : NotificationListenerService() {
    private val turnIcons by lazy { MapsTurnIcons(applicationContext) }
    private var music: NowPlayingWatcher? = null
    private var cachedSms: Set<String>? = null
    private var cachedSmsAt = 0L

    override fun onListenerConnected() {
        val shade = activeShade()
        val sms = smsPackages()
        NotificationRelay.sync(
            shade.filter(::isMaps).associate { it.key to mapsEvent(it) },
            shade.filter(::isCall).associate { it.key to callEvent(it) },
            countMessages(shade, sms),
        )
        CallStateWatcher.hold(this, HOLDER)
        music?.stop()
        music = NowPlayingWatcher(this, ComponentName(this, RideNotificationListener::class.java)).also { it.start() }
    }

    override fun onListenerDisconnected() {
        CallStateWatcher.release(HOLDER)
        music?.stop()
        music = null
        NotificationRelay.sync(emptyMap(), emptyMap(), NotificationRelay.emptyCounts())
    }

    override fun onNotificationPosted(sbn: StatusBarNotification) {
        when {
            isMaps(sbn) -> NotificationRelay.mapsPosted(sbn.key, mapsEvent(sbn))
            isCall(sbn) -> NotificationRelay.callPosted(sbn.key, callEvent(sbn))
        }
        val sms = smsPackages()
        if (isTrackedMessage(sbn, sms)) {
            NotificationRelay.countsChanged(countMessages(activeShade(), sms))
            if (sbn.packageName in sms && isCountable(sbn)) {
                val sender = smsSender(sbn.notification)
                if (sender != null) {
                    NotificationRelay.smsPosted(sender)
                }
            }
        }
    }

    override fun onNotificationRemoved(sbn: StatusBarNotification) {
        val shade = activeShade()
        when {
            isMaps(sbn) -> NotificationRelay.mapsRemoved(sbn.key)
            isCall(sbn) -> {
                val left = shade.any { it.key != sbn.key && isCall(it) }
                NotificationRelay.callRemoved(sbn.key, left)
            }
        }
        val sms = smsPackages()
        if (isTrackedMessage(sbn, sms)) {
            val remaining = shade.filter { it.key != sbn.key }
            NotificationRelay.countsChanged(countMessages(remaining, sms))
        }
    }

    private fun activeShade(): List<StatusBarNotification> =
        runCatching { activeNotifications }.getOrNull().orEmpty().toList()

    private fun isMaps(sbn: StatusBarNotification) = sbn.packageName == MapsTurnIcons.MAPS_PACKAGE

    private fun isCall(sbn: StatusBarNotification) = sbn.notification.category == Notification.CATEGORY_CALL

    private fun isCountable(sbn: StatusBarNotification): Boolean {
        val flags = sbn.notification.flags
        return !isCall(sbn) &&
            (flags and Notification.FLAG_GROUP_SUMMARY) == 0 &&
            (flags and Notification.FLAG_ONGOING_EVENT) == 0
    }

    private fun isTrackedMessage(sbn: StatusBarNotification, sms: Set<String>): Boolean {
        val pkg = sbn.packageName
        return pkg in WHATSAPP_PACKAGES ||
            pkg in FACEBOOK_PACKAGES ||
            pkg in INSTAGRAM_PACKAGES ||
            pkg in sms
    }

    // The default SMS app rarely changes; avoid a binder call on every notification.
    private fun smsPackages(): Set<String> {
        val now = SystemClock.elapsedRealtime()
        cachedSms?.let { if (now - cachedSmsAt < SMS_CACHE_MS) return it }
        val defaultSms = runCatching { Telephony.Sms.getDefaultSmsPackage(this) }.getOrNull()
        return (if (defaultSms.isNullOrBlank()) SMS_PACKAGES else SMS_PACKAGES + defaultSms).also {
            cachedSms = it
            cachedSmsAt = now
        }
    }

    private fun countMessages(
        shade: List<StatusBarNotification>,
        sms: Set<String>,
    ): Map<String, Any?> {
        var whatsappMessages = 0
        var whatsappChats = 0
        var facebook = 0
        var instagram = 0
        var unreadSms = 0
        for (sbn in shade) {
            if (!isCountable(sbn)) continue
            when (sbn.packageName) {
                in WHATSAPP_PACKAGES -> {
                    whatsappChats += 1
                    whatsappMessages += notificationMessageCount(sbn.notification)
                }
                in FACEBOOK_PACKAGES -> facebook += 1
                in INSTAGRAM_PACKAGES -> instagram += 1
                in sms -> unreadSms += 1
            }
        }
        return mapOf(
            "type" to "counts",
            "whatsappMessages" to whatsappMessages,
            "whatsappChats" to whatsappChats,
            "facebook" to facebook,
            "instagram" to instagram,
            "unreadSms" to unreadSms,
        )
    }

    @Suppress("DEPRECATION")
    private fun notificationMessageCount(n: Notification): Int {
        val count = runCatching { n.extras.getParcelableArray(Notification.EXTRA_MESSAGES)?.size }
            .getOrNull()
        return if (count != null && count > 0) count else 1
    }

    private fun smsSender(n: Notification): String? =
        (text(n, Notification.EXTRA_CONVERSATION_TITLE) ?: text(n, Notification.EXTRA_TITLE))
            ?.trim()
            ?.takeIf { it.isNotEmpty() }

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
        const val SMS_CACHE_MS = 60_000L
        val WHATSAPP_PACKAGES = setOf("com.whatsapp", "com.whatsapp.w4b")
        val FACEBOOK_PACKAGES = setOf(
            "com.facebook.orca",
            "com.facebook.katana",
            "com.facebook.mlite",
        )
        val INSTAGRAM_PACKAGES = setOf("com.instagram.android")
        val SMS_PACKAGES = setOf(
            "com.google.android.apps.messaging",
            "com.samsung.android.messaging",
            "com.android.mms",
            "com.android.messaging",
            "com.oneplus.mms",
            "com.motorola.messaging",
            "com.htc.sense.mms",
            "com.lge.message",
            "com.asus.message",
            "com.coloros.mms",
            "com.vivo.message",
            "com.huawei.message",
            "com.sec.android.app.mms",
        )
    }
}
