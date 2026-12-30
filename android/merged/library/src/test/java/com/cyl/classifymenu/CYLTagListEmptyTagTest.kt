package com.cyl.classifymenu

import android.app.Activity
import android.graphics.drawable.ColorDrawable
import android.os.Looper
import android.widget.FrameLayout
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.Robolectric
import org.robolectric.RobolectricTestRunner
import org.robolectric.Shadows.shadowOf
import org.robolectric.annotation.GraphicsMode
import java.time.Duration

/** A tag with no title and nothing else to show is not displayed; the others keep their index paths. */
@RunWith(RobolectricTestRunner::class)
@GraphicsMode(GraphicsMode.Mode.NATIVE)
class CYLTagListEmptyTagTest {

    private fun makeList(tags: List<CYLTag>, width: Int = FrameLayout.LayoutParams.MATCH_PARENT): CYLTagListView {
        val activity = Robolectric.buildActivity(Activity::class.java).setup().get()
        val list = CYLTagListView(activity)
        list.isScrollEnabled = false
        list.addTags(tags)
        activity.setContentView(FrameLayout(activity).apply { addView(list, FrameLayout.LayoutParams(width, FrameLayout.LayoutParams.WRAP_CONTENT)) })
        list.reloadMenuData()
        shadowOf(Looper.getMainLooper()).idleFor(Duration.ofMillis(100))
        return list
    }

    private fun button(list: CYLTagListView, item: Int) = list.tagButtonAtIndexPath(CYLIndexPath(item, 0))

    private fun left(list: CYLTagListView, item: Int): Int = IntArray(2).also { button(list, item)!!.getLocationOnScreen(it) }[0]

    @Test
    fun emptyTagsTakeNoRoomAndKeepTheOthersIndexes() {
        val list = makeList(listOf(CYLTag(""), CYLTag("First"), CYLTag(""), CYLTag("Second"), CYLTag("")))
        val without = makeList(listOf(CYLTag("First"), CYLTag("Second")))

        listOf(0, 2, 4).forEach { assertNull(button(list, it)) }
        assertEquals(left(without, 0), left(list, 1))
        assertEquals(left(without, 1), left(list, 3))
        assertEquals(without.heightThatFitsWidth(320f), list.heightThatFitsWidth(320f), 0f)
    }

    @Test
    fun aLeadingEmptyTagDoesNotLetTheFoldControlHideTheOnlyShownTag() {
        // A list narrower than the first shown tag and the fold cell together: they cannot share a row.
        val list = makeList(listOf(CYLTag(""), CYLTag("W".repeat(20)), CYLTag("Second")), width = 90)
        list.defaultVisibleRows = 1
        list.foldControl = CYLMenuFoldControl.foldControlWithPosition(CYLMenuFoldControlPosition.TAIL, CYLMenuFoldControlContent.CYLMenuFoldControlContentIcon)
        list.reloadMenuData()
        shadowOf(Looper.getMainLooper()).idleFor(Duration.ofMillis(100))

        assertTrue(list.canFoldSection(0))
        assertEquals(2, list.numberOfVisibleItemsInSection(0))
        assertNotNull(button(list, 1))
        assertNull(button(list, 2))
    }

    @Test
    fun aDeletableBlankTagIsNotDisplayed() {
        val list = makeList(listOf(CYLTag("").apply { isDeletable = true }, CYLTag("Kept").apply { isDeletable = true }))

        assertNull(button(list, 0))
        assertNotNull(button(list, 1))
    }

    @Test
    fun editingShowsADeletableBlankTagAndNotOneThatCannotBeDeleted() {
        val list = makeList(listOf(CYLTag("").apply { isDeletable = true }, CYLTag("Kept"), CYLTag("")))
        fun edit(editing: Boolean) {
            list.setEditing(editing, false)
            shadowOf(Looper.getMainLooper()).idleFor(Duration.ofMillis(100))
        }

        edit(true)
        assertNotNull(button(list, 0))
        assertNull(button(list, 2))
        edit(false)
        assertNull(button(list, 0))
        assertNotNull(button(list, 1))
    }

    @Test
    fun editingShowsNoBlankTagOfADataSourceThatDoesNotSayItIsDeletable() {
        val list = makeList(emptyList())
        list.menuDataSource = CYLSilentSource(listOf("", "Kept"))
        list.showsSectionHeaders = false
        list.reloadMenuData()
        list.setEditing(true, false)
        shadowOf(Looper.getMainLooper()).idleFor(Duration.ofMillis(100))

        assertNull(button(list, 0))
        assertNotNull(button(list, 1))
    }

    @Test
    fun aTagWithAnIconADotOrASpaceIsDisplayed() {
        val icon = CYLTag("").apply { image = ColorDrawable(0).apply { setBounds(0, 0, 10, 10) } }
        val dot = CYLTag("").apply { badgeValue = "" }
        val list = makeList(listOf(icon, dot, CYLTag(" ")))

        (0..2).forEach { assertNotNull(button(list, it)) }
    }
}

/** Says nothing about deleting: editing lets every item be deleted, but shows no blank one. */
private class CYLSilentSource(private val titles: List<String>) : CYLMenuDataSource {
    override fun numberOfSectionsInMenu() = 1
    override fun menuNumberOfItemsInSection(section: Int) = titles.size
    override fun menuTitleForSection(section: Int) = "Section"
    override fun menuTitleForItemAtIndexPath(indexPath: CYLIndexPath) = titles[indexPath.item]
}
