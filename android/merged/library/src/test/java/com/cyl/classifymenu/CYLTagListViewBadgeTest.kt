package com.cyl.classifymenu

import android.app.Activity
import android.graphics.Bitmap
import android.graphics.Color
import android.graphics.drawable.BitmapDrawable
import android.os.Looper
import android.view.View
import android.view.View.MeasureSpec
import android.widget.FrameLayout
import com.cyl.tabbar.CYLBadgeAttributeKey
import com.cyl.tabbar.cylBadgeState
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.Robolectric
import org.robolectric.RobolectricTestRunner
import org.robolectric.Shadows.shadowOf
import org.robolectric.annotation.GraphicsMode
import java.time.Duration

/**
 * A tag list's per-item badge (iOS `menuBadgeValueForItem(at:)` / `menuBadgeAttributesForItem(at:)`, configuration keys
 * `badgeValue` / `badgeAttributes`): drawn by CYLBadge, with room in the list's layout.
 */
@RunWith(RobolectricTestRunner::class)
@GraphicsMode(GraphicsMode.Mode.NATIVE)
class CYLTagListViewBadgeTest {

    private fun frames() = shadowOf(Looper.getMainLooper()).idleFor(Duration.ofMillis(400))

    private fun listWith(vararg items: Map<String, Any?>): CYLTagListView {
        val activity = Robolectric.buildActivity(Activity::class.java).setup().get()
        val list = CYLTagListView(activity)
        list.isScrollEnabled = false
        val root = FrameLayout(activity).apply {
            addView(list, FrameLayout.LayoutParams(FrameLayout.LayoutParams.MATCH_PARENT, FrameLayout.LayoutParams.WRAP_CONTENT))
        }
        activity.setContentView(root)
        show(list, *items)
        return list
    }

    private fun show(list: CYLTagListView, vararg items: Map<String, Any?>) {
        list.applyConfiguration(mapOf("sections" to listOf(mapOf("items" to items.toList()))))
        frames()
    }

    private fun button(list: CYLTagListView, item: Int) = list.tagButtonAtIndexPath(CYLIndexPath(item, 0))!!

    private fun cell(list: CYLTagListView, item: Int) = button(list, item).parent as View

    private fun measuredWidth(button: CYLTagButton): Int {
        val unspecified = MeasureSpec.makeMeasureSpec(0, MeasureSpec.UNSPECIFIED)
        button.measure(unspecified, unspecified)
        return button.measuredWidth
    }

    @Test
    fun configurationItemsShowTheirBadgeAndReadIt() {
        val list = listWith(mapOf("title" to "Inbox", "badgeValue" to 3.0), mapOf("title" to "News", "badgeValue" to ""),
            mapOf("title" to "Plain"))
        // A bridge sends numbers as Double: 3.0 reads "3".
        assertEquals("3", button(list, 0).badgeValue)
        assertEquals("", button(list, 1).badgeValue)
        assertNull(button(list, 2).badgeValue)
        assertTrue(button(list, 0).isShowingBadge)
        assertTrue(cell(list, 0).contentDescription.toString().startsWith("Inbox, 3"))
        assertTrue(cell(list, 1).contentDescription.toString().startsWith("News, "))
        assertEquals("Plain", cell(list, 2).contentDescription.toString())
    }

    @Test
    fun aBadgedItemGetsTheRoomTheTagButtonNeeds() {
        for (value in listOf("", "3", "99+")) {
            for (icon in listOf(true, false)) {
                val item = HashMap<String, Any?>(mapOf("title" to "Messages"))
                if (icon) item["image"] = BitmapDrawable(null as android.content.res.Resources?, Bitmap.createBitmap(18, 18, Bitmap.Config.ARGB_8888))
                val badged = HashMap(item).apply { put("badgeValue", value) }
                val list = listWith(item, badged)
                val plain = button(list, 0)
                val shown = button(list, 1)
                val expected = measuredWidth(shown) - measuredWidth(plain)
                frames()
                list.reloadMenuData()
                frames()
                val actual = cell(list, 1).width - cell(list, 0).width
                assertTrue("$value icon=$icon expected $expected got $actual", expected > 0 && kotlin.math.abs(actual - expected) <= 2)
                val anchor = button(list, 1).badgeAnchorView
                assertTrue("$value icon=$icon anchor placed", anchor.width > 0 && anchor.right <= button(list, 1).width)
            }
        }
    }

    @Test
    fun aReusedCellDropsTheBadgeAndItsStyle() {
        val blue = mapOf(CYLBadgeAttributeKey.COLOR to "#0000FF")
        val list = listWith(mapOf("title" to "A", "badgeValue" to "1", "badgeAttributes" to blue))
        // The same button, bound to the next item (a list's cells are reused).
        val reused = button(list, 0)
        fun drawn() = reused.badgeAnchorView.cylBadgeState.badge?.badgeBackgroundColor
        assertEquals(Color.BLUE, drawn())
        reused.cylSetListBadge("1", null)
        assertEquals(Color.RED, drawn())
        reused.cylSetListBadge("2", blue)
        reused.cylSetListBadge(null, null)
        assertNull(reused.badgeValue)
        assertFalse(reused.isShowingBadge)
        reused.cylSetListBadge("2", null)
        assertEquals(Color.RED, drawn())
    }

    @Test
    fun aNewConfigurationDropsTheBadge() {
        val list = listWith(mapOf("title" to "A", "badgeValue" to "1"))
        show(list, mapOf("title" to "A"))
        assertNull(button(list, 0).badgeValue)
        assertEquals("A", cell(list, 0).contentDescription.toString())
    }

    @Test
    fun aTagCarriesItsBadge() {
        val tag = CYLTag("Inbox")
        tag.badgeValue = "5"
        tag.badgeAttributes = mapOf(CYLBadgeAttributeKey.COLOR to "#0000FF")
        val activity = Robolectric.buildActivity(Activity::class.java).setup().get()
        val list = CYLTagListView(activity)
        list.addTag(tag)
        activity.setContentView(list)
        list.reloadMenuData()
        frames()
        assertEquals("5", button(list, 0).badgeValue)
        assertEquals(Color.BLUE, button(list, 0).badgeAnchorView.cylBadgeState.backgroundColor)
    }

    @Test
    fun inAGridTheBadgeStaysInsideItsTag() {
        val list = listWith(mapOf("title" to "A rather long grid title", "badgeValue" to "99+"), mapOf("title" to "B"))
        list.style = list.style!!.copy().apply { numberOfItemsPerRow = 3 }
        list.reloadMenuData()
        frames()
        val tag = button(list, 0)
        val anchor = tag.badgeAnchorView
        assertTrue(anchor.width > 0 && anchor.left >= 0 && anchor.right <= tag.width)
    }
}
