package com.aayushpandey.saddle

import android.content.Context
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.engine.FlutterEngineCache
import io.flutter.embedding.engine.dart.DartExecutor

/**
 * One Flutter engine per process, owned by the application rather than the activity.
 *
 * The vehicle link (BLE protocol, reconnects, ride assist) runs in Dart. Keeping the
 * engine outside the activity lets [VehicleSessionService] keep that link alive after
 * the task is swiped away, and start it headless after a reboot; the activity attaches
 * to the same running engine when the rider opens the app.
 */
object SaddleEngine {
    private const val ID = "saddle"
    private var channels: PlatformChannels? = null

    @Synchronized
    fun obtain(context: Context): FlutterEngine {
        FlutterEngineCache.getInstance().get(ID)?.let { return it }
        val app = context.applicationContext
        val engine = FlutterEngine(app)
        channels = PlatformChannels(app, engine.dartExecutor.binaryMessenger).also { it.register() }
        engine.dartExecutor.executeDartEntrypoint(DartExecutor.DartEntrypoint.createDefault())
        FlutterEngineCache.getInstance().put(ID, engine)
        return engine
    }

    val running: FlutterEngine?
        get() = FlutterEngineCache.getInstance().get(ID)

    /** Forgets the engine; the caller (the activity delegate) destroys it. */
    @Synchronized
    fun release() {
        FlutterEngineCache.getInstance().remove(ID)
        VehicleSearchChannel.detach()
        NowPlayingRelay.detach()
        CallStateWatcher.release(PlatformChannels.CALL_STATE_HOLDER)
        CrashAlertChannel.stop()
        channels?.shutdown()
        channels = null
    }
}
