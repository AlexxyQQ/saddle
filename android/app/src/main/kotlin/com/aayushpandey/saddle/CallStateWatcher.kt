package com.aayushpandey.saddle

import android.Manifest
import android.content.Context
import android.content.pm.PackageManager
import android.net.Uri
import android.provider.ContactsContract
import android.telephony.PhoneStateListener
import android.telephony.TelephonyManager
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors

/**
 * Relays the phone's call state as `phone` events (see [NotificationRelay.phoneState]):
 * the state, the other party's number (Android only passes it with `READ_CALL_LOG`),
 * its contact name (looked up with `READ_CONTACTS`) and whether the phone placed
 * the call. An outgoing call is one that goes off hook straight from idle.
 *
 * Shared by the app (while its Flutter engine runs) and the notification listener
 * (while notification access is on), so the cluster names callers without
 * notification access too. Call [hold], [release] and [refresh] on the main thread.
 */
@Suppress("DEPRECATION")
object CallStateWatcher {
    private val holders = mutableSetOf<String>()
    private val lookups: ExecutorService = Executors.newSingleThreadExecutor()
    private var context: Context? = null
    private var telephony: TelephonyManager? = null
    private var listener: PhoneStateListener? = null
    private var last: Int? = null
    private var outgoing = false

    fun hold(context: Context, holder: String) {
        holders += holder
        this.context = context.applicationContext
        refresh()
    }

    fun release(holder: String) {
        holders -= holder
        if (holders.isEmpty()) stop()
    }

    /** Starts listening once `READ_PHONE_STATE` is granted, e.g. back from a permission prompt. */
    fun refresh() {
        val context = context ?: return
        if (listener != null || holders.isEmpty() || !granted(context, Manifest.permission.READ_PHONE_STATE)) {
            return
        }
        val manager = context.getSystemService(TelephonyManager::class.java) ?: return
        val next = object : PhoneStateListener() {
            @Deprecated("Deprecated in Java")
            override fun onCallStateChanged(state: Int, phoneNumber: String?) =
                changed(context, state, phoneNumber?.takeIf { it.isNotBlank() })
        }
        last = null
        outgoing = false
        if (runCatching { manager.listen(next, PhoneStateListener.LISTEN_CALL_STATE) }.isSuccess) {
            telephony = manager
            listener = next
        }
    }

    private fun stop() {
        listener?.let { current -> runCatching { telephony?.listen(current, PhoneStateListener.LISTEN_NONE) } }
        listener = null
        telephony = null
        last = null
        outgoing = false
    }

    private fun changed(context: Context, state: Int, number: String?) {
        val previous = last
        last = state
        outgoing = when (state) {
            // The first callback only reports the current state: a call already
            // in progress has an unknown direction.
            TelephonyManager.CALL_STATE_OFFHOOK ->
                if (previous == TelephonyManager.CALL_STATE_OFFHOOK) outgoing
                else previous == TelephonyManager.CALL_STATE_IDLE
            else -> false
        }
        val name = when (state) {
            TelephonyManager.CALL_STATE_RINGING -> "ringing"
            TelephonyManager.CALL_STATE_OFFHOOK -> "offhook"
            else -> "idle"
        }
        val placed = outgoing
        // Contact lookups run off the main thread, one at a time, so the events
        // still reach Flutter in the order the phone reported them.
        runCatching {
            lookups.execute {
                val contact = if (number != null && state != TelephonyManager.CALL_STATE_IDLE) {
                    contactName(context, number)
                } else {
                    null
                }
                NotificationRelay.phoneState(name, number, contact, placed)
            }
        }.onFailure { NotificationRelay.phoneState(name, number, null, placed) }
    }

    private fun contactName(context: Context, number: String): String? {
        if (!granted(context, Manifest.permission.READ_CONTACTS)) return null
        val uri = Uri.withAppendedPath(ContactsContract.PhoneLookup.CONTENT_FILTER_URI, Uri.encode(number))
        return runCatching {
            context.contentResolver.query(
                uri,
                arrayOf(ContactsContract.PhoneLookup.DISPLAY_NAME),
                null,
                null,
                null,
            )?.use { cursor -> if (cursor.moveToFirst()) cursor.getString(0) else null }
        }.getOrNull()?.takeIf { it.isNotBlank() }
    }

    private fun granted(context: Context, permission: String) =
        context.checkSelfPermission(permission) == PackageManager.PERMISSION_GRANTED
}
