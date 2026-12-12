package com.cyl.classifymenu

import android.app.Activity
import android.os.Looper
import android.view.View
import android.view.ViewGroup
import android.widget.FrameLayout
import com.cyl.animateditem.CYLAnimatedItemView
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.Robolectric
import org.robolectric.RobolectricTestRunner
import org.robolectric.Shadows.shadowOf
import org.robolectric.annotation.GraphicsMode
import java.time.Duration

private class CYLEmptySectionSource(vararg val counts: Int) : CYLMenuDataSource {
    override fun numberOfSectionsInMenu() = counts.size
    override fun menuNumberOfItemsInSection(section: Int) = counts[section]
    override fun menuTitleForSection(section: Int) = "Section $section"
    override fun menuTitleForItemAtIndexPath(indexPath: CYLIndexPath) = "Tag %02d".format(indexPath.item)
}

/**
 * A section without items draws no board (docs/tag-section-style.md, "Round 4"), as the iOS core
 * (`CYLTagListLayout.cardAttributes(forSection:)`: the card spans the items' frames, so a section with none has no card). It is
 * a drawing rule only: the section keeps its header, its insets and the card's padding in the heights. The flat card is drawn from
 * the section frame's `card` and the glass board is a view made from it, so the tests read the frame and count the board views.
 */
@RunWith(RobolectricTestRunner::class)
@GraphicsMode(GraphicsMode.Mode.NATIVE)
class CYLTagEmptySectionBoardTest {

    private fun makeList(style: CYLMenuStyle = CYLMenuStyle.defaultStyle(), setup: (CYLTagListView) -> Unit): CYLTagListView {
        val activity = Robolectric.buildActivity(Activity::class.java).setup().get()
        val list = CYLTagListView(activity)
        list.isScrollEnabled = false
        list.style = style
        setup(list)
        activity.setContentView(FrameLayout(activity).apply { addView(list, FrameLayout.LayoutParams(WIDTH_PX, FrameLayout.LayoutParams.WRAP_CONTENT)) })
        list.reloadMenuData()
        idle()
        return list
    }

    private fun sourceList(style: CYLMenuStyle = CYLMenuStyle.defaultStyle(), headers: Boolean = false, vararg counts: Int): CYLTagListView =
        makeList(style) {
            it.showsSectionHeaders = headers
            it.menuDataSource = CYLEmptySectionSource(*counts)
        }

    private fun idle() = shadowOf(Looper.getMainLooper()).idleFor(Duration.ofMillis(100))

    private fun glass(): CYLMenuStyle = CYLMenuStyle.defaultStyle().also {
        it.backgroundStyle = CYLTagBackgroundStyle.CYLTagBackgroundStyleLiquidGlass
        it.sectionBackgroundStyle = CYLTagBackgroundStyle.CYLTagBackgroundStyleLiquidGlass
    }

    private fun tags(count: Int): List<CYLTag> = (0 until count).map { CYLTag("Tag %02d".format(it)) }

    private fun descendants(view: View): List<View> =
        if (view is ViewGroup) (0 until view.childCount).flatMap { val child = view.getChildAt(it); listOf(child) + descendants(child) } else emptyList()

    /** The glass boards in the list: glass hosts that are not tags (a tag and a fold control are `CYLTagButton`s). */
    private fun glassBoards(list: CYLTagListView): List<View> =
        descendants(list).filter { it is CYLAnimatedItemView && it !is CYLTagButton && !it.isClickable }

    /** How many glass boards a list with one filled section shows: one where the glass is drawn, none where the card is flat. */
    private fun expectedBoards(style: CYLMenuStyle): Int =
        if (style.resolvedSectionBackgroundStyle == CYLTagBackgroundStyle.CYLTagBackgroundStyleLiquidGlass) 1 else 0

    /** The height of a section without a header and without items: the insets and the card's padding, as before. */
    private fun emptySectionHeight(style: CYLMenuStyle): Float =
        style.sectionInsets.top + style.sectionContentInsets.top + style.sectionContentInsets.bottom + style.sectionInsets.bottom

    @Test
    fun aSectionWithoutItemsHasNoCardAndKeepsItsHeight() {
        val style = CYLMenuStyle.defaultStyle()
        val list = sourceList(style, false, 0)
        val frame = list.sectionFrame(0)!!
        assertNull("no card for a section without items", frame.card)
        assertEquals(emptySectionHeight(style), frame.height, 0.001f)
        assertEquals(emptySectionHeight(style), list.contentHeight, 0.5f)
        assertEquals(list.contentHeight, list.heightThatFitsWidth(WIDTH_PX.toFloat()), 0.5f)
        assertNotNull("a section with items has its card", sourceList(style, false, 3).sectionFrame(0)!!.card)
    }

    @Test
    fun onlyTheEmptySectionLosesItsCardAndTheNextSectionStaysWhereItWas() {
        val list = sourceList(CYLMenuStyle.defaultStyle(), true, 3, 0, 2)
        val first = list.sectionFrame(0)!!
        val empty = list.sectionFrame(1)!!
        val last = list.sectionFrame(2)!!
        assertNotNull(first.card)
        assertNull(empty.card)
        assertNotNull(last.card)
        // The empty section is as high as its header, the header-to-board offset of a filled section, the padding and the bottom inset.
        val style = list.style!!
        val boardOffset = last.card!!.y - last.top - last.headerHeight
        assertEquals(empty.headerHeight + boardOffset + style.sectionContentInsets.top + style.sectionContentInsets.bottom + style.sectionInsets.bottom,
            empty.height, 0.001f)
        assertEquals(empty.top + empty.height, last.top, 0.001f)
    }

    @Test
    fun aListOfNoTagsDrawsNoGlassBoard() {
        val style = glass()
        val list = makeList(style) { it.replaceTags(emptyList()) }
        assertNull(list.sectionFrame(0)!!.card)
        assertEquals(0, glassBoards(list).size)
        assertEquals(emptySectionHeight(style), list.contentHeight, 0.5f)
    }

    @Test
    fun theBoardFollowsTheTagsWhenTheyArriveAndLeave() {
        val style = glass()
        val list = makeList(style) { it.replaceTags(emptyList()) }
        list.replaceTags(tags(3))
        idle()
        assertNotNull(list.sectionFrame(0)!!.card)
        assertEquals(expectedBoards(style), glassBoards(list).size)
        list.replaceTags(emptyList())
        idle()
        assertNull(list.sectionFrame(0)!!.card)
        assertEquals(0, glassBoards(list).size)
        list.removeAllTags()
        idle()
        assertNull(list.sectionFrame(0)!!.card)
    }

    private companion object {
        const val WIDTH_PX = 320
    }
}
