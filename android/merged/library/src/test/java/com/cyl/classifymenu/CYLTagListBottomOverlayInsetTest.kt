package com.cyl.classifymenu

import android.app.Activity
import android.os.Looper
import android.view.ViewGroup
import android.widget.FrameLayout
import android.widget.ScrollView
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.Robolectric
import org.robolectric.RobolectricTestRunner
import org.robolectric.Shadows.shadowOf
import org.robolectric.annotation.GraphicsMode
import java.time.Duration

private class CYLOverlayDataSource : CYLMenuDataSource {
    override fun numberOfSectionsInMenu() = 3
    override fun menuNumberOfItemsInSection(section: Int) = 40
    override fun menuTitleForSection(section: Int) = "Section $section"
    override fun menuTitleForItemAtIndexPath(indexPath: CYLIndexPath) = "Tag %02d".format(indexPath.item)
}

/**
 * `CYLTagListView.bottomOverlayInset`: a host may cover the list's bottom with something the list does not know about
 * (Flutter's tab bar over the native view). The list keeps its full height, and its last row scrolls above that part.
 */
@RunWith(RobolectricTestRunner::class)
@GraphicsMode(GraphicsMode.Mode.NATIVE)
class CYLTagListBottomOverlayInsetTest {

    private companion object {
        const val ALL_ROWS = 1000
    }

    private fun idle() = shadowOf(Looper.getMainLooper()).idleFor(Duration.ofMillis(500))

    @Test
    fun theLastRowScrollsAboveTheCoveredPart() {
        val activity = Robolectric.buildActivity(Activity::class.java).setup().get()
        val list = CYLTagListView(activity)
        list.menuDataSource = CYLOverlayDataSource()
        // Sections open on one row by default; the test needs content taller than the list.
        list.defaultVisibleRows = ALL_ROWS
        activity.setContentView(FrameLayout(activity).apply { addView(list, FrameLayout.LayoutParams(320, 400)) })
        list.reloadMenuData()
        idle()
        val scroll = (0 until list.childCount).map { list.getChildAt(it) }.filterIsInstance<ScrollView>().single()
        val content = (scroll as ViewGroup).getChildAt(0)
        val density = activity.resources.displayMetrics.density
        val height = scroll.height
        val contentHeight = list.contentHeight

        list.bottomOverlayInset = 83f
        idle()
        val covered = Math.round(83f * density)
        assertEquals("The list keeps its size", height, scroll.height)
        assertEquals(covered, scroll.paddingBottom)
        assertFalse("It draws under the covered part", scroll.clipToPadding)
        assertEquals("The covered part is not content", contentHeight, list.contentHeight, 0.5f)
        assertTrue("The test needs content taller than the list", content.height > height)
        scroll.scrollTo(0, Int.MAX_VALUE / 2)
        assertEquals("The last row ends above the covered part", height - covered, content.bottom - scroll.scrollY)

        list.isScrollEnabled = false
        assertEquals("An embedded list is laid out by its host", 0, scroll.paddingBottom)
        list.isScrollEnabled = true
        assertEquals(covered, scroll.paddingBottom)

        list.bottomOverlayInset = 0f
        assertEquals(0, scroll.paddingBottom)
    }
}
