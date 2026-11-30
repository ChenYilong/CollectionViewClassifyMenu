package com.cyl.classifymenu.example

import android.animation.ValueAnimator
import android.content.Context
import android.content.res.Configuration
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.ColorFilter
import android.graphics.LinearGradient
import android.graphics.Paint
import android.graphics.Path
import android.graphics.PixelFormat
import android.graphics.Rect
import android.graphics.Shader
import android.graphics.drawable.Drawable
import android.os.Build
import android.os.SystemClock
import android.provider.Settings
import android.view.View
import android.view.ViewGroup
import com.cyl.classifymenu.CYLTagBackgroundStyle
import com.cyl.classifymenu.CYLTagListView
import com.cyl.tabbar.CYLEnums
import kotlin.math.PI
import kotlin.math.sin

/**
 * The example look of docs/instructions/examples.md ("Liquid Glass first"): one switch, on at the start, for the tag
 * lists and the tab bar, and a light or dark gradient with two moving waves behind the pages.
 */
object CYLExampleLook {
    /** The one switch. Kept for the process, so a rebuilt activity (a change of appearance) does not lose it. */
    var glass = true

    val tabBarStyleType: CYLEnums.CYLTabBarStyleType
        get() = if (glass) CYLEnums.CYLTabBarStyleType.LiquidGlass else CYLEnums.CYLTabBarStyleType.FlatDesign

    /**
     * Gives every tag list under `root` the switch's backgrounds and a clear list background, and nothing else: the
     * components keep their own colours. A list that already has them is left alone, so this may run on every layout.
     */
    fun styleTagLists(root: View) {
        if (root is CYLTagListView) {
            val wanted = if (glass) CYLTagBackgroundStyle.CYLTagBackgroundStyleLiquidGlass
            else CYLTagBackgroundStyle.CYLTagBackgroundStyleFlat
            val style = root.style ?: return
            if (style.backgroundStyle != wanted || style.sectionBackgroundStyle != wanted ||
                style.backgroundColor != Color.TRANSPARENT
            ) {
                root.style = style.copy().apply {
                    backgroundStyle = wanted
                    sectionBackgroundStyle = wanted
                    backgroundColor = Color.TRANSPARENT
                }
            }
        }
        if (root is ViewGroup) for (index in 0 until root.childCount) styleTagLists(root.getChildAt(index))
    }
}

/**
 * The colours of the example's own text, panels and lines in the current appearance. A page itself is clear, so the
 * backdrop shows behind it. The tags' demo colours are not here: the components keep their own colours.
 */
object CYLExampleColors {
    /** Set by the activity before it builds a view; a change of appearance rebuilds the activity. */
    var night = false

    val label: Int get() = if (night) Color.WHITE else Color.BLACK
    val secondaryLabel: Int get() = if (night) Color.argb(178, 235, 235, 245) else Color.argb(178, 60, 60, 67)
    val disabledLabel: Int get() = if (night) Color.argb(110, 235, 235, 245) else Color.argb(110, 60, 60, 67)
    val separator: Int get() = if (night) Color.argb(102, 84, 84, 88) else Color.argb(73, 60, 60, 67)

    /** A panel on the backdrop (a row group, a bar of buttons): translucent, so the gradient still shows. */
    val panel: Int get() = if (night) Color.argb(184, 28, 28, 30) else Color.argb(184, 255, 255, 255)

    /** A surface that must cover what is under it (a sheet, a floating field). */
    val surface: Int get() = if (night) Color.rgb(28, 28, 30) else Color.WHITE

    /** A control's own fill inside a panel (a search field, an unselected segment). */
    val field: Int get() = if (night) Color.rgb(44, 44, 46) else Color.rgb(238, 238, 239)
}

/**
 * The backdrop: the diagonal gradient of the current appearance and two waves in the lower part, travelling in opposite
 * directions, one cycle in 8 s and 12 s. It is the background of the tab bar controller's pages container, so the
 * Liquid Glass tab bar samples it with the page. It asks for the next frame only after drawing one, so nothing runs while
 * it is not on screen. `moves` false (the system's animations are off, or a screenshot or test run asked for it) holds
 * the waves still.
 */
class CYLExampleBackdrop(context: Context, private val moves: Boolean) : Drawable() {
    private val night = (context.resources.configuration.uiMode and Configuration.UI_MODE_NIGHT_MASK) ==
        Configuration.UI_MODE_NIGHT_YES
    private val density = context.resources.displayMetrics.density
    private val resolver = context.applicationContext.contentResolver
    private val base = Paint()
    private val back = Paint(Paint.ANTI_ALIAS_FLAG).apply { color = withAlpha(WAVE, if (night) 0.12f else 0.25f) }
    private val front = Paint(Paint.ANTI_ALIAS_FLAG).apply { color = withAlpha(WAVE, if (night) 0.2f else 0.4f) }
    private val path = Path()
    private val nextFrame = Runnable { invalidateSelf() }

    override fun onBoundsChange(bounds: Rect) {
        base.shader = LinearGradient(
            bounds.left.toFloat(), bounds.top.toFloat(), bounds.right.toFloat(), bounds.bottom.toFloat(),
            if (night) DARK_TOP else LIGHT_TOP, if (night) DARK_BOTTOM else LIGHT_BOTTOM, Shader.TileMode.CLAMP,
        )
    }

    override fun draw(canvas: Canvas) {
        canvas.drawRect(bounds, base)
        val animating = moves && animationsEnabled()
        val time = if (animating) SystemClock.uptimeMillis() else 0L
        wave(canvas, back, time % 12000L / 12000f, -1f, 150f)
        wave(canvas, front, time % 8000L / 8000f, 1f, 110f)
        if (animating) scheduleSelf(nextFrame, SystemClock.uptimeMillis() + FRAME_MILLIS)
    }

    /** Whether the system's animations are on. Before API 26 there is only the global scale to read. */
    private fun animationsEnabled() = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
        ValueAnimator.areAnimatorsEnabled()
    } else {
        Settings.Global.getFloat(resolver, Settings.Global.ANIMATOR_DURATION_SCALE, 1f) != 0f
    }

    /** One wave: its crest line `height` dp above the bottom, filled down to the bottom. */
    private fun wave(canvas: Canvas, paint: Paint, phase: Float, direction: Float, height: Float) {
        val width = bounds.width().toFloat()
        if (width <= 0f) return
        val crest = bounds.bottom - height * density
        path.rewind()
        path.moveTo(bounds.left.toFloat(), bounds.bottom.toFloat())
        for (step in 0..WAVE_STEPS) {
            val x = width * step / WAVE_STEPS
            val angle = 2 * PI * (step.toDouble() / WAVE_STEPS - direction * phase)
            path.lineTo(bounds.left + x, crest + (sin(angle) * 22f * density).toFloat())
        }
        path.lineTo(bounds.right.toFloat(), bounds.bottom.toFloat())
        path.close()
        canvas.drawPath(path, paint)
    }

    override fun setAlpha(alpha: Int) = Unit
    override fun setColorFilter(colorFilter: ColorFilter?) = Unit

    @Deprecated("Deprecated in Java")
    override fun getOpacity() = PixelFormat.OPAQUE

    companion object {
        private val LIGHT_TOP = Color.parseColor("#A6FFE7")
        private val LIGHT_BOTTOM = Color.parseColor("#B8B9CA")
        private val DARK_TOP = Color.parseColor("#00033F")
        private val DARK_BOTTOM = Color.parseColor("#005B6B")
        private val WAVE = Color.parseColor("#00FFBC")
        private const val FRAME_MILLIS = 33L
        private const val WAVE_STEPS = 48

        private fun withAlpha(color: Int, alpha: Float) =
            Color.argb((alpha * 255).toInt(), Color.red(color), Color.green(color), Color.blue(color))
    }
}
