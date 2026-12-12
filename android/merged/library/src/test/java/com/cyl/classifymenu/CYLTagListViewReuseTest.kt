package com.cyl.classifymenu

import android.app.Activity
import android.os.Looper
import android.view.View
import android.view.ViewGroup
import android.widget.FrameLayout
import android.widget.ScrollView
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.Robolectric
import org.robolectric.RobolectricTestRunner
import org.robolectric.Shadows.shadowOf

/**
 * Issue #9 (view reuse): with many tags only the cells near the screen exist; the content keeps its full height, and a
 * reused cell shows the item it is bound to (title and selection), after scrolling away and back.
 */
@RunWith(RobolectricTestRunner::class)
class CYLTagListViewReuseTest {

    private fun idle() = shadowOf(Looper.getMainLooper()).idle()

    private fun count(view: View): Int = when (view) {
        is CYLTagListCell -> 1
        is ViewGroup -> (0 until view.childCount).sumOf { count(view.getChildAt(it)) }
        else -> 0
    }

    private fun scrollView(view: View): ScrollView? = when (view) {
        is ScrollView -> view
        is ViewGroup -> (0 until view.childCount).firstNotNullOfOrNull { scrollView(view.getChildAt(it)) }
        else -> null
    }

    @Test
    fun tenThousandTagsMakeAFewHundredCellsAtMost() {
        val activity = Robolectric.buildActivity(Activity::class.java).setup().get()
        val list = CYLTagListView(activity)
        val titles = (0 until 10_000).map { "Tag $it" }
        list.setTagsWithTitles(titles)
        activity.setContentView(FrameLayout(activity).apply {
            addView(list, FrameLayout.LayoutParams(FrameLayout.LayoutParams.MATCH_PARENT, FrameLayout.LayoutParams.MATCH_PARENT))
        })
        list.reloadMenuData()
        idle()
        val scroll = scrollView(list)!!
        val content = scroll.getChildAt(0)
        assertTrue("the content keeps the height of every tag", content.height > scroll.height * 20)
        val first = count(list)
        assertTrue("cells at the top: $first", first in 1..300)
        assertNotNull(list.tagButtonAtIndexPath(CYLIndexPath(0, 0)))

        list.toggleSelectionOfItemAtIndexPath(CYLIndexPath(0, 0)) // tags have no selection mode: a toggle selects
        assertEquals(listOf(CYLIndexPath(0, 0)), list.selectedIndexPaths)
        assertTrue("selected while shown", list.tagButtonAtIndexPath(CYLIndexPath(0, 0))!!.isSelected)
        list.scrollToItemAtIndexPath(CYLIndexPath(9_000, 0), false)
        idle()
        assertTrue("cells after the scroll: ${count(list)}", count(list) <= 300)
        assertNull("the first cell went to the pool", list.tagButtonAtIndexPath(CYLIndexPath(0, 0)))
        val far = list.tagButtonAtIndexPath(CYLIndexPath(9_000, 0))
        assertNotNull("the cell far down exists", far)
        assertEquals("Tag 9000", far!!.title)
        assertTrue(!far.isSelected)

        list.scrollToItemAtIndexPath(CYLIndexPath(0, 0), false)
        idle()
        val back = list.tagButtonAtIndexPath(CYLIndexPath(0, 0))
        assertNotNull(back)
        assertEquals("Tag 0", back!!.title)
        assertTrue("the selection comes from the model", back.isSelected)
        assertEquals("Tag 1", list.tagButtonAtIndexPath(CYLIndexPath(1, 0))!!.title)
        assertTrue(!list.tagButtonAtIndexPath(CYLIndexPath(1, 0))!!.isSelected)
        assertTrue(count(list) <= 300)
    }
}
