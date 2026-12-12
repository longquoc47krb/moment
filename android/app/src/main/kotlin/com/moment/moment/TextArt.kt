package com.moment.moment

import android.content.Context
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Typeface
import android.text.Layout
import android.text.StaticLayout
import android.text.TextPaint
import android.text.TextUtils
import android.util.TypedValue
import android.view.View
import android.widget.RemoteViews
import java.util.WeakHashMap
import kotlin.math.ceil
import kotlin.math.max
import kotlin.math.min

/** How one piece of widget text looks. */
class TextSpec(
    val sp: Float,
    val colorRes: Int,
    val bold: Boolean,
    val condensed: Boolean,
    val maxLines: Int,
    val center: Boolean,
    val letterSpacing: Float,
    val fixedText: String?,
    val maxWidthDp: Int,
    /** Crop to the glyphs' ink box (big numbers) instead of the full line height. */
    val tight: Boolean = false,
)

/**
 * Launchers (ColorOS included) ignore `fontFamily` inside RemoteViews, so widget text is drawn
 * here with the app's FC Barcelona fonts and shown as an image.
 */
object TextArt {
    private val layouts = WeakHashMap<RemoteViews, Int>()

    fun track(v: RemoteViews, layout: Int) { synchronized(layouts) { layouts[v] = layout } }
    private fun layoutOf(v: RemoteViews) = synchronized(layouts) { layouts[v] }

    private fun face(ctx: Context, s: TextSpec): Typeface = try {
        ctx.resources.getFont(
            when {
                s.condensed -> R.font.fc_barcelona_condensed_bold
                s.bold -> R.font.fc_barcelona_bold
                else -> R.font.fc_barcelona_regular
            },
        )
    } catch (e: Exception) {
        if (s.bold) Typeface.DEFAULT_BOLD else Typeface.DEFAULT
    }

    fun render(ctx: Context, text: String, s: TextSpec, color: Int): Bitmap? {
        if (text.isEmpty()) return null
        val dm = ctx.resources.displayMetrics
        val paint = TextPaint(TextPaint.ANTI_ALIAS_FLAG).apply {
            typeface = face(ctx, s)
            textSize = TypedValue.applyDimension(TypedValue.COMPLEX_UNIT_SP, s.sp, dm)
            this.color = color
            letterSpacing = s.letterSpacing
            setShadowLayer(3f * dm.density, 0f, 1.5f * dm.density, 0x80000000.toInt())
        }
        val pad = ceil(5f * dm.density).toInt()
        if (s.tight && !text.contains("\n")) {
            val b = android.graphics.Rect()
            paint.getTextBounds(text, 0, text.length, b)
            val tb = Bitmap.createBitmap(b.width() + pad * 2, b.height() + pad * 2, Bitmap.Config.ARGB_8888)
            Canvas(tb).drawText(text, (pad - b.left).toFloat(), (pad - b.top).toFloat(), paint)
            return tb
        }
        val maxW = (s.maxWidthDp * dm.density).toInt()
        val avail = max(maxW, 10)
        val align = if (s.center) Layout.Alignment.ALIGN_CENTER else Layout.Alignment.ALIGN_NORMAL
        val build = { w: Int ->
            StaticLayout.Builder.obtain(text, 0, text.length, paint, w)
                .setAlignment(align).setMaxLines(s.maxLines).setEllipsize(TextUtils.TruncateAt.END).build()
        }
        val first = build(avail)
        var widest = 0f
        for (i in 0 until first.lineCount) widest = max(widest, first.getLineWidth(i))
        val w = min(avail, ceil(widest).toInt() + 1)
        val layout = if (w == avail) first else build(w)
        val bmp = Bitmap.createBitmap(w + pad * 2, layout.height + pad * 2, Bitmap.Config.ARGB_8888)
        val c = Canvas(bmp)
        c.translate(pad.toFloat(), pad.toFloat())
        layout.draw(c)
        return bmp
    }

    fun set(ctx: Context, v: RemoteViews, id: Int, text: String, colorOverride: Int? = null) {
        val spec = layoutOf(v)?.let { specsFor(it)[id] }
        if (spec == null) { v.setTextViewText(id, text); return }
        val bmp = render(ctx, text, spec, colorOverride ?: ctx.getColor(spec.colorRes))
        if (bmp == null) {
            v.setViewVisibility(id, View.GONE)
        } else {
            v.setImageViewBitmap(id, bmp)
        }
    }

    /** Inflates a layout and draws its fixed labels. */
    fun inflate(ctx: Context, layout: Int): RemoteViews {
        val v = RemoteViews(ctx.packageName, layout)
        track(v, layout)
        for ((id, spec) in specsFor(layout)) {
            val t = spec.fixedText ?: continue
            set(ctx, v, id, t)
        }
        return v
    }
}

fun RemoteViews.t(ctx: Context, id: Int, text: String, color: Int? = null) = TextArt.set(ctx, this, id, text, color)
