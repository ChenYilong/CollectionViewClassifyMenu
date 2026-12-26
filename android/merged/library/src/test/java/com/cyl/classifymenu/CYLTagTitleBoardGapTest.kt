package com.cyl.classifymenu

import android.app.Activity
import android.content.pm.ApplicationInfo
import android.graphics.drawable.ColorDrawable
import android.os.Looper
import android.view.View
import android.widget.FrameLayout
import android.widget.TextView
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.Robolectric
import org.robolectric.RobolectricTestRunner
import org.robolectric.Shadows.shadowOf
import org.robolectric.annotation.GraphicsMode
import java.time.Duration

private class CYLTitleBoardGapSource(vararg counts: Int) : CYLMenuDataSource {
    val sections = counts.map { count -> (0 until count).map { "Tag %02d".format(it) } }
    override fun numberOfSectionsInMenu() = sections.size
    override fun menuNumberOfItemsInSection(section: Int) = sections[section].size
    override fun menuTitleForSection(section: Int) = "Section $section"
    override fun menuTitleForItemAtIndexPath(indexPath: CYLIndexPath) = sections[indexPath.section][indexPath.item]
}

/**
 * The list title is the header of the board below it (docs/tag-section-style.md): with a title, a first section that shows no
 * header and the default look (`insetGrouped`, no header divider), the board follows the title's text as closely as it follows
 * a section header's text. Every other case keeps the title area (a tag-high box with 10 above and 10 below) and the section's
 * top inset. Expectations are written relative to the line heights the list itself measures (Robolectric's can be fake).
 */
@RunWith(RobolectricTestRunner::class)
@GraphicsMode(GraphicsMode.Mode.NATIVE)
class CYLTagTitleBoardGapTest {

    private fun makeList(
        style: CYLMenuStyle, title: String? = TITLE, headers: Boolean = false, counts: IntArray = intArrayOf(6), rtl: Boolean = false,
        setup: (CYLTagListView) -> Unit = {},
    ): CYLTagListView {
        val activity = Robolectric.buildActivity(Activity::class.java).setup().get()
        if (rtl) activity.applicationInfo.flags = activity.applicationInfo.flags or ApplicationInfo.FLAG_SUPPORTS_RTL
        val list = CYLTagListView(activity)
        if (rtl) list.layoutDirection = View.LAYOUT_DIRECTION_RTL
        list.isScrollEnabled = false
        list.style = style
        list.showsSectionHeaders = headers
        list.menuDataSource = CYLTitleBoardGapSource(*counts)
        list.title = title
        setup(list)
        activity.setContentView(FrameLayout(activity).apply { addView(list, FrameLayout.LayoutParams(WIDTH_PX, FrameLayout.LayoutParams.WRAP_CONTENT)) })
        list.reloadMenuData()
        idle()
        return list
    }

    private fun idle() = shadowOf(Looper.getMainLooper()).idleFor(Duration.ofMillis(100))

    private fun ceil(value: Float): Float = Math.ceil(value.toDouble()).toFloat()

    private fun divider(): CYLMenuStyle = CYLMenuStyle().also { it.headerSeparatorStyle = CYLHeaderSeparatorStyle.CYLHeaderSeparatorStyleLine }

    private fun glass(): CYLMenuStyle = CYLMenuStyle.defaultStyle().also {
        it.backgroundStyle = CYLTagBackgroundStyle.CYLTagBackgroundStyleLiquidGlass
        it.sectionBackgroundStyle = CYLTagBackgroundStyle.CYLTagBackgroundStyleLiquidGlass
    }

    /** The top of `view` in the list's coordinates, px (dp at the test density 1). */
    private fun yInList(list: CYLTagListView, view: View): Float {
        val own = IntArray(2).also { list.getLocationOnScreen(it) }
        val other = IntArray(2).also { view.getLocationOnScreen(it) }
        return (other[1] - own[1]).toFloat()
    }

    private fun descendants(view: View): List<View> =
        if (view is android.view.ViewGroup) (0 until view.childCount).flatMap { val child = view.getChildAt(it); listOf(child) + descendants(child) } else emptyList()

    /** The top of the first section's board in the list's coordinates: one card padding above its first tag. */
    private fun boardTop(list: CYLTagListView, section: Int = 0): Float =
        yInList(list, list.tagButtonAtIndexPath(CYLIndexPath(0, section))!!.parent as View) - CYLSectionStyleMetrics.CARD_PADDING

    private fun titleLine(list: CYLTagListView): Float = ceil(CYLTagButton.fontLineHeight(list.titleStyle!!.titleFontForState(CYLControlState.NORMAL)))

    private fun titleBox(list: CYLTagListView): Float = ceil(CYLTagButton.heightForStyle(list.titleStyle!!))

    /** The bottom of the title's text: the text is centred in the title's box. */
    private fun titleTextBottom(list: CYLTagListView): Float = list.titleView.top + list.titleView.height / 2f + titleLine(list) / 2

    /** The distance from the bottom of a section header's text (centred in its block) to that section's board. */
    private fun headerTextToBoard(list: CYLTagListView, section: Int): Float {
        val label = descendants(list).filterIsInstance<TextView>().first { it.text == "Section $section" }
        val line = ceil(CYLTagButton.fontLineHeight(list.style!!.headerFontForTraitCollection()))
        return boardTop(list, section) - (yInList(list, label) + label.height / 2f + line / 2)
    }

    /** The old title area: the box and [TITLE_INSET] above and below it. */
    private fun oldTitleHeight(list: CYLTagListView): Float = titleBox(list) + 2 * TITLE_INSET

    /** What the fix removes: the rest of the old space below the title's text, and the section's top inset down to the header spacing. */
    private fun removedSpace(list: CYLTagListView): Float {
        val slack = (titleBox(list) - titleLine(list)) / 2
        return TITLE_INSET + slack - CYLSectionStyleMetrics.HEADER_BOARD_TITLE_PADDING / 2 +
            list.style!!.sectionInsets.top - CYLSectionStyleMetrics.HEADER_BOARD_SPACING
    }

    private fun assertMeasuredAsLaidOut(list: CYLTagListView) {
        assertEquals(list.contentHeight, list.heightThatFitsWidth(WIDTH_PX.toFloat()), 0.5f)
        assertEquals("wrap content is the content height", list.contentHeight, list.height.toFloat(), 1f)
    }

    /** The unchanged geometry: the title's box 10 below the top, the list 10 below the box, the first section as without a title. */
    private fun assertOldGeometry(list: CYLTagListView, untitled: CYLTagListView) {
        assertEquals(TITLE_INSET, list.titleView.top.toFloat(), 0.5f)
        assertEquals(titleBox(list), list.titleView.height.toFloat(), 0.5f)
        assertEquals(oldTitleHeight(list), list.contentHeight - untitled.contentHeight, 0.5f)
        if (list.tagButtonAtIndexPath(CYLIndexPath(0, 0)) != null) {
            assertEquals(oldTitleHeight(list), boardTop(list) - boardTop(untitled), 1f)
        }
        assertEquals(untitled.sectionFrame(0)?.card, list.sectionFrame(0)?.card)
        assertMeasuredAsLaidOut(list)
    }

    @Test
    fun theTitleIsAsCloseToTheBoardAsASectionHeader() {
        val list = makeList(CYLMenuStyle())
        val headed = makeList(CYLMenuStyle(), title = null, headers = true)
        val expected = CYLSectionStyleMetrics.HEADER_BOARD_TITLE_PADDING / 2 + CYLSectionStyleMetrics.HEADER_BOARD_SPACING
        assertEquals("a section header's text to its board", expected, headerTextToBoard(headed, 0), 1f)
        assertEquals("the title's text to the board", expected, boardTop(list) - titleTextBottom(list), 1f)
        assertEquals(headerTextToBoard(headed, 0), boardTop(list) - titleTextBottom(list), 1f)
        // The board is the header spacing below the list's top, as below a header.
        assertEquals(CYLSectionStyleMetrics.HEADER_BOARD_SPACING, list.sectionFrame(0)!!.card!!.y, 0.001f)
        // The title's own box does not move or change.
        assertEquals(TITLE_INSET, list.titleView.top.toFloat(), 0.5f)
        assertEquals(titleBox(list), list.titleView.height.toFloat(), 0.5f)
        val label = list.titleLabel
        assertEquals("the title's text is centred in its box", yInList(list, list.titleView) + list.titleView.height / 2f, yInList(list, label) + label.height / 2f, 1f)
        assertMeasuredAsLaidOut(list)
    }

    @Test
    fun theDefaultGlassStyleAndATagListGetTheShortGap() {
        // What the reporting example does: the default style with the two Liquid Glass backgrounds, a title and replaceTags.
        val activity = Robolectric.buildActivity(Activity::class.java).setup().get()
        val list = CYLTagListView(activity)
        list.isScrollEnabled = false
        list.style = glass()
        list.title = TITLE
        list.setTagsWithTitles(listOf("One", "Two", "Three"))
        activity.setContentView(FrameLayout(activity).apply { addView(list, FrameLayout.LayoutParams(WIDTH_PX, FrameLayout.LayoutParams.WRAP_CONTENT)) })
        list.reloadMenuData()
        idle()
        val expected = CYLSectionStyleMetrics.HEADER_BOARD_TITLE_PADDING / 2 + CYLSectionStyleMetrics.HEADER_BOARD_SPACING
        assertEquals(expected, boardTop(list) - titleTextBottom(list), 1f)
        assertEquals(CYLSectionStyleMetrics.HEADER_BOARD_SPACING, list.sectionFrame(0)!!.card!!.y, 0.001f)
        assertMeasuredAsLaidOut(list)
    }

    /** A first header whose title wraps must settle: the header height and the title area must not keep re-laying each other out. */
    @Test
    fun aWrappingFirstHeaderDoesNotLoopTheLayout() {
        val activity = Robolectric.buildActivity(Activity::class.java).setup().get()
        val list = CYLTagListView(activity)
        list.isScrollEnabled = false
        list.showsSectionHeaders = true
        list.menuDataSource = object : CYLMenuDataSource by CYLTitleBoardGapSource(6) {
            override fun menuTitleForSection(section: Int) = "A section title long enough to wrap onto several lines ".repeat(3)
        }
        list.title = TITLE
        activity.setContentView(FrameLayout(activity).apply { addView(list, FrameLayout.LayoutParams(WIDTH_PX, FrameLayout.LayoutParams.WRAP_CONTENT)) })
        list.reloadMenuData()
        idle()
        val height = list.height
        idle()
        assertTrue("the layout settled", !list.isLayoutRequested)
        assertEquals(height, list.height)
        assertMeasuredAsLaidOut(list)
    }

    @Test
    fun theContentHeightShrinksByExactlyTheRemovedSpace() {
        val list = makeList(CYLMenuStyle(), counts = intArrayOf(6, 3))
        // The same list with the divider on keeps the old title area and the old inset (no header is shown, so nothing else differs).
        val old = makeList(divider(), counts = intArrayOf(6, 3))
        assertTrue(removedSpace(list) > 0f)
        assertEquals(removedSpace(list), old.contentHeight - list.contentHeight, 0.5f)
        assertEquals(removedSpace(list), boardTop(old) - boardTop(list), 1f)
        // Only the first section moves up: the second one keeps the section's top inset, and its distance to the first.
        val second = list.sectionFrame(1)!!
        assertEquals(second.top + list.style!!.sectionInsets.top, second.card!!.y, 0.001f)
        assertEquals(old.sectionFrame(1)!!.top - old.sectionFrame(0)!!.card!!.maxY, second.top - list.sectionFrame(0)!!.card!!.maxY, 0.001f)
        assertMeasuredAsLaidOut(list)
        assertMeasuredAsLaidOut(old)
    }

    @Test
    fun aTallerTitleBoxLeavesTheSameDistance() {
        // The text is centred in a box much taller than its line: the list starts inside the box's empty lower part.
        val tall: (CYLTagListView) -> Unit = { it.titleStyle = CYLTagListView.defaultTitleStyle().also { style -> style.itemHeight = TALL_TITLE_BOX } }
        val list = makeList(CYLMenuStyle(), setup = tall)
        assertEquals(TALL_TITLE_BOX, list.titleView.height.toFloat(), 0.5f)
        val expected = CYLSectionStyleMetrics.HEADER_BOARD_TITLE_PADDING / 2 + CYLSectionStyleMetrics.HEADER_BOARD_SPACING
        assertEquals(expected, boardTop(list) - titleTextBottom(list), 1f)
        assertEquals(removedSpace(list), makeList(divider(), setup = tall).contentHeight - list.contentHeight, 0.5f)
        assertMeasuredAsLaidOut(list)
    }

    @Test
    fun aHeaderDividerKeepsTheOldGeometry() {
        assertOldGeometry(makeList(divider()), makeList(divider(), title = null))
    }

    @Test
    fun thePlainStyleKeepsTheOldGeometry() {
        val list = makeList(CYLMenuStyle.plainSectionStyle())
        val untitled = makeList(CYLMenuStyle.plainSectionStyle(), title = null)
        assertOldGeometry(list, untitled)
        assertNull(list.sectionFrame(0)!!.card)
    }

    @Test
    fun aFirstSectionWithItsOwnHeaderKeepsTheOldGeometry() {
        val list = makeList(CYLMenuStyle(), headers = true)
        val untitled = makeList(CYLMenuStyle(), title = null, headers = true)
        assertOldGeometry(list, untitled)
        val frame = list.sectionFrame(0)!!
        assertEquals(frame.headerHeight + CYLSectionStyleMetrics.HEADER_BOARD_SPACING, frame.card!!.y, 0.001f)
    }

    @Test
    fun aHeaderFoldControlWithoutHeaderTitlesKeepsTheOldGeometry() {
        val fold = CYLMenuFoldControl.foldControlWithPosition(CYLMenuFoldControlPosition.HEADER_TRAILING, CYLMenuFoldControlContent.CYLMenuFoldControlContentIconAndTitle)
        val setup: (CYLTagListView) -> Unit = {
            it.defaultVisibleRows = 1
            it.foldControl = fold
        }
        val list = makeList(CYLMenuStyle(), counts = intArrayOf(TAGS_IN_TWO_ROWS), setup = setup)
        val untitled = makeList(CYLMenuStyle(), title = null, counts = intArrayOf(TAGS_IN_TWO_ROWS), setup = setup)
        assertTrue("the fold control gives the first section a header", list.sectionFrame(0)!!.headerHeight > 0f)
        assertOldGeometry(list, untitled)
    }

    @Test
    fun aTitleImageWithoutTextKeepsTheOldGeometry() {
        val image: (CYLTagListView) -> Unit = { it.titleImage = ColorDrawable(android.graphics.Color.RED) }
        val list = makeList(CYLMenuStyle(), title = null, setup = image)
        assertEquals(View.VISIBLE, list.titleView.visibility)
        assertOldGeometry(list, makeList(CYLMenuStyle(), title = null))
    }

    @Test
    fun aTitleStyleThatStacksTheIconAndTheTextKeepsTheOldGeometry() {
        // The text is not centred in a stacked title's box, so the rule that measures from the centred text is not applied.
        val stacked: (CYLTagListView) -> Unit = {
            it.titleStyle = CYLTagListView.defaultTitleStyle().also { style -> style.imagePlacement = CYLTagImagePlacement.CYLTagImagePlacementTop }
            it.titleImage = ColorDrawable(android.graphics.Color.RED)
        }
        val list = makeList(CYLMenuStyle(), setup = stacked)
        assertTrue(list.titleStyle!!.imagePlacement.isVertical)
        assertOldGeometry(list, makeList(CYLMenuStyle(), title = null, setup = { it.titleStyle = list.titleStyle }))
    }

    @Test
    fun aListWithoutSectionsKeepsTheOldTitleArea() {
        val list = makeList(CYLMenuStyle(), counts = intArrayOf())
        val untitled = makeList(CYLMenuStyle(), title = null, counts = intArrayOf())
        assertOldGeometry(list, untitled)
    }

    @Test
    fun aTitleImageNextToTheTextKeepsTheBoxAndGetsTheShortGap() {
        val image: (CYLTagListView) -> Unit = { it.titleImage = ColorDrawable(android.graphics.Color.RED) }
        val list = makeList(CYLMenuStyle(), setup = image)
        val old = makeList(divider(), setup = image)
        assertEquals(old.titleView.top, list.titleView.top)
        assertEquals(old.titleView.height, list.titleView.height)
        assertEquals(old.titleView.left, list.titleView.left)
        assertEquals(old.titleView.width, list.titleView.width)
        assertEquals(removedSpace(list), old.contentHeight - list.contentHeight, 0.5f)
    }

    @Test
    fun theTitlePositionAndTheDirectionOnlyMoveTheTitleSideways() {
        val leading = makeList(CYLMenuStyle())
        for (rtl in listOf(false, true)) {
            for (position in CYLMenuTitlePosition.values()) {
                val setup: (CYLTagListView) -> Unit = { it.titlePosition = position }
                val list = makeList(CYLMenuStyle(), rtl = rtl, setup = setup)
                val old = makeList(divider(), rtl = rtl, setup = setup)
                val name = "$position rtl=$rtl"
                // The title's frame is the old one (x, y, width, height); the list below it gets the short gap.
                assertEquals(name, old.titleView.left, list.titleView.left)
                assertEquals(name, old.titleView.width, list.titleView.width)
                assertEquals(name, old.titleView.top, list.titleView.top)
                assertEquals(name, old.titleView.height, list.titleView.height)
                assertEquals(name, leading.contentHeight, list.contentHeight, 0.5f)
                assertEquals(name, boardTop(leading), boardTop(list), 0.5f)
            }
        }
        val centred = makeList(CYLMenuStyle()) { it.titlePosition = CYLMenuTitlePosition.CYLMenuTitlePositionTopCenter }
        assertEquals((WIDTH_PX - centred.titleView.width) / 2, centred.titleView.left)
        assertEquals(CYLMenuStyle().sectionInsets.left, leading.titleView.left.toFloat(), 0.5f)
        val mirrored = makeList(CYLMenuStyle(), rtl = true)
        assertEquals(WIDTH_PX - CYLMenuStyle().sectionInsets.left, mirrored.titleView.right.toFloat(), 0.5f)
    }

    @Test
    fun settingAndClearingTheTitleAfterLayoutMovesTheBoard() {
        val list = makeList(CYLMenuStyle(), title = null)
        val inset = list.style!!.sectionInsets.top
        val untitledHeight = list.contentHeight
        assertEquals(inset, list.sectionFrame(0)!!.card!!.y, 0.001f)
        list.title = TITLE
        idle()
        assertEquals(CYLSectionStyleMetrics.HEADER_BOARD_SPACING, list.sectionFrame(0)!!.card!!.y, 0.001f)
        assertEquals(untitledHeight + oldTitleHeight(list) - removedSpace(list), list.contentHeight, 0.5f)
        assertMeasuredAsLaidOut(list)
        list.title = null
        idle()
        assertEquals(inset, list.sectionFrame(0)!!.card!!.y, 0.001f)
        assertEquals(untitledHeight, list.contentHeight, 0.5f)
        assertMeasuredAsLaidOut(list)
        // Showing the headers again gives the title its old area back.
        list.title = TITLE
        list.showsSectionHeaders = true
        list.reloadMenuData()
        idle()
        val frame = list.sectionFrame(0)!!
        val card = frame.card!!
        assertEquals(frame.headerHeight + CYLSectionStyleMetrics.HEADER_BOARD_SPACING, card.y, 0.001f)
        assertEquals(TITLE_INSET + titleBox(list) + TITLE_INSET, yInList(list, list.tagButtonAtIndexPath(CYLIndexPath(0, 0))!!.parent as View) - card.y - CYLSectionStyleMetrics.CARD_PADDING, 1f)
        assertMeasuredAsLaidOut(list)
    }

    private companion object {
        const val WIDTH_PX = 320
        const val TAGS_IN_TWO_ROWS = 16
        const val TITLE = "Self-check"
        const val TALL_TITLE_BOX = 60f
        /** The title area's inset above and below the title's box (`TITLE_VERTICAL_INSET` in CYLTagListView.kt). */
        const val TITLE_INSET = 10f
    }
}
