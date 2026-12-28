package com.aayushpandey.saddle

import android.content.Context
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import android.os.Handler
import android.os.HandlerThread
import kotlin.math.max
import kotlin.math.sqrt

/**
 * Samples the accelerometer at about 100 Hz on its own thread and reports only two
 * things to Dart: a short burst whose peak passes [CANDIDATE_G] (an "impact"), and once
 * a second how much the total acceleration varied (a "motion" reading). Raw samples never
 * cross the channel.
 */
class CrashSensor(context: Context, private val emit: (Map<String, Any>) -> Unit) : SensorEventListener {
    private val manager = context.getSystemService(SensorManager::class.java)
    private val sensor = manager?.getDefaultSensor(Sensor.TYPE_ACCELEROMETER)
    private val lock = Any()
    private var thread: HandlerThread? = null
    private var windowStart = 0L
    private var count = 0
    private var sum = 0.0
    private var sumSquares = 0.0
    private var burstStart = 0L
    private var burstPeak = 0.0
    private var lastImpactAt = 0L

    fun start(): Boolean {
        val accelerometer = sensor ?: return false
        val worker = synchronized(lock) {
            if (thread != null) return true
            resetWindow()
            burstStart = 0L
            burstPeak = 0.0
            HandlerThread("saddle-crash-sensor").also {
                it.start()
                thread = it
            }
        }
        val registered = manager?.registerListener(
            this,
            accelerometer,
            SAMPLE_PERIOD_US,
            Handler(worker.looper),
        ) ?: false
        if (!registered) stop()
        return registered
    }

    fun stop() {
        manager?.unregisterListener(this)
        val worker = synchronized(lock) {
            val active = thread
            thread = null
            resetWindow()
            burstStart = 0L
            burstPeak = 0.0
            active
        }
        worker?.quitSafely()
    }

    override fun onSensorChanged(event: SensorEvent) {
        val g = sqrt(
            (event.values[0] * event.values[0] + event.values[1] * event.values[1] +
                event.values[2] * event.values[2]).toDouble(),
        ) / SensorManager.GRAVITY_EARTH
        val now = System.currentTimeMillis()
        var motion: Map<String, Any>? = null
        var impact: Map<String, Any>? = null
        synchronized(lock) {
            if (thread == null) return
            count++
            sum += g
            sumSquares += g * g
            if (now - windowStart >= MOTION_MS) {
                val mean = sum / count
                motion = mapOf(
                    "type" to "motion",
                    "atMs" to now,
                    "deviationG" to sqrt(max(0.0, sumSquares / count - mean * mean)),
                )
                resetWindow(now)
            }
            if (g >= CANDIDATE_G) {
                if (burstStart == 0L) {
                    burstStart = now
                    burstPeak = g
                } else {
                    burstPeak = max(burstPeak, g)
                }
            }
            if (burstStart != 0L && now - burstStart >= BURST_MS) {
                if (now - lastImpactAt >= MIN_GAP_MS) {
                    impact = mapOf("type" to "impact", "atMs" to burstStart, "peakG" to burstPeak)
                    lastImpactAt = now
                }
                burstStart = 0L
                burstPeak = 0.0
            }
        }
        motion?.let(emit)
        impact?.let(emit)
    }

    override fun onAccuracyChanged(sensor: Sensor?, accuracy: Int) = Unit

    private fun resetWindow(now: Long = System.currentTimeMillis()) {
        windowStart = now
        count = 0
        sum = 0.0
        sumSquares = 0.0
    }

    companion object {
        const val SAMPLE_PERIOD_US = 10_000
        const val CANDIDATE_G = 3.0
        const val BURST_MS = 300L
        const val MIN_GAP_MS = 1_000L
        const val MOTION_MS = 1_000L
    }
}
