package com.cyl.classifymenu

import android.app.Activity
import android.os.Looper
import android.view.View
import android.view.ViewGroup
import android.widget.FrameLayout
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.Robolectric
import org.robolectric.RobolectricTestRunner
import org.robolectric.Shadows.shadowOf
import org.robolectric.annotation.GraphicsMode
import java.time.Duration

/** One section of same-length titles ("Tag 00"), so every tag has the same width and the row count follows the tag count. */
private class CYLTailFoldSource(count: Int) : CYLMenuDataSource {
    val titles = (0 until count).map { "Tag %02d".format(it) }
    override fun numberOfSectionsInMenu() = 1
    override fun menuNumberOfItemsInSection(section: Int) = titles.size
    override fun menuTitleForSection(section: Int) = "Section"
    override fun menuTitleForItemAtIndexPath(indexPath: CYLIndexPath) = titles[indexPath.item]
}

/** The titles of one section as given: an empty title is a blank tag. */
private class CYLTitledFoldSource(private val titles: List<String>) : CYLMenuDataSource {
    /** The item with its own style (a per-item height), or -1: Robolectric does not measure wrapped text heights, so a tall tag is set by style. */
    var tallItem = -1
    var tallStyle: CYLMenuStyle? = null
    override fun numberOfSectionsInMenu() = 1
    override fun menuNumberOfItemsInSection(section: Int) = titles.size
    override fun menuTitleForSection(section: Int) = "Section"
    override fun menuTitleForItemAtIndexPath(indexPath: CYLIndexPath) = titles[indexPath.item]
    override fun menuStyleForItemAtIndexPath(indexPath: CYLIndexPath): CYLMenuStyle? =
        if (indexPath.item == tallItem) tallStyle else null
}

/** The titles of the acceptance: the third is the widest, so it is the tag the tail control narrows; the last two are hidden. */
private val WIDE_TAIL_TITLES = listOf("Compare with the system UITabBar", "Push to a system UITabBarController",
    "Push to another CYLFlatDesignTabBarController", "Hidden one", "Hidden two")

/** A title far wider than any list width the expanded-tail test tries, so its tag fills a row of its own. */
private val FULL_ROW_TITLE = "Tag 01 ".repeat(200)

/**
 * The tail fold control only appears when the tags need more than defaultVisibleRows rows (iOS CYLTagListFoldingTests,
 * HarmonyOS TagListTailFold.test.ets).
 */
@RunWith(RobolectricTestRunner::class)
@GraphicsMode(GraphicsMode.Mode.NATIVE)
class CYLTagListTailFoldTest {

    private fun frames() = shadowOf(Looper.getMainLooper()).idleFor(Duration.ofMillis(100))

    private fun makeList(count: Int): CYLTagListView {
        val activity = Robolectric.buildActivity(Activity::class.java).setup().get()
        val list = CYLTagListView(activity)
        list.usePlainSections()
        list.menuDataSource = CYLTailFoldSource(count)
        list.showsSectionHeaders = false
        list.defaultVisibleRows = 2
        list.foldControl = CYLMenuFoldControl.foldControlWithPosition(CYLMenuFoldControlPosition.TAIL, CYLMenuFoldControlContent.CYLMenuFoldControlContentIcon)
        activity.setContentView(FrameLayout(activity).apply { addView(list, FrameLayout.LayoutParams(FrameLayout.LayoutParams.MATCH_PARENT, FrameLayout.LayoutParams.WRAP_CONTENT)) })
        list.reloadMenuData()
        frames()
        return list
    }

    private fun descendants(view: View): List<View> =
        if (view is ViewGroup) (0 until view.childCount).flatMap { val child = view.getChildAt(it); listOf(child) + descendants(child) } else emptyList()

    private fun foldCells(list: CYLTagListView) = descendants(list).filterIsInstance<CYLTagFoldCell>()

    private fun tagCellCount(list: CYLTagListView) = generateSequence(0) { it + 1 }.takeWhile { list.tagButtonAtIndexPath(CYLIndexPath(it, 0)) != null }.count()

    /** Tags in reading order, then the fold cell: it is the last item. */
    private fun assertFoldCellIsLast(list: CYLTagListView, tags: Int) {
        assertEquals(tags, tagCellCount(list))
        val folds = foldCells(list)
        assertEquals(1, folds.size)
        val fold = folds[0]
        val last = list.tagButtonAtIndexPath(CYLIndexPath(tags - 1, 0))!!.parent as View
        assertTrue("the fold cell follows the last tag", fold.top > last.top || (fold.top == last.top && fold.left > last.left))
    }

    @Test
    fun noSectionCanFoldBeforeTheListKnowsItsWidth() {
        val activity = Robolectric.buildActivity(Activity::class.java).setup().get()
        val list = CYLTagListView(activity)
        list.menuDataSource = CYLTailFoldSource(TAGS_IN_TWO_ROWS)
        list.defaultVisibleRows = 2
        list.foldControl = CYLMenuFoldControl.foldControlWithPosition(CYLMenuFoldControlPosition.HEADER_TRAILING, CYLMenuFoldControlContent.CYLMenuFoldControlContentIcon)
        list.reloadMenuData()
        // Not attached, no width: every tag would be a row of its own (6 rows), which is no layout.
        assertFalse(list.canFoldSection(0))
    }

    @Test
    fun hasNoFoldCellWhenTheTagsFitInFewerRowsThanDefaultVisibleRows() {
        val list = makeList(TAGS_IN_ONE_ROW)
        assertEquals(1, list.numberOfRowsInSection(0))
        assertFalse(list.canFoldSection(0))
        assertEquals(TAGS_IN_ONE_ROW, list.numberOfVisibleItemsInSection(0))
        assertEquals(TAGS_IN_ONE_ROW, tagCellCount(list))
        assertTrue("no fold cell", foldCells(list).isEmpty())
    }

    @Test
    fun hasNoFoldCellWhenTheTagsFitExactlyDefaultVisibleRows() {
        val list = makeList(TAGS_IN_TWO_ROWS)
        assertEquals(2, list.numberOfRowsInSection(0))
        assertFalse(list.canFoldSection(0))
        assertEquals(TAGS_IN_TWO_ROWS, list.numberOfVisibleItemsInSection(0))
        assertEquals(TAGS_IN_TWO_ROWS, tagCellCount(list))
        assertTrue("no fold cell", foldCells(list).isEmpty())
    }

    @Test
    fun endsWithTheFoldCellWhenTheTagsNeedOneRowMoreThanDefaultVisibleRows() {
        val list = makeList(TAGS_IN_THREE_ROWS)
        assertEquals(3, list.numberOfRowsInSection(0))
        assertTrue(list.canFoldSection(0))
        assertFalse(list.isSectionExpanded(0))
        val visible = list.numberOfVisibleItemsInSection(0)
        assertTrue(visible < TAGS_IN_THREE_ROWS)
        assertFoldCellIsLast(list, visible)
        list.setExpanded(true, 0, false)
        frames()
        assertTrue(list.isSectionExpanded(0))
        assertEquals(TAGS_IN_THREE_ROWS, list.numberOfVisibleItemsInSection(0))
        assertFoldCellIsLast(list, TAGS_IN_THREE_ROWS)
        list.setExpanded(false, 0, false)
        frames()
        assertFalse(list.isSectionExpanded(0))
        assertEquals(visible, list.numberOfVisibleItemsInSection(0))
        assertFoldCellIsLast(list, visible)
    }

    @Test
    fun theFoldCellIsRoundByDefaultAndAsWideAsTheMinimumWhenThatIsLarger() {
        val list = makeList(TAGS_IN_THREE_ROWS)
        val cell = foldCells(list)[0]
        assertEquals(cell.height, cell.width)
        val wider = list.foldControl!!.copy().apply { minimumWidth = 100f }
        list.foldControl = wider
        list.reloadMenuData()
        frames()
        val widened = foldCells(list)[0]
        assertEquals(Math.round(100f * list.resources.displayMetrics.density), widened.width)
    }

    /** A list of `titles` in one section with the tail control; `defaultVisibleRows` 99 while the widths are measured. */
    private fun makeTitledList(titles: List<String>, wraps: Boolean = false, controlMinimum: Float? = null, tallItem: Int = -1,
                               tallHeight: Float = 0f, spacing: Float? = null): CYLTagListView {
        val activity = Robolectric.buildActivity(Activity::class.java).setup().get()
        val list = CYLTagListView(activity)
        list.usePlainSections()
        val source = CYLTitledFoldSource(titles)
        list.menuDataSource = source
        list.showsSectionHeaders = false
        list.defaultVisibleRows = 99
        list.style!!.titleMaxLines = if (wraps) CYLTagTitleMaxLines.UNLIMITED else CYLTagTitleMaxLines.SINGLE
        if (spacing != null) list.style!!.interitemSpacing = spacing
        if (tallItem >= 0) {
            source.tallItem = tallItem
            source.tallStyle = list.style!!.copy().apply { itemHeight = tallHeight }
        }
        val control = CYLMenuFoldControl.foldControlWithPosition(CYLMenuFoldControlPosition.TAIL, CYLMenuFoldControlContent.CYLMenuFoldControlContentIcon)
        list.foldControl = if (controlMinimum == null) control else control.copy().apply { minimumWidth = controlMinimum }
        activity.setContentView(FrameLayout(activity).apply { addView(list, FrameLayout.LayoutParams(4000, FrameLayout.LayoutParams.WRAP_CONTENT)) })
        list.reloadMenuData()
        frames()
        return list
    }

    /** Sets the list's width (px) and lays it out. */
    private fun resize(list: CYLTagListView, widthPx: Int) {
        list.layoutParams = FrameLayout.LayoutParams(widthPx, FrameLayout.LayoutParams.WRAP_CONTENT)
        list.requestLayout()
        frames()
    }

    private fun tagFrame(list: CYLTagListView, item: Int): View = list.tagButtonAtIndexPath(CYLIndexPath(item, 0))!!.parent as View

    private fun tagWidth(list: CYLTagListView, item: Int): Int = (list.tagButtonAtIndexPath(CYLIndexPath(item, 0))?.parent as? View)?.width ?: 0

    /**
     * Sets the list to the narrowest width at which the tag at `item` keeps its natural width, plus 8 px: the content is just
     * wide enough for that tag, not for it and the tail control. Then the fold is shown (`defaultVisibleRows` 3). Returns the
     * tag's natural width (px).
     */
    private fun fitTagAtItem(list: CYLTagListView, item: Int): Int {
        resize(list, 4000)
        val natural = tagWidth(list, item)
        var low = 0
        var high = 4000
        while (low < high) {
            val middle = (low + high) / 2
            resize(list, middle)
            if (tagWidth(list, item) >= natural) high = middle else low = middle + 1
        }
        list.defaultVisibleRows = 3
        list.reloadMenuData()
        resize(list, low + 8)
        return natural
    }

    /** Three wide titles, then two hidden: the last shown tag is narrowed, the control stays on its row, and expanding restores it. */
    @Test
    fun theTailFoldCellTrailsAWideLastTagAndTheLastTagTruncates() {
        for (wraps in listOf(false, true)) {
            val list = makeTitledList(WIDE_TAIL_TITLES, wraps = wraps)
            val natural = fitTagAtItem(list, 2)
            assertTrue("collapsed, wraps $wraps", list.canFoldSection(0))
            assertEquals("three shown, wraps $wraps", 3, list.numberOfVisibleItemsInSection(0))
            val tag = tagFrame(list, 2)
            val fold = foldCells(list).single()
            assertEquals("three rows, wraps $wraps", 3, (0..2).map { tagFrame(list, it).top }.plus(fold.top).distinct().size)
            assertEquals("the control trails the third tag, wraps $wraps", tag.top, fold.top)
            assertTrue("the third tag is narrowed, wraps $wraps", tag.width < natural)
            assertTrue("the control clears the tag, wraps $wraps", tag.left + tag.width <= fold.left)
            assertTrue("an icon-only control is at least as wide as high, wraps $wraps", fold.width >= fold.height)
            assertEquals("heightThatFitsWidth is the laid-out height, wraps $wraps", list.contentHeight,
                list.heightThatFitsWidth(list.width / list.resources.displayMetrics.density), 1f)
            list.setExpanded(true, 0, false)
            frames()
            assertEquals("expanded, the tag has its full width, wraps $wraps", natural, tagFrame(list, 2).width)
        }
    }

    /**
     * A tall last tag (its own 52 px height, set by style) is narrowed beside the control: its row is as high as the tag, and the
     * control is as wide as that row is high (the control's round width).
     */
    @Test
    fun aTallNarrowedTagSetsTheRowAndTheTailFoldCellIsAsWideAsThatRowIsHigh() {
        // The first tag fills the first row, so the tall second tag is alone on the second row; the third is on a row of its own.
        val list = makeTitledList(listOf("x".repeat(40), "x".repeat(45), "Tag 02", "Tag 03"), tallItem = 1, tallHeight = 52f)
        resize(list, 4000)
        val natural = tagWidth(list, 1)
        val tallHeight = tagFrame(list, 1).height
        list.defaultVisibleRows = 2
        list.reloadMenuData()
        val density = list.resources.displayMetrics.density
        val insets = list.style!!.sectionInsets
        // The content is 3 px narrower than the tag, the spacing and the round control (as tall as the tall row) need together.
        val content = natural - 3 + list.style!!.interitemSpacing * density + tallHeight
        resize(list, Math.round(content + (insets.left + insets.right) * density))
        assertTrue("the tall tag is on the second row", tagFrame(list, 1).top > tagFrame(list, 0).top)
        val tag = tagFrame(list, 1)
        val fold = foldCells(list).single()
        assertTrue("the tall tag is narrowed", tag.width < natural)
        assertEquals("the tag keeps its tall row", tallHeight, tag.height)
        assertEquals("the cell is as high as its row", tag.height, fold.height)
        assertTrue("the cell is as wide as its row is high", fold.width >= tag.height)
        assertEquals("the cell trails the tag", tag.top, fold.top)
        assertTrue("the control clears the tag", tag.left + tag.width <= fold.left)
    }

    /** The control's minimum width is its width beside a narrowed tag, and the tag is narrowed for it. */
    @Test
    fun theTailFoldCellKeepsItsMinimumWidthBesideANarrowedTag() {
        // The first tag fills the first row (at least the 60 px minimum), so the titled second tag is alone on the second row.
        val list = makeTitledList(listOf("x".repeat(40), "x".repeat(45), "Tag 02"), controlMinimum = 60f)
        resize(list, 4000)
        val natural = tagWidth(list, 1)
        list.defaultVisibleRows = 2
        list.reloadMenuData()
        val density = list.resources.displayMetrics.density
        val insets = list.style!!.sectionInsets
        // The content is 3 px narrower than the tag, the spacing and the 60 px minimum control need together.
        val content = 60f * density + list.style!!.interitemSpacing * density + natural - 3
        resize(list, Math.round(content + (insets.left + insets.right) * density))
        assertTrue("the titled tag is on the second row", tagFrame(list, 1).top > tagFrame(list, 0).top)
        val tag = tagFrame(list, 1)
        val fold = foldCells(list).single()
        assertEquals(Math.round(60f * density), fold.width)
        assertEquals("the cell trails the tag", tag.top, fold.top)
        assertTrue("the third tag is narrowed", tag.width < natural)
        assertTrue("the control clears the tag", tag.left + tag.width <= fold.left)
    }

    /**
     * A narrowed last tag that would fit on the row before keeps its full width (the row before would hold it beside the first tag),
     * and the control goes on a row of its own at its base width.
     */
    @Test
    fun aNarrowedTagThatWouldFitOnTheRowBeforeKeepsItsWidthAndTheControlWraps() {
        // The first tag is at the control's base width (36 px); the long title is alone on the second row at 300 px content.
        val list = makeTitledList(listOf("Tag 00", "x".repeat(269), "Tag 02", "Tag 03"), controlMinimum = 36f)
        resize(list, 4000)
        val natural = tagWidth(list, 1)
        list.defaultVisibleRows = 2
        list.reloadMenuData()
        val density = list.resources.displayMetrics.density
        val insets = list.style!!.sectionInsets
        val content = 300f * density
        assertTrue("the title is too wide for the room beside the first tag", natural > content - 10f * density - 36f * density)
        assertTrue("the title fits the content", natural <= content)
        resize(list, Math.round(content + (insets.left + insets.right) * density))
        val title = tagFrame(list, 1)
        val fold = foldCells(list).single()
        assertEquals("the title keeps its full width", natural, tagWidth(list, 1))
        assertTrue("the control is on a row of its own, below the title", fold.top >= title.top + title.height)
        assertEquals("the control is at its base width", Math.round(36f * density), fold.width)
    }

    /**
     * A last tag taller than the base control is not narrowed to a room narrower than the control: its room (40 px here) is
     * less than the 52 px control, so the control goes on a row of its own at its base width and the tag keeps its width.
     */
    @Test
    fun aTallLastTagIsNotNarrowedToARoomNarrowerThanTheControl() {
        // The first tag fills the first row; the tall second tag (52 px high, 8 px spacing) is alone on the second row.
        val list = makeTitledList(listOf("x".repeat(40), "x".repeat(30), "Tag 02", "Tag 03"), tallItem = 1, tallHeight = 52f, spacing = 8f)
        resize(list, 4000)
        val natural = tagWidth(list, 1)
        val tallHeight = tagFrame(list, 1).height
        val density = list.resources.displayMetrics.density
        val base = CYLTagFoldButton.inlineSizeForFoldControl(list.foldControl!!, list.style!!, false)
        // Halfway between the base width and the tall height: the room is at least the base width and less than the round width.
        val room = (base.width * density + tallHeight) / 2
        assertTrue("the room is at least the base width", room >= base.width * density)
        assertTrue("the tag would be narrowed to the room", natural > room)
        list.defaultVisibleRows = 2
        list.reloadMenuData()
        val insets = list.style!!.sectionInsets
        val content = tallHeight + list.style!!.interitemSpacing * density + room
        resize(list, Math.round(content + (insets.left + insets.right) * density))
        val tag = tagFrame(list, 1)
        val fold = foldCells(list).single()
        assertEquals("the tall tag keeps its natural width", natural, tagWidth(list, 1))
        assertTrue("the control is on a row of its own, below the tall tag", fold.top >= tag.top + tag.height)
        assertEquals("the control is at its base width", Math.round(base.width * density), fold.width)
    }

    /** A blank tag in the last row takes no room: the last titled tag before it is narrowed, and the control stays on that row. */
    @Test
    fun aBlankTagInTheLastRowTakesNoRoomAndTheLastTitledTagIsNarrowed() {
        val titles = listOf(WIDE_TAIL_TITLES[0], WIDE_TAIL_TITLES[1], WIDE_TAIL_TITLES[2], "", WIDE_TAIL_TITLES[4])
        val list = makeTitledList(titles)
        val natural = fitTagAtItem(list, 2)
        val tag = tagFrame(list, 2)
        val fold = foldCells(list).single()
        assertEquals("three rows", 3, listOf(tagFrame(list, 0).top, tagFrame(list, 1).top, tag.top, fold.top).distinct().size)
        assertEquals("the cell trails the tag", tag.top, fold.top)
        assertTrue("the third tag is narrowed", tag.width < natural)
        assertTrue("the control clears the tag", tag.left + tag.width <= fold.left)
    }

    /** Whether the tail control is on the row of the tag at `item` (its top is that tag's top): it joined that row. */
    private fun foldJoinsTag(list: CYLTagListView, item: Int): Boolean {
        val fold = foldCells(list).singleOrNull() ?: return false
        return fold.top == tagFrame(list, item).top
    }

    /**
     * Expanded, the last tag is 52 px high (taller than the base control) and alone on its row. Beside it the control has room for its
     * base width but not its round width (the tag's height), so it goes on a row of its own, at its base width and height.
     */
    @Test
    fun anExpandedTailFoldCellThatFitsOnlyAtItsBaseWidthGoesOnItsOwnRowAtThatWidth() {
        // The second tag is wider than any width tried, so it fills a row: the tall last tag is alone on the last row.
        val list = makeTitledList(listOf("Tag 00", FULL_ROW_TITLE, "Tag 02"), tallItem = 2, tallHeight = 52f)
        list.defaultVisibleRows = 2
        list.reloadMenuData()
        list.setExpanded(true, 0, false)
        frames()
        resize(list, 4000)
        val natural = tagWidth(list, 2)
        // The narrowest list width at which the control joins the tall tag's row, at its round width.
        var low = 100
        var high = 1000
        while (low < high) {
            val middle = (low + high) / 2
            resize(list, middle)
            if (foldJoinsTag(list, 2)) high = middle else low = middle + 1
        }
        resize(list, low)
        val tallHeight = tagFrame(list, 2).height
        resize(list, low - 1)
        val baseHeight = foldCells(list).single().height
        // Halfway between the two widths: beside the tag there is room for the base width, not for the round width.
        resize(list, low - (tallHeight - baseHeight) / 2)
        val tag = tagFrame(list, 2)
        val fold = foldCells(list).single()
        val density = list.resources.displayMetrics.density
        val base = CYLTagFoldButton.inlineSizeForFoldControl(list.foldControl!!, list.style!!, true)
        assertTrue("the tall tag is taller than the base control", tag.height > fold.height)
        assertEquals("the last tag keeps its natural width", natural, tagWidth(list, 2))
        assertTrue("the control is on its own row, below the tall tag", fold.top >= tag.top + tag.height)
        assertEquals("the control is at its base width, not its round width", baseHeight, fold.width)
        assertEquals("the control is at its base height", base.height * density, fold.height.toFloat(), 1f)
        assertEquals("heightThatFitsWidth is the laid-out height", list.contentHeight,
            list.heightThatFitsWidth(list.width / density), 1f)
    }

    /**
     * A blank tag in the last row takes no room (`CYLHiddenItemWidth`). The last titled tag is too wide to narrow beside the control
     * (the room left for it is less than the base width), so it keeps its width and the control goes on a row of its own. Without the
     * blank-skip in `foldJoinsLastRow`, the blank's width (-infinity) makes the row's used width -infinity, so the model joins the
     * control to the tag's row. The laid-out frames still put the control on its own row, so only the model's height (`heightThatFitsWidth`,
     * one row shorter than the laid-out `contentHeight`) shows the mistake: the last assertion checks it.
     */
    @Test
    fun aBlankTagInTheLastRowTakesNoRoomSoTheTailFoldCellStaysOnItsOwnRowBesideAWideTag() {
        val titles = listOf(WIDE_TAIL_TITLES[0], WIDE_TAIL_TITLES[1], WIDE_TAIL_TITLES[2], "", WIDE_TAIL_TITLES[4])
        val list = makeTitledList(titles)
        list.defaultVisibleRows = 3
        list.reloadMenuData()
        val density = list.resources.displayMetrics.density
        val base = CYLTagFoldButton.inlineSizeForFoldControl(list.foldControl!!, list.style!!, false)
        val insets = list.style!!.sectionInsets
        // The tag column is 1.5 base controls wide (dp): beside the last tag there is less than a base control's width to narrow it to.
        resize(list, Math.round((1.5f * base.width + insets.left + insets.right) * density))
        // The blank tag is the fourth item: it is counted in the last row (and shown) though it has no frame.
        assertEquals(4, list.numberOfVisibleItemsInSection(0))
        val tag = tagFrame(list, 2)
        val fold = foldCells(list).single()
        assertTrue("the control is on a row of its own, below the last tag", fold.top >= tag.top + tag.height)
        assertEquals("the control is at its base width", base.width * density, fold.width.toFloat(), 1f)
        assertEquals("heightThatFitsWidth is the laid-out height", list.contentHeight,
            list.heightThatFitsWidth(list.width / density), 1f)
    }

    // Found, not fixed: no tag is narrower than the tail control, so the row capacity depends on its width.
    private val TAGS_IN_TWO_ROWS by lazy { (1..40).last { makeList(it).numberOfRowsInSection(0) <= 2 } }
    private val TAGS_IN_THREE_ROWS by lazy { TAGS_IN_TWO_ROWS + 1 }

    private companion object {
        const val TAGS_IN_ONE_ROW = 2
    }
}
