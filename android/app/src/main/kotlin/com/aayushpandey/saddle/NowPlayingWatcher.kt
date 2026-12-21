package com.aayushpandey.saddle

import android.content.ComponentName
import android.content.Context
import android.media.MediaMetadata
import android.media.session.MediaController
import android.media.session.MediaSessionManager
import android.media.session.PlaybackState
import android.os.Handler
import android.os.Looper

/**
 * Follows the active media session of any player (Spotify, YouTube Music, ...) and relays
 * its title, artist and whether it is playing. Reading other apps' sessions needs the
 * notification listener grant, so [RideNotificationListener] owns this watcher.
 */
class NowPlayingWatcher(context: Context, private val listener: ComponentName) {
    private val main = Handler(Looper.getMainLooper())
    private val sessions = context.getSystemService(MediaSessionManager::class.java)
    private var current: MediaController? = null

    private val callback = object : MediaController.Callback() {
        override fun onMetadataChanged(metadata: MediaMetadata?) = refresh()
        override fun onPlaybackStateChanged(state: PlaybackState?) = refresh()
        override fun onSessionDestroyed() = refresh()
    }

    private val sessionsChanged = MediaSessionManager.OnActiveSessionsChangedListener { pick(it.orEmpty()) }

    fun start() {
        runCatching {
            sessions?.addOnActiveSessionsChangedListener(sessionsChanged, listener, main)
        }
        refresh()
    }

    fun stop() {
        runCatching { sessions?.removeOnActiveSessionsChangedListener(sessionsChanged) }
        current?.unregisterCallback(callback)
        current = null
        NowPlayingRelay.update(null)
    }

    private fun refresh() = pick(runCatching { sessions?.getActiveSessions(listener) }.getOrNull().orEmpty())

    /** A playing session wins over a paused one, so a paused podcast never hides the song. */
    private fun pick(list: List<MediaController>) {
        val next = list.firstOrNull { playing(it.playbackState) } ?: list.firstOrNull()
        if (next?.sessionToken != current?.sessionToken) {
            current?.unregisterCallback(callback)
            current = next
            next?.registerCallback(callback, main)
        }
        report()
    }

    private fun report() {
        val controller = current
        val meta = controller?.metadata
        val title = meta?.getString(MediaMetadata.METADATA_KEY_TITLE)
            ?: meta?.getString(MediaMetadata.METADATA_KEY_DISPLAY_TITLE)
        if (controller == null || meta == null || title.isNullOrBlank()) {
            NowPlayingRelay.update(null)
            return
        }
        val artist = meta.getString(MediaMetadata.METADATA_KEY_ARTIST)
            ?: meta.getString(MediaMetadata.METADATA_KEY_ALBUM_ARTIST)
            ?: meta.getString(MediaMetadata.METADATA_KEY_DISPLAY_SUBTITLE)
        NowPlayingRelay.update(
            mapOf(
                "title" to title,
                "artist" to artist.orEmpty(),
                "playing" to playing(controller.playbackState),
            ),
        )
    }

    /** Buffering and skipping count as playing, so a track change doesn't flash the line back. */
    private fun playing(state: PlaybackState?) = when (state?.state) {
        PlaybackState.STATE_PLAYING,
        PlaybackState.STATE_BUFFERING,
        PlaybackState.STATE_CONNECTING,
        PlaybackState.STATE_FAST_FORWARDING,
        PlaybackState.STATE_REWINDING,
        PlaybackState.STATE_SKIPPING_TO_NEXT,
        PlaybackState.STATE_SKIPPING_TO_PREVIOUS,
        PlaybackState.STATE_SKIPPING_TO_QUEUE_ITEM -> true
        else -> false
    }
}
