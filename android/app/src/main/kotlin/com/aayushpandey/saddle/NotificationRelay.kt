package com.aayushpandey.saddle

import android.os.Handler
import android.os.Looper
import io.flutter.plugin.common.EventChannel

object NotificationRelay : EventChannel.StreamHandler {
    const val CHANNEL = "saddle/notifications"

    private val main = Handler(Looper.getMainLooper())
    private var sink: EventChannel.EventSink? = null
    private val maps = LinkedHashMap<String, Map<String, Any?>>()
    private val calls = LinkedHashMap<String, Map<String, Any?>>()
    private var phone: Map<String, Any?>? = null

    fun mapsPosted(key: String, event: Map<String, Any?>) = post {
        maps[key] = event
        emit(event)
    }

    fun mapsRemoved(key: String) = post {
        if (maps.remove(key) != null) emit(mapOf("type" to "mapsRemoved", "key" to key))
    }

    fun callPosted(key: String, event: Map<String, Any?>) = post {
        calls[key] = event
        emit(event)
    }

    fun callRemoved(key: String, callsLeft: Boolean) = post {
        calls.remove(key)
        emit(mapOf("type" to "callRemoved", "key" to key, "callsLeft" to (callsLeft || calls.isNotEmpty())))
    }

    fun phoneState(state: String, number: String?, name: String?, outgoing: Boolean) = post {
        val event = mapOf(
            "type" to "phone",
            "state" to state,
            "number" to number,
            "name" to name,
            "outgoing" to outgoing,
        )
        phone = if (state == "idle") null else event
        emit(event)
    }

    fun sync(mapsNow: Map<String, Map<String, Any?>>, callsNow: Map<String, Map<String, Any?>>) = post {
        maps.clear()
        maps.putAll(mapsNow)
        calls.clear()
        calls.putAll(callsNow)
        emit(snapshot())
    }

    fun detach() = post { sink = null }

    override fun onListen(arguments: Any?, events: EventChannel.EventSink) {
        sink = events
        events.success(snapshot())
    }

    override fun onCancel(arguments: Any?) {
        sink = null
    }

    private fun snapshot(): Map<String, Any?> = mapOf(
        "type" to "snapshot",
        "maps" to maps.values.toList(),
        "calls" to calls.values.toList(),
        "phone" to phone,
    )

    private fun emit(event: Map<String, Any?>) {
        runCatching { sink?.success(event) }
    }

    private fun post(action: () -> Unit) {
        if (Looper.myLooper() == Looper.getMainLooper()) action() else main.post(action)
    }
}
