package com.cyl.classifymenu

import android.app.Activity
import android.os.Looper
import android.os.SystemClock
import android.view.MotionEvent
import android.view.View
import android.view.ViewGroup
import android.widget.FrameLayout
import android.widget.LinearLayout
import android.widget.ScrollView
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.Robolectric
import org.robolectric.RobolectricTestRunner
import org.robolectric.Shadows.shadowOf
import org.robolectric.annotation.GraphicsMode
import java.time.Duration

/** Tags of one editable section; the data source moves and removes them. A "+" item is the create item. */
private class CYLDragSource(val titles: MutableList<String>) : CYLMenuDataSource, CYLMenuDelegate {
    override fun menuItemTypeAtIndexPath(indexPath: CYLIndexPath) =
        if (titles[indexPath.item] == "+") CYLMenuItemType.CYLMenuItemTypeCreate else CYLMenuItemType.CYLMenuItemTypeTag

    override fun numberOfSectionsInMenu() = 1
    override fun menuNumberOfItemsInSection(section: Int) = titles.size
    override fun menuTitleForSection(section: Int) = "Contacts"
    override fun menuTitleForItemAtIndexPath(indexPath: CYLIndexPath) = titles[indexPath.item]
    override fun menuRemoveItemAtIndexPath(indexPath: CYLIndexPath) { titles.removeAt(indexPath.item) }
    override fun menuMoveItemAtIndexPath(sourceIndexPath: CYLIndexPath, toIndexPath: CYLIndexPath) {
        titles.add(toIndexPath.item, titles.removeAt(sourceIndexPath.item))
    }
    override fun supportsMovingItems() = true

    var renames = false
    override fun supportsRenamingItems() = renames
}

/**
 * Dragging a tag in editing mode reorders it, and the pages around the list (an outer `ScrollView`, as a page with a
 * search bar) do not scroll while the drag lasts, and scroll again afterwards.
 */
@RunWith(RobolectricTestRunner::class)
@GraphicsMode(GraphicsMode.Mode.NATIVE)
class CYLTagEditingDragTest {

    private val titles = listOf("Family", "Friends", "Clients", "Neighbours", "Classmates", "Colleagues", "Teachers", "Doctors")

    private fun frames() = shadowOf(Looper.getMainLooper()).idleFor(Duration.ofMillis(100))

    private fun cells(view: View, out: MutableList<CYLTagListCell> = ArrayList()): List<CYLTagListCell> {
        if (view is CYLTagListCell) out.add(view)
        if (view is ViewGroup) for (i in 0 until view.childCount) cells(view.getChildAt(i), out)
        return out
    }

    /** A touch at screen point (x, y) delivered to [root] in its own coordinates, as the window delivers it. */
    private fun touch(root: View, action: Int, downTime: Long, x: Float, y: Float) {
        val location = IntArray(2).also { root.getLocationOnScreen(it) }
        val event = MotionEvent.obtain(downTime, SystemClock.uptimeMillis(), action, x, y, 0)
        event.offsetLocation(-location[0].toFloat(), -location[1].toFloat())
        root.dispatchTouchEvent(event)
        event.recycle()
    }

    private class Page(val activity: Activity, val outer: ScrollView, val list: CYLTagListView, val source: CYLDragSource)

    private fun makePage(items: List<String> = titles): Page {
        val activity = Robolectric.buildActivity(Activity::class.java).setup().get()
        val source = CYLDragSource(items.toMutableList())
        val list = CYLTagListView(activity)
        list.usePlainSections()
        list.menuDataSource = source
        list.menuDelegate = source
        list.isScrollEnabled = false
        val column = LinearLayout(activity).apply {
            orientation = LinearLayout.VERTICAL
            addView(View(activity), LinearLayout.LayoutParams(10, 120))
            addView(list, LinearLayout.LayoutParams(LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT))
            addView(View(activity), LinearLayout.LayoutParams(10, 3000))
        }
        val outer = ScrollView(activity).apply { addView(column) }
        activity.setContentView(FrameLayout(activity).apply { addView(outer, FrameLayout.LayoutParams(FrameLayout.LayoutParams.MATCH_PARENT, 600)) })
        list.reloadMenuData()
        list.setEditing(true, animated = false)
        frames()
        return Page(activity, outer, list, source)
    }

    private fun center(view: View): Pair<Float, Float> {
        val location = IntArray(2).also { view.getLocationOnScreen(it) }
        return (location[0] + view.width / 2f) to (location[1] + view.height / 2f)
    }

    @Test
    fun aLongPressAndDragInEditingModeReordersAndLocksTheOuterScroll() {
        val page = makePage()
        val first = cells(page.list).first { it.button.title.toString() == "Family" }
        val last = cells(page.list).first { it.button.title.toString() == "Doctors" }
        val (sx, sy) = center(first)
        val (ex, ey) = center(last)
        val down = SystemClock.uptimeMillis()
        touch(page.outer, MotionEvent.ACTION_DOWN, down, sx, sy)
        shadowOf(Looper.getMainLooper()).idleFor(Duration.ofMillis(800))
        assertTrue("a long press in editing mode starts the drag", page.list.isReordering)
        // Drag first upward-and-down far, the outer view must not scroll while dragging.
        for (step in 1..10) {
            touch(page.outer, MotionEvent.ACTION_MOVE, down, sx + (ex - sx) * step / 10, sy + (ey - sy) * step / 10 + 40 * step)
            frames()
            assertEquals("mid-drag step $step: the outer scroll stays", 0, page.outer.scrollY)
        }
        touch(page.outer, MotionEvent.ACTION_UP, down, ex, ey)
        frames()
        frames()
        assertEquals("the dragged tag moved to the end", "Family", page.source.titles.last())
        assertTrue("the drag ended", !page.list.isReordering)
    }

    /** Holds the title of "Family" (a renamable tag) and drags it onto "Clients". */
    private fun dragByTitle(renamesOnTitleTap: Boolean): Page {
        val page = makePage(listOf("Family", "Friends", "Clients"))
        page.source.renames = true
        page.list.renamesOnTitleTapWhileEditing = renamesOnTitleTap
        page.list.reloadMenuData()
        frames()
        val first = cells(page.list).first { it.button.title.toString() == "Family" }
        val last = cells(page.list).first { it.button.title.toString() == "Clients" }
        assertTrue("the tags are renamable", first.isRenamable)
        val (sx, sy) = center(first.button.titleLabel)
        val (ex, ey) = center(last)
        val down = SystemClock.uptimeMillis()
        touch(page.outer, MotionEvent.ACTION_DOWN, down, sx, sy)
        shadowOf(Looper.getMainLooper()).idleFor(Duration.ofMillis(800))
        assertTrue("a long press on the title starts the drag", page.list.isReordering)
        for (step in 1..10) {
            touch(page.outer, MotionEvent.ACTION_MOVE, down, sx + (ex - sx) * step / 10, sy + (ey - sy) * step / 10)
            frames()
        }
        touch(page.outer, MotionEvent.ACTION_UP, down, ex, ey)
        frames()
        frames()
        return page
    }

    @Test
    fun aRenamableTagIsDraggedByItsTitle() {
        val page = dragByTitle(renamesOnTitleTap = true)
        assertEquals(listOf("Friends", "Clients", "Family"), page.source.titles)
        assertEquals("a drag does not rename", null, page.list.renamingIndexPath)
    }

    /** The control for the test above: the same drag with nothing laid over the title. */
    @Test
    fun aRenamableTagWithoutTitleTapIsDraggedByItsTitle() {
        assertEquals(listOf("Friends", "Clients", "Family"), dragByTitle(renamesOnTitleTap = false).source.titles)
    }

    private fun renamablePage(): Page {
        val page = makePage(listOf("Family", "Friends", "Clients"))
        page.source.renames = true
        page.list.reloadMenuData()
        frames()
        return page
    }

    private fun family(page: Page) = cells(page.list).first { it.button.title.toString() == "Family" }

    /** The screen point in the middle of a hit frame of the tag's button (dp, in the cell's coordinates). */
    private fun center(cell: CYLTagListCell, frame: CYLRect): Pair<Float, Float> {
        assertTrue("the frame has a size: $frame", frame.width > 0 && frame.height > 0)
        val location = IntArray(2).also { cell.getLocationOnScreen(it) }
        val density = cell.resources.displayMetrics.density
        return (location[0] + (frame.x + frame.width / 2) * density) to (location[1] + (frame.y + frame.height / 2) * density)
    }

    private fun tap(page: Page, point: Pair<Float, Float>) {
        val down = SystemClock.uptimeMillis()
        touch(page.outer, MotionEvent.ACTION_DOWN, down, point.first, point.second)
        frames()
        touch(page.outer, MotionEvent.ACTION_UP, down, point.first, point.second)
        frames()
    }

    @Test
    fun aTapOnTheTitleOfARenamableTagRenamesIt() {
        val page = renamablePage()
        tap(page, center(family(page).button.titleLabel))
        assertEquals(CYLIndexPath(0, 0), page.list.renamingIndexPath)
    }

    @Test
    fun aTapOnThePencilRenames() {
        val page = renamablePage()
        page.list.renamesOnTitleTapWhileEditing = false
        frames()
        val cell = family(page)
        tap(page, center(cell, cell.button.renameIndicatorHitFrame))
        assertEquals(CYLIndexPath(0, 0), page.list.renamingIndexPath)
    }

    @Test
    fun aTapOnTheCrossDeletes() {
        val page = renamablePage()
        val cell = family(page)
        tap(page, center(cell, cell.button.deleteIndicatorHitFrame))
        assertEquals(listOf("Friends", "Clients"), page.source.titles)
    }

    /** As on iOS, whose long-press recognizer sits on the list: a hold that starts on an icon drags too. */
    @Test
    fun aHoldOnTheCrossDragsAndDeletesNothing() {
        val page = renamablePage()
        val cell = family(page)
        val (sx, sy) = center(cell, cell.button.deleteIndicatorHitFrame)
        val (ex, ey) = center(cells(page.list).first { it.button.title.toString() == "Clients" })
        val down = SystemClock.uptimeMillis()
        touch(page.outer, MotionEvent.ACTION_DOWN, down, sx, sy)
        shadowOf(Looper.getMainLooper()).idleFor(Duration.ofMillis(800))
        assertTrue("a long press on the cross starts the drag", page.list.isReordering)
        for (step in 1..10) {
            touch(page.outer, MotionEvent.ACTION_MOVE, down, sx + (ex - sx) * step / 10, sy + (ey - sy) * step / 10)
            frames()
        }
        touch(page.outer, MotionEvent.ACTION_UP, down, ex, ey)
        frames()
        frames()
        assertEquals(setOf("Family", "Friends", "Clients"), page.source.titles.toSet())
        assertEquals("Family", page.source.titles.last())
    }

    @Test
    fun aDropOnTheCreateItemLeavesItInPlace() {
        val page = makePage(listOf("Family", "Friends", "Clients", "+"))
        val first = cells(page.list).first { it.button.title.toString() == "Family" }
        val create = cells(page.list).single { it is CYLTagCreateCell }
        val (sx, sy) = center(first)
        val (ex, ey) = center(create)
        val down = SystemClock.uptimeMillis()
        touch(page.outer, MotionEvent.ACTION_DOWN, down, sx, sy)
        shadowOf(Looper.getMainLooper()).idleFor(Duration.ofMillis(800))
        assertTrue(page.list.isReordering)
        for (step in 1..10) {
            touch(page.outer, MotionEvent.ACTION_MOVE, down, sx + (ex - sx) * step / 10, sy + (ey - sy) * step / 10)
            frames()
        }
        touch(page.outer, MotionEvent.ACTION_UP, down, ex, ey)
        frames()
        frames()
        assertEquals(listOf("Friends", "Clients", "Family", "+"), page.source.titles)
    }

    /** "Move later" would swap the tag with the create item, so the tag just before it does not offer it. */
    @Test
    fun theTagBeforeTheCreateItemOffersNoMoveLater() {
        val page = makePage(listOf("Family", "Friends", "Clients", "+"))
        fun labels(title: String): List<String> {
            val cell = cells(page.list).first { it.button.title.toString() == title }
            fun of(view: View): List<String> = view.createAccessibilityNodeInfo().actionList.mapNotNull { it.label?.toString() } +
                if (view is ViewGroup) (0 until view.childCount).flatMap { of(view.getChildAt(it)) } else emptyList()
            return of(cell)
        }
        val earlier = CYLMenuLocalizedString("CYLMenuMoveTagEarlier", "Moves a tag one place earlier")
        val later = CYLMenuLocalizedString("CYLMenuMoveTagLater", "Moves a tag one place later")
        assertTrue("Friends offers both: ${labels("Friends")}", labels("Friends").containsAll(listOf(earlier, later)))
        assertTrue(earlier in labels("Clients"))
        assertTrue("Clients: ${labels("Clients")}", later !in labels("Clients"))
    }

    @Test
    fun leavingTheWindowEndsADrag() {
        val page = makePage()
        val first = cells(page.list).first { it.button.title.toString() == "Family" }
        val (sx, sy) = center(first)
        touch(page.outer, MotionEvent.ACTION_DOWN, SystemClock.uptimeMillis(), sx, sy)
        shadowOf(Looper.getMainLooper()).idleFor(Duration.ofMillis(800))
        assertTrue(page.list.isReordering)
        (page.outer.parent as ViewGroup).removeView(page.outer)
        assertTrue("a drag does not outlive the list's window", !page.list.isReordering)
        assertEquals("nothing moved", titles, page.source.titles)
    }
}
