package com.aayushpandey.saddle

import android.annotation.SuppressLint
import android.content.Context
import android.content.res.Resources
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.drawable.BitmapDrawable
import android.graphics.drawable.Drawable
import android.graphics.drawable.Icon
import android.util.Log

class MapsTurnIcons(private val context: Context) {
    @Volatile private var templates: List<ManeuverIcon.Template> = emptyList()
    private var lastIcon: Bitmap? = null
    private var lastMatch: ManeuverIcon.Match? = null

    @Synchronized
    fun classify(icon: Icon?, smallIcon: Icon?): ManeuverIcon.Match? {
        val bitmap = icon?.let(::bitmapOf) ?: return null
        if (lastIcon?.sameAs(bitmap) == true) return lastMatch
        if (templates.isEmpty()) templates = load(smallIcon)
        val grid = ManeuverIcon.grid(pixels(bitmap), bitmap.width, bitmap.height)
        val match = grid?.let { ManeuverIcon.match(it, templates) }
        lastIcon = bitmap
        lastMatch = match
        return match
    }

    @SuppressLint("DiscouragedApi")
    private fun load(smallIcon: Icon?): List<ManeuverIcon.Template> {
        val res = runCatching { context.packageManager.getResourcesForApplication(MAPS_PACKAGE) }
            .getOrNull() ?: return emptyList()
        val named = ManeuverIcon.MAPS_DRAWABLES.mapNotNull { name ->
            template(res, name, res.getIdentifier(name, "drawable", MAPS_PACKAGE))
        }
        if (named.size >= ManeuverIcon.MAPS_DRAWABLES.size / 2) return named
        val scanned = scan(res, smallIcon)
        Log.i(TAG, "Maps turn icons: ${named.size} by name, ${scanned.size} by scan")
        return if (scanned.size > named.size) scanned else named
    }

    private fun template(res: Resources, name: String, id: Int): ManeuverIcon.Template? {
        val drawable = if (id == 0) null else runCatching { res.getDrawable(id, null) }.getOrNull()
        val bitmap = drawable?.let { draw(it, TEMPLATE_PX, TEMPLATE_PX) } ?: return null
        return ManeuverIcon.grid(pixels(bitmap), TEMPLATE_PX, TEMPLATE_PX)?.let { ManeuverIcon.Template(name, it) }
    }

    private fun scan(res: Resources, smallIcon: Icon?): List<ManeuverIcon.Template> {
        val hint = smallIcon?.takeIf { it.type == Icon.TYPE_RESOURCE && it.resPackage == MAPS_PACKAGE }?.resId
            ?: return emptyList()
        if (runCatching { res.getResourceTypeName(hint) }.getOrNull() != "drawable") return emptyList()
        val base = hint and 0xFFFF0000.toInt()
        val found = LinkedHashMap<String, Int>()
        var misses = 0
        var entry = 0
        while (entry <= 0xFFFF && misses < SCAN_GAP) {
            val id = base or entry++
            val name = runCatching { res.getResourceEntryName(id) }.getOrNull()
            if (name == null) {
                misses++
                continue
            }
            misses = 0
            ManeuverIcon.canonicalName(name)?.let { found.putIfAbsent(it, id) }
        }
        return found.mapNotNull { (name, id) -> template(res, name, id) }
    }

    private fun bitmapOf(icon: Icon): Bitmap? {
        val d = runCatching { icon.loadDrawable(context) }.getOrNull() ?: return null
        val b = (d as? BitmapDrawable)?.bitmap
            ?: return draw(d, d.intrinsicWidth.coerceAtLeast(1), d.intrinsicHeight.coerceAtLeast(1))
        return if (b.config == Bitmap.Config.HARDWARE) b.copy(Bitmap.Config.ARGB_8888, false) else b
    }

    private fun draw(d: Drawable, w: Int, h: Int): Bitmap =
        Bitmap.createBitmap(w, h, Bitmap.Config.ARGB_8888).also {
            d.setBounds(0, 0, w, h)
            d.draw(Canvas(it))
        }

    private fun pixels(b: Bitmap) =
        IntArray(b.width * b.height).also { b.getPixels(it, 0, b.width, 0, 0, b.width, b.height) }

    companion object {
        const val MAPS_PACKAGE = "com.google.android.apps.maps"
        private const val TAG = "Saddle"
        private const val TEMPLATE_PX = 96
        private const val SCAN_GAP = 256
    }
}
