package com.cyl.classifymenu.example

import android.content.Intent
import android.view.View
import android.view.ViewGroup
import android.widget.ScrollView
import androidx.test.platform.app.InstrumentationRegistry
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test

/**
 * The geometry test of docs/instructions/examples.md, "A page under CYLTabBar is full screen": in every tab, a
 * scrolling view reaches the bottom edge of the screen, and scrolled to its end, its last row is above
 * the tab bar.
 *
 * Turn the system's three animation scales off first: with them on, starting the activity timed out because the main
 * thread never went idle (likely the first tab's pulsing dots; not isolated).
 */
class FullScreenTest {
    private val instrumentation = InstrumentationRegistry.getInstrumentation()

    @Test
    fun pagesRunUnderTheTabBarAndScrollClearOfIt() {
        val intent = Intent(instrumentation.targetContext, MainActivity::class.java)
            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK).putExtra(MainActivity.STILL_EXTRA, true)
        val activity = instrumentation.startActivitySync(intent) as MainActivity
        val problems = ArrayList<String>()
        var checked = 0
        try {
            val controller = activity.tabBarController!!
            for (index in 0 until TAB_COUNT) {
                instrumentation.runOnMainSync { controller.selectedIndex = index }
                settle()
                val scrolls = ArrayList<ScrollView>()
                instrumentation.runOnMainSync { collect(controller.pagesContainer, scrolls) }
                instrumentation.runOnMainSync {
                    for (scroll in scrolls) scroll.scrollTo(0, scroll.getChildAt(0).height)
                }
                settle()
                instrumentation.runOnMainSync {
                    // The window's decor view is as large as the screen, system navigation bar included.
                    val screenBottom = top(activity.window.decorView) + activity.window.decorView.height
                    val barTop = top(controller.tabBar)
                    for (scroll in scrolls) {
                        val content = scroll.getChildAt(0)
                        // Only a view that reaches under the bar and has more than a screen of rows can hide a row.
                        val bottom = top(scroll) + scroll.height
                        if (bottom != screenBottom) problems.add("tab $index: a scrolling view ends at $bottom, not $screenBottom")
                        val lastRowBottom = top(content) + content.height
                        if (content.height > scroll.height - scroll.paddingBottom - scroll.paddingTop && lastRowBottom > barTop) {
                            problems.add("tab $index: scrolled to the end, the content ends at $lastRowBottom, under the bar at $barTop")
                        }
                        checked++
                    }
                }
            }
        } finally {
            instrumentation.runOnMainSync { activity.finish() }
        }
        assertTrue("no scrolling view was found", checked > 0)
        assertEquals(emptyList<String>(), problems)
    }

    private fun settle() {
        instrumentation.waitForIdleSync()
        Thread.sleep(SETTLE_MILLIS)
        instrumentation.waitForIdleSync()
    }

    /** The outermost vertical scrolling views on screen. */
    private fun collect(view: View, found: MutableList<ScrollView>) {
        if (!view.isShown) return
        if (view is ScrollView) {
            if (view.childCount > 0 && view.width > 0 && view.height > 0) found.add(view)
            return
        }
        if (view is ViewGroup) for (child in 0 until view.childCount) collect(view.getChildAt(child), found)
    }

    private fun top(view: View): Int = IntArray(2).also { view.getLocationOnScreen(it) }[1]

    private companion object {
        const val TAB_COUNT = 6
        const val SETTLE_MILLIS = 1500L
    }
}
