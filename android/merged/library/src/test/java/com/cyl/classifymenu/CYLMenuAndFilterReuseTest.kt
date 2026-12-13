package com.cyl.classifymenu

import android.app.Activity
import android.os.Looper
import android.view.View
import android.view.ViewGroup
import android.widget.FrameLayout
import android.widget.ScrollView
import androidx.fragment.app.FragmentActivity
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.Robolectric
import org.robolectric.RobolectricTestRunner
import org.robolectric.Shadows.shadowOf
import org.robolectric.annotation.Config
import org.robolectric.annotation.GraphicsMode
import java.time.Duration

/**
 * Issue #9 (标签太多的时候卡顿): with 10,000 tags the classify menu and the multiple filter keep cells only near the visible part
 * (CYLCellRecycler), reuse them while scrolling, and do not grow after scrolling down and back; a tag list with 1,000 sections
 * makes section headers and boards only near the screen. Before the reuse every tag had its own view and the example ran out
 * of memory (OutOfMemoryError, 192 MB heap). The tag list's own cells: CYLTagListViewReuseTest.
 */
@RunWith(RobolectricTestRunner::class)
@Config(qualifiers = "w411dp-h891dp-xxhdpi")
class CYLMenuAndFilterReuseTest {

    private class Source(val sections: Int, val perSection: Int) : CYLMenuDataSource {
        override fun numberOfSectionsInMenu() = sections
        override fun menuNumberOfItemsInSection(section: Int) = perSection
        override fun menuTitleForSection(section: Int) = "Section $section"
        override fun menuTitleForItemAtIndexPath(indexPath: CYLIndexPath) = "Tag ${indexPath.section * perSection + indexPath.item}"
        override fun menuBadgeValueForItemAtIndexPath(indexPath: CYLIndexPath): String? = if (indexPath.item % 7 == 0) "${indexPath.item % 100}" else null
        override fun menuItemIsExclusiveAtIndexPath(indexPath: CYLIndexPath) = indexPath.item == 0
    }

    private fun idle() = shadowOf(Looper.getMainLooper()).idle()

    /** Lets the window lay `view` out (a phone screen, see `@Config`) and draw a frame. */
    private fun layout(view: View) {
        view.requestLayout()
        shadowOf(Looper.getMainLooper()).idleFor(Duration.ofMillis(50))
    }

    /** The scroll view with the tallest content under `view`. */
    private fun scroller(view: View): ScrollView {
        val found = ArrayList<ScrollView>()
        fun walk(v: View) {
            if (v is ScrollView) found.add(v)
            if (v is ViewGroup) for (i in 0 until v.childCount) walk(v.getChildAt(i))
        }
        walk(view)
        return found.maxByOrNull { it.getChildAt(0)?.height ?: 0 }!!
    }

    /** Scrolls to `y` (px) and lets a frame draw, where the window follows the scroll. */
    private fun scroll(scroll: ScrollView, y: Int) {
        scroll.scrollTo(0, y)
        shadowOf(Looper.getMainLooper()).idleFor(Duration.ofMillis(50))
    }

    /** Scrolls to the end in screen-sized steps, then back to the top, and returns the largest live count seen. */
    private fun scrollDownAndBack(scroll: ScrollView, live: () -> Int): Int {
        val end = (scroll.getChildAt(0).height - scroll.height).coerceAtLeast(0)
        val step = scroll.height
        assertTrue("the content scrolls: $end", step > 0 && end > step * 5)
        var most = live()
        var y = 0
        while (y < end) { y = minOf(end, y + step); scroll(scroll, y); most = maxOf(most, live()) }
        while (y > 0) { y = maxOf(0, y - step); scroll(scroll, y); most = maxOf(most, live()) }
        return most
    }

    @Test
    fun classifyMenuKeepsViewsNearTheVisiblePart() {
        val activity = Robolectric.buildActivity(FragmentActivity::class.java).setup().get()
        val container = FrameLayout(activity).apply { id = View.generateViewId() }
        activity.setContentView(container)
        val menu = CYLClassifyMenuViewController()
        val delegate = object : CYLMenuDelegate { var selected: CYLIndexPath? = null
            override fun menuDidSelectItemAtIndexPath(menu: Any, indexPath: CYLIndexPath) { selected = indexPath } }
        menu.menuDataSource = Source(10, 1_000)
        menu.menuDelegate = delegate
        activity.supportFragmentManager.beginTransaction().add(container.id, menu).commitNow()
        layout(container); idle(); layout(container)
        for (section in 0 until 10) { menu.setSectionExpanded(section, true); layout(container) }
        assertEquals(1_000, menu.numberOfVisibleItemsInSection(9))
        val first = count(menu.requireView(), CYLCollectionViewCell::class.java)
        assertTrue("views at the top: $first", first in 1..LIVE_BOUND)
        val scroll = scroller(menu.requireView())
        val most = scrollDownAndBack(scroll) { count(menu.requireView(), CYLCollectionViewCell::class.java) }
        assertTrue("views while scrolling: $most", most <= LIVE_BOUND)
        assertTrue("no growth after down and back: $first → ${count(menu.requireView(), CYLCollectionViewCell::class.java)}", count(menu.requireView(), CYLCollectionViewCell::class.java) <= first)
        // A reused cell reports its new item when tapped, not the one it showed first.
        scroll(scroll, scroll.getChildAt(0).height / 2)
        val cell = (menu.view as ViewGroup).findAll(CYLCollectionViewCell::class.java).first { it.isAttachedToWindow }
        cell.button.performClick()
        assertEquals(CYLIndexPath(cell.row, cell.section), delegate.selected)
        assertTrue("a tag far down the list: ${cell.section}", cell.section > 0)
    }

    @Test
    fun multipleFilterKeepsViewsNearTheVisiblePart() {
        val activity = Robolectric.buildActivity(FragmentActivity::class.java).setup().get()
        val container = FrameLayout(activity)
        activity.setContentView(container)
        layout(container)
        val filter = CYLMultipleFilterController()
        filter.menuDataSource = Source(10, 1_000)
        filter.reloadMenuData()
        filter.showInView(container)
        idle(); layout(container)
        val first = count(container, CYLFilterCollectionCell::class.java)
        assertTrue("views at the top: $first", first in 1..LIVE_BOUND)
        val scroll = scroller(container)
        val most = scrollDownAndBack(scroll) { count(container, CYLFilterCollectionCell::class.java) }
        assertTrue("views while scrolling: $most", most <= LIVE_BOUND)
        // A tap binds the views shown again; the selection comes from the model.
        filter.selectItemAtIndexPath(CYLIndexPath(3, 0))
        layout(container)
        val tapped = container.findAll(CYLFilterCollectionCell::class.java).first { it.titleButton.section == 0 && it.titleButton.row == 3 }
        assertTrue(tapped.titleButton.isSelected)
        assertTrue("no growth: ${count(container, CYLFilterCollectionCell::class.java)}", count(container, CYLFilterCollectionCell::class.java) <= first)
    }

    @Test
    fun tagListMakesSectionViewsOnlyNearTheScreen() {
        val activity = Robolectric.buildActivity(Activity::class.java).setup().get()
        val list = CYLTagListView(activity)
        // 1,000 sections of 4 tags (the ×100 animations screen has 1,000 sections): headers and glass boards per section.
        list.menuDataSource = Source(1_000, 4)
        val root = FrameLayout(activity).apply { addView(list, FrameLayout.LayoutParams(FrameLayout.LayoutParams.MATCH_PARENT, FrameLayout.LayoutParams.MATCH_PARENT)) }
        activity.setContentView(root)
        list.reloadMenuData()
        layout(root)
        val first = count(list, View::class.java)
        assertTrue("views at the top: $first", first in 1..SECTION_VIEW_BOUND)
        val most = scrollDownAndBack(scroller(list)) { count(list, View::class.java) }
        assertTrue("views while scrolling: $most", most <= SECTION_VIEW_BOUND)
        // The window at the top before the first scroll can differ by a section or two: no growth beyond 10 %.
        assertTrue("no growth after down and back: $first → ${count(list, View::class.java)}", count(list, View::class.java) <= first * 11 / 10)
        // A section far down gets its header when it comes on screen.
        list.scrollToSection(900, false)
        shadowOf(Looper.getMainLooper()).idleFor(Duration.ofMillis(50))
        assertNotNull("the header of a far section exists after scrolling to it", list.headerViewOf(900))
    }

    @Test
    @Config(sdk = [34], qualifiers = "w411dp-h891dp-xxhdpi") // real font metrics: the style change below widens the tags
    @GraphicsMode(GraphicsMode.Mode.NATIVE)
    fun aTagsOwnLayoutRequestDoesNotLayOutTheWholeList() {
        val activity = Robolectric.buildActivity(Activity::class.java).setup().get()
        val list = CYLTagListView(activity)
        list.setTagsWithTitles((0 until 2_000).map { "Tag $it" })
        val root = FrameLayout(activity).apply { addView(list, FrameLayout.LayoutParams(FrameLayout.LayoutParams.MATCH_PARENT, FrameLayout.LayoutParams.MATCH_PARENT)) }
        activity.setContentView(root)
        list.reloadMenuData()
        layout(root)
        val button = list.tagButtonAtIndexPath(CYLIndexPath(3, 0))!!
        val before = (button.parent as View).let { it.left to it.width }
        // An animated icon that finished loading asks for a layout (CYLAnimatedItemView.updateIcon): only its cell is laid out again.
        button.requestLayout()
        assertTrue("the request stops at the content", !list.isLayoutRequested)
        shadowOf(Looper.getMainLooper()).idle()
        assertTrue("the tag was laid out again", !button.isLayoutRequested)
        assertEquals("at the same frame", before, (button.parent as View).let { it.left to it.width })
        // A change made by the list itself still lays it out: the style's title size changes every tag width.
        val style = list.style!!.copy()
        style.normalAppearance.font = CYLFont(style.normalAppearance.font.size * 2, style.normalAppearance.font.typeface)
        list.style = style
        layout(root)
        assertTrue("a wider tag after the style change", (list.tagButtonAtIndexPath(CYLIndexPath(3, 0))!!.parent as View).width > before.second)
    }

    @Test
    fun aHostThatScrollsTheListTellsItWhatIsVisible() {
        // A Flutter platform view at its content height: the list does not scroll itself, and no native ancestor scrolls.
        val activity = Robolectric.buildActivity(Activity::class.java).setup().get()
        val list = CYLTagListView(activity)
        list.isScrollEnabled = false
        list.setTagsWithTitles((0 until 2_000).map { "Tag $it" })
        val root = FrameLayout(activity).apply { addView(list, FrameLayout.LayoutParams(FrameLayout.LayoutParams.MATCH_PARENT, FrameLayout.LayoutParams.MATCH_PARENT)) }
        activity.setContentView(root)
        list.reloadMenuData()
        layout(root)
        val far = CYLIndexPath(1_900, 0)
        assertNull("without the host's rect, a far tag has no view", list.tagButtonAtIndexPath(far))
        // The host reports the part on screen around the far tag (dp, the list's coordinates).
        list.hostVisibleRect = CYLRect(0f, list.contentHeight - 600f, 400f, 600f)
        assertNotNull("the tags of the reported part get views", list.tagButtonAtIndexPath(CYLIndexPath(1_999, 0)))
        assertNull("the first tags went back to the pool", list.tagButtonAtIndexPath(CYLIndexPath(0, 0)))
        list.hostVisibleRect = null
        layout(root)
        assertNotNull("null finds the visible part again", list.tagButtonAtIndexPath(CYLIndexPath(0, 0)))
    }

    private companion object {
        /** Three screens of the smallest tags, with room to spare: far below the 10,000 tags. */
        const val LIVE_BOUND = 1_000

        /** Every view of a few dozen sections near the screen; all 1,000 sections' headers alone would be several thousand views. */
        const val SECTION_VIEW_BOUND = 2_500
    }
}

private fun <T : View> count(view: View, type: Class<T>): Int =
    (if (type.isInstance(view)) 1 else 0) + if (view is ViewGroup) (0 until view.childCount).sumOf { count(view.getChildAt(it), type) } else 0

private fun <T : View> ViewGroup.findAll(type: Class<T>): List<T> {
    val result = ArrayList<T>()
    for (index in 0 until childCount) {
        val child = getChildAt(index)
        if (type.isInstance(child)) result.add(type.cast(child)!!)
        if (child is ViewGroup) result.addAll(child.findAll(type))
    }
    return result
}
