package com.cyl.classifymenu

import android.app.Activity
import android.graphics.Bitmap
import android.graphics.Color
import android.graphics.Rect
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

    private fun tagSource(vararg tags: CYLTag) = CYLTagDataSource(tags.toList())

    @Test
    fun badgeTextIsAShorthandForTheBadgeAndItsColors() {
        val hot = CYLTag("a").also { it.badgeText = "Hot" }
        val titled = CYLTag("b").also { it.badgeText = "1"; it.textColor = Color.GREEN }
        val dot = CYLTag("c").also { it.badgeText = ""; it.textColor = Color.GREEN }
        val colored = CYLTag("d").also {
            it.badgeText = "2"; it.badgeColor = Color.YELLOW
            it.badgeAttributes = mapOf(CYLBadgeAttributeKey.TEXT_COLOR to Color.BLACK)
        }
        val explicit = CYLTag("e").also {
            it.badgeText = "3"; it.badgeValue = "9"; it.badgeAttributes = mapOf(CYLBadgeAttributeKey.COLOR to Color.CYAN)
        }
        val source = tagSource(hot, titled, dot, colored, explicit)
        fun value(item: Int) = source.menuBadgeValueForItemAtIndexPath(CYLIndexPath(item, 0))
        fun color(item: Int) = source.menuBadgeAttributesForItemAtIndexPath(CYLIndexPath(item, 0))!![CYLBadgeAttributeKey.COLOR]
        assertEquals(listOf("Hot", "1", "", "2", "9"), (0..4).map { value(it) })
        assertEquals(Color.rgb(0, 122, 255), color(0))
        assertEquals(Color.GREEN, color(1))
        assertEquals(Color.rgb(255, 59, 48), color(2))
        assertEquals(Color.YELLOW, color(3))
        assertEquals(Color.CYAN, color(4))
        assertEquals(Color.BLACK,
            source.menuBadgeAttributesForItemAtIndexPath(CYLIndexPath(3, 0))!![CYLBadgeAttributeKey.TEXT_COLOR])
        // The badge is not drawn into an icon.
        assertNull(source.menuImageForItemAtIndexPath(CYLIndexPath(0, 0)))
    }

    @Test
    fun theBadgeAccessibilityLabelReplacesTheDescriptionAndIsReadOnce() {
        val labelled = CYLTag("News").also { it.badgeText = "热"; it.badgeAccessibilityLabel = "热门" }
        val text = CYLTag("Songs").also { it.badgeText = "神" }
        val source = tagSource(labelled, text, CYLTag("c").also { it.badgeText = "" }, CYLTag("d").also { it.badgeValue = "3" })
        assertEquals(listOf("热门", "神", null, null),
            (0..3).map { source.menuBadgeAccessibilityLabelForItemAtIndexPath(CYLIndexPath(it, 0)) })
        val activity = Robolectric.buildActivity(Activity::class.java).setup().get()
        val list = CYLTagListView(activity)
        list.addTags(listOf(labelled, text))
        activity.setContentView(list)
        list.reloadMenuData()
        frames()
        assertEquals("News, 热门", cell(list, 0).contentDescription.toString())
        assertEquals("Songs, 神", cell(list, 1).contentDescription.toString())
    }

    @Test
    fun withoutAnIconTheWholeBadgeSitsAfterTheTitleAndIsNotCut() {
        for (value in listOf("", "3", "99+")) {
            val list = listWith(mapOf("title" to "Messages", "badgeValue" to value))
            val tag = button(list, 0)
            val anchor = tag.badgeAnchorView
            // CYLBadge draws in the tag's overlay: the badge's frame is in the tag's coordinates.
            val badge = anchor.cylBadgeState.badge!!
            assertTrue("$value drawn", badge.width > 0 && badge.height > 0)
            val bounds = Rect(badge.left, badge.top, badge.right, badge.bottom)
            val title = tag.titleLabel
            assertTrue("$value after the title: badge $bounds title right ${title.right}", bounds.left >= title.right - 1)
            assertTrue("$value inside the tag: $bounds in ${tag.width} x ${tag.height}",
                bounds.top >= -1 && bounds.right <= tag.width + 1)
            assertTrue("$value the title keeps its text", title.width >= title.paint.measureText("Messages").toInt())
        }
    }

    @Test
    fun besideAnIconTheBadgeIsNotCutAtTheTop() {
        for (value in listOf("", "8", "99+", "限时特惠")) {
            val icon = BitmapDrawable(null as android.content.res.Resources?, Bitmap.createBitmap(18, 18, Bitmap.Config.ARGB_8888))
            val list = listWith(mapOf("title" to "Number", "image" to icon, "badgeValue" to value))
            // An icon almost as tall as the tag leaves no room above it unless the badge makes the tag taller.
            list.style = list.style!!.copy().apply { imageSize = CYLSize(28f, 28f) }
            list.reloadMenuData()
            frames()
            val tag = button(list, 0)
            val alone = CYLTagButton(list.context).also {
                it.style = list.style
                it.title = "Number"
                it.image = icon
                it.badgeValue = value
                it.measure(MeasureSpec.makeMeasureSpec(0, MeasureSpec.UNSPECIFIED),
                    MeasureSpec.makeMeasureSpec(0, MeasureSpec.UNSPECIFIED))
            }
            assertTrue("$value alone: ${alone.measuredHeight} for a list tag of ${tag.height}", alone.measuredHeight >= tag.height)
            val badge = tag.badgeAnchorView.cylBadgeState.badge!!
            assertTrue("$value drawn", badge.width > 0 && badge.height > 0)
            assertTrue("$value inside the tag: badge top ${badge.top}, bottom ${badge.bottom} in height ${tag.height}",
                badge.top >= 0 && badge.bottom <= tag.height)
        }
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
