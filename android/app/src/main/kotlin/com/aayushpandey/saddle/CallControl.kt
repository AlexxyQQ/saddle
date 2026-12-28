package com.aayushpandey.saddle

import android.Manifest
import android.annotation.SuppressLint
import android.content.Context
import android.os.Build
import android.provider.CallLog
import android.telecom.TelecomManager
import android.telephony.SmsManager

class CallControl(private val context: Context) {
    private val telecom get() = context.getSystemService(TelecomManager::class.java)

    @SuppressLint("MissingPermission")
    @Suppress("DEPRECATION")
    fun accept(): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return false
        val manager = telecom ?: return false
        manager.acceptRingingCall()
        return true
    }

    @SuppressLint("MissingPermission")
    @Suppress("DEPRECATION")
    fun end(): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.P) return false
        return telecom?.endCall() == true
    }

    fun sendSms(number: String, text: String): Boolean {
        val sms = smsManager() ?: return false
        val parts = sms.divideMessage(text)
        if (parts.size > 1) {
            sms.sendMultipartTextMessage(number, null, parts, null, null)
        } else {
            sms.sendTextMessage(number, null, text, null, null)
        }
        return true
    }

    fun lastCallNumber(withinMs: Long): String? {
        val since = System.currentTimeMillis() - withinMs
        return context.contentResolver.query(
            CallLog.Calls.CONTENT_URI,
            arrayOf(CallLog.Calls.NUMBER),
            "${CallLog.Calls.DATE} >= ?",
            arrayOf(since.toString()),
            "${CallLog.Calls.DATE} DESC",
        )?.use { cursor ->
            if (cursor.moveToFirst()) cursor.getString(0)?.takeIf { it.isNotBlank() } else null
        }
    }

    @Suppress("DEPRECATION")
    private fun smsManager(): SmsManager? =
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            context.getSystemService(SmsManager::class.java)
        } else {
            SmsManager.getDefault()
        }

    companion object {
        const val ANSWER = Manifest.permission.ANSWER_PHONE_CALLS
        const val SMS = Manifest.permission.SEND_SMS
        const val CALL_LOG = Manifest.permission.READ_CALL_LOG
    }
}
