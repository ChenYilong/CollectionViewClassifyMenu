package com.cyl.classifymenu

import android.graphics.Bitmap
import android.graphics.Color
import android.graphics.drawable.BitmapDrawable
import android.os.Looper
import android.view.View
import android.view.ViewGroup
import android.widget.FrameLayout
import androidx.fragment.app.FragmentActivity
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
import org.robolectric.annotation.Config
import org.robolectric.annotation.GraphicsMode
import java.time.Duration

/**
 * The classify menu draws the same badges as the tag list (iOS `CYLClassifyMenuBadgeTests`). Native graphics from SDK 26
 * on: the default SDK of these tests measures no font height.
 */
@RunWith(RobolectricTestRunner::class)
@GraphicsMode(GraphicsMode.Mode.NATIVE)
@Config(sdk = [34])
class CYLClassifyMenuBadgeTest {

    private fun activity(): FragmentActivity = Robolectric.buildActivity(FragmentActivity::class.java).setup().get()

    private fun layOut(container: FrameLayout) {
        repeat(2) {
            container.measure(View.MeasureSpec.makeMeasureSpec(1080, View.MeasureSpec.EXACTLY), View.MeasureSpec.makeMeasureSpec(1920, View.MeasureSpec.EXACTLY))
            container.layout(0, 0, 1080, 1920)
            shadowOf(Looper.getMainLooper()).idleFor(Duration.ofMillis(400))
        }
    }

    private fun shownMenu(vararg tags: CYLTag): Pair<CYLClassifyMenuViewController, FrameLayout> {
        val activity = activity()
        val container = FrameLayout(activity).apply { id = View.generateViewId() }
        activity.setContentView(container)
        val menu = CYLClassifyMenuViewController()
        menu.menuDataSource = CYLTagDataSource(tags.toList())
        menu.defaultVisibleRows = 10
        activity.supportFragmentManager.beginTransaction().add(container.id, menu).commitNow()
        layOut(container)
        return menu to container
    }

    private fun menuButton(menu: CYLClassifyMenuViewController, item: Int): CYLIndexPathButton =
        cells(menu.view as ViewGroup).first { it.row == item }.button

    private fun spoken(view: View): String {
        val info = android.view.accessibility.AccessibilityNodeInfo.obtain()
        view.onInitializeAccessibilityNodeInfo(info)
        return info.contentDescription?.toString().orEmpty()
    }

    private fun assertTitleFits(button: CYLTagButton) {
        val laidOut = button.width
        val unspecified = View.MeasureSpec.makeMeasureSpec(0, View.MeasureSpec.UNSPECIFIED)
        button.measure(unspecified, unspecified)
        assertTrue("needs ${button.measuredWidth} px, has $laidOut", button.measuredWidth <= laidOut + 2)
    }

    private fun icon() = BitmapDrawable(null as android.content.res.Resources?, Bitmap.createBitmap(18, 18, Bitmap.Config.ARGB_8888))

    @Test
    fun classifyMenuDrawsItemBadgesWithRoomForThem() {
        for (withIcon in listOf(true, false)) {
            val tags = listOf("Messages", "Messages", "Plain").map { CYLTag(it).apply { if (withIcon) image = icon() } }
            tags[0].badgeValue = "NEW"
            tags[0].badgeAttributes = mapOf(CYLBadgeAttributeKey.COLOR to "#0000FF")
            val (menu, _) = shownMenu(*tags.toTypedArray())
            val badged = menuButton(menu, 0)
            assertEquals("icon=$withIcon", "NEW", badged.badgeValue)
            assertTrue("icon=$withIcon", badged.isShowingBadge)
            assertEquals(Color.BLUE, badged.badgeAnchorView.cylBadgeState.badge?.badgeBackgroundColor)
            assertTrue("icon=$withIcon wider for its badge: ${badged.width} against ${menuButton(menu, 1).width}",
                badged.width > menuButton(menu, 1).width)
            assertTitleFits(badged)
            assertNull(menuButton(menu, 2).badgeValue)
        }
    }

    @Test
    fun aBadgeAboveATitleMakesEveryMenuRowTaller() {
        val plain = shownMenu(CYLTag("One"), CYLTag("Two")).first
        val base = menuButton(plain, 1).height
        val badged = CYLTag("One").apply { badgeValue = "8" }
        val menu = shownMenu(badged, CYLTag("Two")).first
        assertTrue("${menuButton(menu, 1).height} against $base", menuButton(menu, 1).height > base)
        assertEquals(menuButton(menu, 0).height, menuButton(menu, 1).height)
    }

    @Test
    fun classifyMenuReadsTheBadgeLabelAndDropsTheBadgeOnReload() {
        val tag = CYLTag("Inbox").apply {
            badgeValue = "9"
            badgeAccessibilityLabel = "nine unread"
        }
        val (menu, container) = shownMenu(tag, CYLTag("Plain"))
        assertEquals("Inbox, nine unread", spoken(menuButton(menu, 0)))
        menu.selectedIndexPath = CYLIndexPath(0, 0)
        layOut(container)
        assertEquals("Inbox, nine unread", spoken(menuButton(menu, 0)))
        tag.badgeValue = null
        menu.reloadMenuData()
        layOut(container)
        assertNull(menuButton(menu, 0).badgeValue)
        assertFalse(spoken(menuButton(menu, 0)).contains("nine"))
    }

    private fun cells(group: ViewGroup): List<CYLCollectionViewCell> = (0 until group.childCount).flatMap {
        when (val child = group.getChildAt(it)) {
            is CYLCollectionViewCell -> listOf(child)
            is ViewGroup -> cells(child)
            else -> emptyList()
        }
    }
}
