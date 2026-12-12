package com.cyl.classifymenu

import android.content.Intent
import android.graphics.Color
import android.graphics.drawable.GradientDrawable
import android.util.Log
import android.view.View
import android.view.ViewGroup
import android.widget.FrameLayout
import android.widget.LinearLayout
import android.widget.TextView
import androidx.test.platform.app.InstrumentationRegistry
import org.junit.Assert.assertEquals
import org.junit.Test

/**
 * On a device, with real fonts: a list title is as close to the board below it as a section header is to its board
 * (docs/tag-section-style.md "The list title is the header of the board below it"). Both lists use the default style with
 * the Liquid Glass backgrounds and nothing else. The distances are logged under the tag `CYLTitleGap`; the instrumentation
 * argument `hold` (milliseconds, 0 by default) keeps the window up before the check, for a screenshot.
 */
class CYLTagTitleBoardGapDeviceTest {

    private class Source : CYLMenuDataSource {
        val sections = listOf(listOf("Coffee", "Tea", "Juice", "Water"), listOf("Bread", "Rice"))
        override fun numberOfSectionsInMenu() = sections.size
        override fun menuNumberOfItemsInSection(section: Int) = sections[section].size
        override fun menuTitleForSection(section: Int) = "Section $section"
        override fun menuTitleForItemAtIndexPath(indexPath: CYLIndexPath) = sections[indexPath.section][indexPath.item]
    }

    private fun glass(): CYLMenuStyle = CYLMenuStyle.defaultStyle().also {
        it.backgroundStyle = CYLTagBackgroundStyle.CYLTagBackgroundStyleLiquidGlass
        it.sectionBackgroundStyle = CYLTagBackgroundStyle.CYLTagBackgroundStyleLiquidGlass
    }

    private fun screenY(view: View): Int = IntArray(2).also { view.getLocationOnScreen(it) }[1]

    /** The bottom of the label's text line on the screen, px: its baseline plus the font's descent. */
    private fun textBottom(label: TextView): Float = screenY(label) + label.baseline + label.paint.fontMetrics.descent

    private fun descendants(view: View): List<View> =
        if (view is ViewGroup) (0 until view.childCount).flatMap { val child = view.getChildAt(it); listOf(child) + descendants(child) } else emptyList()

    /** The top of the board of `section` on the screen, px: one card padding above its first tag. */
    private fun boardTop(list: CYLTagListView, section: Int, density: Float): Float =
        screenY(list.tagButtonAtIndexPath(CYLIndexPath(0, section))!!.parent as View) - CYLSectionStyleMetrics.CARD_PADDING * density

    @Test
    fun theTitleIsAsCloseToTheBoardAsASectionHeader() {
        val instrumentation = InstrumentationRegistry.getInstrumentation()
        val hold = InstrumentationRegistry.getArguments().getString("hold")?.toLongOrNull() ?: 0L
        val intent = Intent(instrumentation.targetContext, CYLDeviceTestActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        val activity = instrumentation.startActivitySync(intent)
        lateinit var titled: CYLTagListView
        lateinit var headed: CYLTagListView
        try {
            instrumentation.runOnMainSync {
                val plate = View(activity).apply {
                    background = GradientDrawable(GradientDrawable.Orientation.TL_BR, intArrayOf(Color.rgb(255, 154, 158), Color.rgb(161, 196, 253)))
                }
                titled = CYLTagListView(activity).apply {
                    isScrollEnabled = false
                    style = glass().also { it.backgroundColor = Color.TRANSPARENT }
                    title = "Self-check: 6 of 6 passed"
                    setTagsWithTitles(listOf("Coffee", "Tea", "Juice", "Water"))
                    backdropSource = plate
                }
                headed = CYLTagListView(activity).apply {
                    isScrollEnabled = false
                    style = glass().also { it.backgroundColor = Color.TRANSPARENT }
                    menuDataSource = Source()
                    backdropSource = plate
                }
                val column = LinearLayout(activity).apply {
                    orientation = LinearLayout.VERTICAL
                    addView(titled, LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT))
                    addView(headed, LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT))
                }
                activity.setContentView(FrameLayout(activity).apply {
                    fitsSystemWindows = true
                    addView(plate, FrameLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.MATCH_PARENT))
                    addView(column, FrameLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT))
                })
                titled.reloadMenuData()
                headed.reloadMenuData()
            }
            instrumentation.waitForIdleSync()
            Thread.sleep(SETTLE_MILLIS + hold)
            var titleGap = 0f
            var headerGap = 0f
            var density = 1f
            instrumentation.runOnMainSync {
                density = activity.resources.displayMetrics.density
                titleGap = boardTop(titled, 0, density) - textBottom(titled.titleLabel)
                val header = descendants(headed).filterIsInstance<TextView>().first { it.text.toString() == "Section 0" }
                headerGap = boardTop(headed, 0, density) - textBottom(header)
            }
            Log.i(TAG, "density $density: title text to board $titleGap px (${titleGap / density} dp), header text to board $headerGap px (${headerGap / density} dp)")
            assertEquals("the title's text to the board, as a header's text to its board (px, density $density)", headerGap, titleGap, TOLERANCE_DP * density)
        } finally {
            instrumentation.runOnMainSync { activity.finish() }
        }
    }

    private companion object {
        const val TAG = "CYLTitleGap"
        const val SETTLE_MILLIS = 500L
        /** The two fonts (bold title, semibold header) round their lines differently: under 1 dp. */
        const val TOLERANCE_DP = 1f
    }
}
