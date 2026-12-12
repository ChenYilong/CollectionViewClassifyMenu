package com.cyl.classifymenu

import android.app.Activity
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.Color
import android.graphics.Rect
import android.os.Handler
import android.os.HandlerThread
import android.util.Log
import android.view.PixelCopy
import android.view.View
import android.view.ViewGroup
import android.widget.FrameLayout
import android.widget.LinearLayout
import androidx.test.platform.app.InstrumentationRegistry
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test
import java.util.concurrent.CountDownLatch
import java.util.concurrent.TimeUnit
import kotlin.math.abs
import kotlin.math.max

/**
 * On a device, from the window's pixels: a list with no tags and no title draws no board (docs/tag-section-style.md,
 * "Round 4"). Both lists use the default style with the Liquid Glass backgrounds and nothing else, on a white page, as the
 * consumer's screen before its data arrives: the empty one must be one flat color, the filled one must not be. The pixel
 * spreads are logged under the tag `CYLEmptyBoard`; the instrumentation argument `hold` (milliseconds, 0 by default)
 * keeps the window up before the check, for a screenshot.
 */
class CYLTagEmptySectionBoardDeviceTest {

    private fun glass(): CYLMenuStyle = CYLMenuStyle.defaultStyle().also {
        it.backgroundStyle = CYLTagBackgroundStyle.CYLTagBackgroundStyleLiquidGlass
        it.sectionBackgroundStyle = CYLTagBackgroundStyle.CYLTagBackgroundStyleLiquidGlass
    }

    private fun list(activity: Activity, titles: List<String>): CYLTagListView = CYLTagListView(activity).apply {
        isScrollEnabled = false
        style = glass()
        setTagsWithTitles(titles)
    }

    /** The window's pixels inside `view`. */
    private fun pixels(activity: Activity, view: View): Bitmap {
        val origin = IntArray(2).also { view.getLocationInWindow(it) }
        val bitmap = Bitmap.createBitmap(view.width, view.height, Bitmap.Config.ARGB_8888)
        val thread = HandlerThread("CYLEmptyBoardCopy").apply { start() }
        val done = CountDownLatch(1)
        var result = PixelCopy.ERROR_UNKNOWN
        PixelCopy.request(activity.window, Rect(origin[0], origin[1], origin[0] + view.width, origin[1] + view.height), bitmap, {
            result = it
            done.countDown()
        }, Handler(thread.looper))
        assertTrue("the window's pixels were copied", done.await(COPY_SECONDS, TimeUnit.SECONDS))
        thread.quitSafely()
        assertEquals(PixelCopy.SUCCESS, result)
        return bitmap
    }

    /** The largest difference of a color channel between any pixel of `bitmap` and its top left pixel. */
    private fun spread(bitmap: Bitmap): Int {
        val first = bitmap.getPixel(0, 0)
        var spread = 0
        for (y in 0 until bitmap.height) {
            for (x in 0 until bitmap.width) {
                val pixel = bitmap.getPixel(x, y)
                spread = max(spread, max(abs(Color.red(pixel) - Color.red(first)),
                    max(abs(Color.green(pixel) - Color.green(first)), abs(Color.blue(pixel) - Color.blue(first)))))
            }
        }
        return spread
    }

    @Test
    fun aListWithoutTagsAndTitleDrawsNoBoard() {
        val instrumentation = InstrumentationRegistry.getInstrumentation()
        val hold = InstrumentationRegistry.getArguments().getString("hold")?.toLongOrNull() ?: 0L
        val intent = Intent(instrumentation.targetContext, CYLDeviceTestActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        val activity = instrumentation.startActivitySync(intent)
        lateinit var empty: CYLTagListView
        lateinit var filled: CYLTagListView
        try {
            instrumentation.runOnMainSync {
                empty = list(activity, emptyList())
                filled = list(activity, listOf("Coffee", "Tea", "Juice", "Water"))
                val column = LinearLayout(activity).apply {
                    orientation = LinearLayout.VERTICAL
                    addView(empty, LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT))
                    addView(filled, LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT))
                }
                activity.setContentView(FrameLayout(activity).apply {
                    fitsSystemWindows = true
                    setBackgroundColor(Color.WHITE)
                    addView(column, FrameLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT))
                })
            }
            instrumentation.waitForIdleSync()
            Thread.sleep(SETTLE_MILLIS + hold)
            val emptyPixels = pixels(activity, empty)
            val emptySpread = spread(emptyPixels)
            val filledSpread = spread(pixels(activity, filled))
            Log.i(TAG, "empty list ${empty.width} x ${empty.height} px, first pixel #${Integer.toHexString(emptyPixels.getPixel(0, 0))}, " +
                "spread $emptySpread; filled list ${filled.width} x ${filled.height} px, spread $filledSpread")
            assertTrue("the empty list keeps its height", empty.height > 0)
            assertTrue("the filled list draws its board and tags (spread $filledSpread)", filledSpread > FLAT_SPREAD)
            assertTrue("the empty list is one flat color: no board (spread $emptySpread)", emptySpread <= FLAT_SPREAD)
        } finally {
            instrumentation.runOnMainSync { activity.finish() }
        }
    }

    private companion object {
        const val TAG = "CYLEmptyBoard"
        const val SETTLE_MILLIS = 500L
        const val COPY_SECONDS = 5L
        /** The largest channel difference that still counts as one flat color. */
        const val FLAT_SPREAD = 1
    }
}
