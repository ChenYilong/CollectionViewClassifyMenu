package com.cyl.classifymenu

import android.animation.ValueAnimator
import android.graphics.Canvas
import android.graphics.Paint
import android.view.View
import android.view.animation.DecelerateInterpolator
import kotlin.math.hypot
import kotlin.math.max
import kotlin.math.roundToInt

/** The touch ripple of a style (AndroidTagView), drawn over `host`: a tag cell or the inline fold cell. */
internal class CYLTagRipple(private val host: View) {

    private val paint = Paint(Paint.ANTI_ALIAS_FLAG)
    private var x = 0f
    private var y = 0f
    private var radius = 0f
    private var animator: ValueAnimator? = null

    /** `style`'s ripple from `point` (dp), unless there is no ripple color or Reduce Motion. */
    fun show(point: CYLPoint, style: CYLMenuStyle?) {
        if (style == null) return
        val color = style.rippleColor ?: return
        if (CYLAccessibility.isReduceMotionEnabled(host.context)) return
        val density = host.resources.displayMetrics.density
        x = point.x * density
        y = point.y * density
        val farthest = hypot(max(x, host.width - x), max(y, host.height - y))
        animator?.cancel()
        val startAlpha = (style.rippleAlpha.coerceIn(0f, 1f) * 255).roundToInt()
        animator = ValueAnimator.ofFloat(0.05f, 1f).apply {
            duration = ((if (style.rippleDuration > 0) style.rippleDuration else 1.0) * 1000).toLong()
            interpolator = DecelerateInterpolator()
            addUpdateListener {
                radius = farthest * it.animatedValue as Float
                paint.color = color
                paint.alpha = (startAlpha * (1 - it.animatedFraction)).roundToInt()
                host.invalidate()
            }
            start()
        }
    }

    /** Draws the running ripple, clipped to the host; call after the children are drawn. */
    fun draw(canvas: Canvas) {
        if (animator?.isRunning == true && radius > 0) {
            canvas.save()
            canvas.clipRect(0, 0, host.width, host.height)
            canvas.drawCircle(x, y, radius, paint)
            canvas.restore()
        }
    }
}
