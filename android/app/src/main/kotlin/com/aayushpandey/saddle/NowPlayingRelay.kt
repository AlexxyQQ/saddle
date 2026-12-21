package com.aayushpandey.saddle

import android.os.Handler
import android.os.Looper
import io.flutter.plugin.common.EventChannel

object NowPlayingRelay : EventChannel.StreamHandler {
    const val CHANNEL = "saddle/now_playing"

    private val main = Handler(Looper.getMainLooper())
    private var sink: EventChannel.EventSink? = null
    private var track: Map<String, Any?>? = null

    fun update(next: Map<String, Any?>?) = post {
        if (next == track) return@post
        track = next
        runCatching { sink?.success(next) }
    }

    fun detach() = post { sink = null }

    override fun onListen(arguments: Any?, events: EventChannel.EventSink) {
        sink = events
        events.success(track)
    }

    override fun onCancel(arguments: Any?) {
        sink = null
    }

    private fun post(action: () -> Unit) {
        if (Looper.myLooper() == Looper.getMainLooper()) action() else main.post(action)
    }
}
