package com.aayushpandey.saddle

import kotlin.math.abs
import kotlin.math.ceil
import kotlin.math.floor
import kotlin.math.max
import kotlin.math.sqrt

object ManeuverIcon {
    const val GRID = 24
    const val MIN_SCORE = 0.85f

    class Template(val name: String, val grid: FloatArray)

    data class Match(val name: String, val score: Float)

    fun grid(argb: IntArray, width: Int, height: Int): FloatArray? {
        if (width <= 0 || height <= 0 || argb.size < width * height) return null
        val bg = argb[0]
        val transparent = (bg ushr 24) < 128
        val ink = FloatArray(width * height) { i ->
            val p = argb[i]
            if (transparent) (p ushr 24) / 255f
            else max(max(abs(ch(p, 16) - ch(bg, 16)), abs(ch(p, 8) - ch(bg, 8))), abs(ch(p, 0) - ch(bg, 0))) / 255f
        }
        var x0 = width
        var y0 = height
        var x1 = -1
        var y1 = -1
        for (y in 0 until height) for (x in 0 until width) {
            if (ink[y * width + x] > 0.2f) {
                if (x < x0) x0 = x
                if (x > x1) x1 = x
                if (y < y0) y0 = y
                if (y > y1) y1 = y
            }
        }
        if (x1 < 0) return null
        val side = max(x1 - x0 + 1, y1 - y0 + 1).toFloat()
        val sx = (x0 + x1 + 1) / 2f - side / 2
        val sy = (y0 + y1 + 1) / 2f - side / 2
        val cell = side / GRID
        val out = FloatArray(GRID * GRID)
        for (gy in 0 until GRID) for (gx in 0 until GRID) {
            val ax = floor(sx + gx * cell).toInt()
            val bx = ceil(sx + (gx + 1) * cell).toInt()
            val ay = floor(sy + gy * cell).toInt()
            val by = ceil(sy + (gy + 1) * cell).toInt()
            var sum = 0f
            for (y in ay until by) for (x in ax until bx) {
                if (x in 0 until width && y in 0 until height) sum += ink[y * width + x]
            }
            out[gy * GRID + gx] = sum / max(1, (bx - ax) * (by - ay))
        }
        return out
    }

    fun similarity(a: FloatArray, b: FloatArray): Float {
        var dot = 0f
        var na = 0f
        var nb = 0f
        for (i in a.indices) {
            dot += a[i] * b[i]
            na += a[i] * a[i]
            nb += b[i] * b[i]
        }
        return if (na == 0f || nb == 0f) 0f else dot / sqrt(na * nb)
    }

    fun match(icon: FloatArray, templates: List<Template>): Match? =
        templates.map { Match(it.name, similarity(icon, it.grid)) }
            .maxByOrNull { it.score }
            ?.takeIf { it.score >= MIN_SCORE }

    private val SIDES = listOf("left", "right")

    val MAPS_DRAWABLES: List<String> = buildList {
        addAll(
            listOf(
                "depart", "destination", "destination_left", "destination_right", "destination_straight",
                "fork_left", "fork_right", "keep_left", "keep_right", "merge", "merge_left", "merge_right",
                "name_change", "straight", "u_turn_left", "u_turn_right",
                "roundabout_enter_ccw", "roundabout_enter_cw", "roundabout_exit_ccw", "roundabout_exit_cw",
            ),
        )
        for (kind in listOf("normal", "sharp", "slight")) SIDES.forEach { add("turn_${kind}_$it") }
        for (ramp in listOf("on_ramp", "off_ramp")) for (kind in listOf("keep", "normal", "sharp", "slight", "u_turn")) {
            SIDES.forEach { add("${ramp}_${kind}_$it") }
        }
        for (dir in listOf("ccw", "cw")) {
            add("roundabout_enter_and_exit_$dir")
            add("roundabout_enter_and_exit_${dir}_straight")
            add("roundabout_enter_and_exit_${dir}_u_turn")
            for (kind in listOf("normal", "sharp", "slight")) SIDES.forEach { add("roundabout_enter_and_exit_${dir}_${kind}_$it") }
        }
    }.map { "maneuver_$it" }

    private val SUFFIX = Regex("""(_(\d+(dp|px)?|black|white|dark|light|night|day|vd|v\d+|rtl|ltr|filled|outline))+$""")

    fun canonicalName(entry: String): String? {
        val at = entry.indexOf("maneuver_").takeIf { it >= 0 } ?: return null
        return entry.substring(at).replace(SUFFIX, "").takeIf { it.length > "maneuver_".length }
    }

    private fun ch(p: Int, shift: Int) = (p ushr shift) and 0xFF
}
