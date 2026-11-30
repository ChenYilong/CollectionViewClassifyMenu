package com.cyl.classifymenu

import android.content.Intent
import android.content.res.Configuration
import android.graphics.Bitmap
import android.graphics.Color
import android.os.SystemClock
import android.view.ContextThemeWrapper
import android.view.View
import android.view.ViewGroup
import android.widget.FrameLayout
import androidx.test.platform.app.InstrumentationRegistry
import org.junit.Assert.assertEquals
import org.junit.Test
import java.io.File
import kotlin.math.roundToInt

/**
 * On a device: the badge matrix of the merge criteria (iOS `CYLTagBadgeMatrixScreenshotTests`): dot, number, number over
 * the maximum and long text, with and without an icon, light and dark, left to right and right to left. Each picture is
 * the tag list as the device draws it, written to the test app's files for the screenshot sheet in `docs/assets/`.
 */
class CYLTagBadgeMatrixDeviceTest {

    @Test
    fun theBadgeMatrixDraws() {
        val instrumentation = InstrumentationRegistry.getInstrumentation()
        val target = instrumentation.targetContext
        val activity = instrumentation.startActivitySync(
            Intent(target, CYLDeviceTestActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
        val values = listOf("Dot" to "", "Number" to "8", "Over" to "128", "Long text" to "限时特惠")
        val shown = mutableMapOf<String, Int>()
        for ((appearance, night) in listOf("light" to Configuration.UI_MODE_NIGHT_NO, "dark" to Configuration.UI_MODE_NIGHT_YES)) {
            for ((direction, layout) in listOf("ltr" to View.LAYOUT_DIRECTION_LTR, "rtl" to View.LAYOUT_DIRECTION_RTL)) {
                lateinit var list: CYLTagListView
                lateinit var source: CYLTagDataSource
                instrumentation.runOnMainSync {
                    val configuration = Configuration(activity.resources.configuration)
                    configuration.uiMode = (configuration.uiMode and Configuration.UI_MODE_NIGHT_MASK.inv()) or night
                    val context = ContextThemeWrapper(activity, android.R.style.Theme_DeviceDefault_DayNight)
                    context.applyOverrideConfiguration(configuration)
                    val density = context.resources.displayMetrics.density
                    val tags = listOf(false, true).flatMap { hasIcon ->
                        values.mapIndexed { index, (title, value) ->
                            CYLTag(index + if (hasIcon) values.size else 0, title).apply {
                                badgeValue = value
                                if (hasIcon) image = context.getDrawable(android.R.drawable.ic_dialog_email)
                            }
                        }
                    }
                    list = CYLTagListView(context)
                    list.layoutDirection = layout
                    source = CYLTagDataSource(tags)
                    list.menuDataSource = source
                    val page = FrameLayout(context)
                    page.setBackgroundColor(if (appearance == "dark") Color.BLACK else Color.WHITE)
                    // Below the status bar of an edge-to-edge window.
                    page.addView(list, FrameLayout.LayoutParams((320 * density).roundToInt(), (290 * density).roundToInt())
                        .apply { topMargin = (64 * density).roundToInt() })
                    activity.setContentView(page)
                    list.isVerticalScrollBarEnabled = false
                    list.reloadMenuData()
                }
                instrumentation.waitForIdleSync()
                SystemClock.sleep(1500)
                val screen = instrumentation.uiAutomation.takeScreenshot()
                instrumentation.runOnMainSync {
                    val origin = IntArray(2)
                    list.getLocationOnScreen(origin)
                    val picture = Bitmap.createBitmap(screen, origin[0], origin[1], list.width, list.height)
                    File(target.getExternalFilesDir(null), "badge-matrix-$appearance-$direction.png").outputStream()
                        .use { picture.compress(Bitmap.CompressFormat.PNG, 100, it) }
                    shown["$appearance-$direction"] = buttons(list).count { it.badgeValue != null && it.isShowingBadge }
                }
                assertEquals("data source kept", values.size * 2, source.tags.size)
            }
        }
        instrumentation.runOnMainSync { activity.finish() }
        assertEquals(mapOf("light-ltr" to 8, "light-rtl" to 8, "dark-ltr" to 8, "dark-rtl" to 8), shown)
    }

    private fun buttons(view: View): List<CYLTagButton> = when (view) {
        is CYLTagButton -> listOf(view)
        is ViewGroup -> (0 until view.childCount).flatMap { buttons(view.getChildAt(it)) }
        else -> emptyList()
    }
}
