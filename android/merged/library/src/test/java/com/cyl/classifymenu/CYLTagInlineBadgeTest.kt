package com.cyl.classifymenu

import android.graphics.Bitmap
import android.graphics.drawable.BitmapDrawable
import android.os.Looper
import android.view.View
import android.view.View.MeasureSpec
import android.widget.FrameLayout
import androidx.appcompat.app.AppCompatActivity
import androidx.test.core.app.ApplicationProvider
import com.cyl.tabbar.CYLBadgeAttributeKey
import com.cyl.tabbar.cylBadgeState
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.Robolectric
import org.robolectric.RobolectricTestRunner
import org.robolectric.Shadows.shadowOf
import org.robolectric.annotation.Config
import java.time.Duration
import kotlin.math.abs
import kotlin.math.roundToInt

/** `CYLMenuStyle.badgePlacement` Inline: the badge inside the tag, after the title, as the iOS "HOT" tag looks. */
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34], qualifiers = "w390dp-h844dp-xxhdpi")
class CYLTagInlineBadgeTest {

    private val activity: AppCompatActivity by lazy {
        ApplicationProvider.getApplicationContext<android.content.Context>().applicationInfo.flags =
            ApplicationProvider.getApplicationContext<android.content.Context>().applicationInfo.flags or
                android.content.pm.ApplicationInfo.FLAG_SUPPORTS_RTL
        Robolectric.buildActivity(AppCompatActivity::class.java).apply { get().setTheme(androidx.appcompat.R.style.Theme_AppCompat) }
            .setup().get()
    }
    private val density get() = activity.resources.displayMetrics.density

    private fun px(dp: Float) = (dp * density).roundToInt()

    private fun frames() = shadowOf(Looper.getMainLooper()).idleFor(Duration.ofMillis(400))

    private fun inlineList(vararg items: Map<String, Any?>, rightToLeft: Boolean = false,
                           change: CYLMenuStyle.() -> Unit = {}): CYLTagListView {
        val list = CYLTagListView(activity)
        val root = FrameLayout(activity).apply {
            layoutDirection = if (rightToLeft) View.LAYOUT_DIRECTION_RTL else View.LAYOUT_DIRECTION_LTR
            addView(list, FrameLayout.LayoutParams(FrameLayout.LayoutParams.MATCH_PARENT, FrameLayout.LayoutParams.WRAP_CONTENT))
        }
        activity.setContentView(root)
        list.style = list.style!!.copy().apply {
            badgePlacement = CYLTagBadgePlacement.CYLTagBadgePlacementInline
            imageTitleSpacing = 6f
            change()
        }
        list.applyConfiguration(mapOf("sections" to listOf(mapOf("items" to items.toList()))))
        frames()
        return list
    }

    private fun button(list: CYLTagListView, item: Int) = list.tagButtonAtIndexPath(CYLIndexPath(item, 0))!!

    private fun badge(tag: CYLTagButton) = tag.badgeAnchorView.cylBadgeState.badge!!

    private fun assertNear(message: String, expected: Int, actual: Int, tolerance: Int = 2) =
        assertTrue("$message: expected $expected, got $actual", abs(expected - actual) <= tolerance)

    private fun assertAfterTheTitle(tag: CYLTagButton) {
        val badge = badge(tag)
        val title = tag.titleLabel
        assertTrue("drawn", badge.width > 0 && badge.height > 0)
        assertNear("the gap after the title", px(6f), badge.left - title.right)
        assertNear("centred on the title", title.top + title.bottom, badge.top + badge.bottom, 3)
    }

    @Test
    fun theBadgeSitsAfterTheTitleCentredAsFarFromTheEndAsTheTitleFromTheStart() {
        for (value in listOf("HOT", "3", "99+")) {
            val list = inlineList(mapOf("title" to "Spring camping", "badgeValue" to value), mapOf("title" to "Plain"))
            val tag = button(list, 0)
            assertAfterTheTitle(tag)
            assertNear("$value as far from the end as the title from the start", tag.titleLabel.left, tag.width - badge(tag).right)
            assertTrue("$value the title keeps its text",
                tag.titleLabel.width >= tag.titleLabel.paint.measureText("Spring camping").toInt())
            assertEquals("$value badged and plain tags are equally tall", button(list, 1).height, tag.height)
        }
    }

    @Test
    fun theTagKeepsRoomForTheGapAndTheBadgeAfterTheTitle() {
        val list = inlineList(mapOf("title" to "News", "badgeValue" to "HOT"), mapOf("title" to "News"))
        val badged = button(list, 0)
        assertNear("wider by the gap and the badge", button(list, 1).width + px(6f) + badge(badged).width, badged.width)
        val alone = CYLTagButton(activity).also {
            it.style = list.style
            it.title = "News"
            it.badgeValue = "HOT"
            val unspecified = MeasureSpec.makeMeasureSpec(0, MeasureSpec.UNSPECIFIED)
            it.measure(unspecified, unspecified)
        }
        assertNear("a tag on its own measures as in the list", badged.width, alone.measuredWidth)
    }

    @Test
    fun aLongTitleIsCutBeforeTheBadge() {
        // Robolectric measures about one pixel per character: this is wider than half the screen.
        val long = "A rather long grid title that does not fit".repeat(20)
        val list = inlineList(mapOf("title" to long, "badgeValue" to "HOT"), mapOf("title" to "B")) { numberOfItemsPerRow = 2 }
        val tag = button(list, 0)
        assertAfterTheTitle(tag)
        assertTrue("the title is cut: ${tag.titleLabel.width} for text ${tag.titleLabel.paint.measureText(long)}, tag ${tag.width}",
            tag.titleLabel.width < tag.titleLabel.paint.measureText(long).toInt())
        assertTrue("the badge stays inside: ${badge(tag).right} in ${tag.width}", badge(tag).right <= tag.width)
        assertEquals(button(list, 1).height, tag.height)
    }

    @Test
    fun rightToLeftMirrorsTheBadgeBeforeTheTitle() {
        val list = inlineList(mapOf("title" to "Spring camping", "badgeValue" to "HOT"), rightToLeft = true)
        val tag = button(list, 0)
        assertEquals("the tag is laid out right to left", View.LAYOUT_DIRECTION_RTL, tag.layoutDirection)
        val badge = badge(tag)
        assertNear("the gap before the title", px(6f), tag.titleLabel.left - badge.right)
        assertNear("centred on the title", tag.titleLabel.top + tag.titleLabel.bottom, badge.top + badge.bottom, 3)
        assertNear("as far from the left as the title from the right", tag.width - tag.titleLabel.right, badge.left)
    }

    @Test
    fun withAnIconBeforeTheTitleTheBadgeFollowsTheTitle() {
        val icon = BitmapDrawable(null as android.content.res.Resources?, Bitmap.createBitmap(18, 18, Bitmap.Config.ARGB_8888))
        val list = inlineList(mapOf("title" to "Number", "image" to icon, "badgeValue" to "HOT"),
            mapOf("title" to "Number", "image" to icon))
        val tag = button(list, 0)
        assertAfterTheTitle(tag)
        assertEquals(button(list, 1).height, tag.height)
        assertNear("wider by the gap and the badge", button(list, 1).width + px(6f) + badge(tag).width, tag.width)
    }

    @Test
    fun theAppsCenterOffsetStillMovesTheBadge() {
        val list = inlineList(mapOf("title" to "Spring camping", "badgeValue" to "HOT",
            "badgeAttributes" to mapOf(CYLBadgeAttributeKey.CENTER_OFFSET to com.cyl.animateditem.CYLOffset(0f, 3f))))
        val tag = button(list, 0)
        assertNear("3 dp below the title's centre", tag.titleLabel.top + tag.titleLabel.bottom + 2 * px(3f),
            badge(tag).top + badge(tag).bottom, 3)
    }

    @Test
    fun aReusedCellDropsTheSizeAndInsetsOfItsLastBadge() {
        val list = inlineList(mapOf("title" to "Spring camping", "badgeValue" to "HOT", "badgeAttributes" to mapOf(
            CYLBadgeAttributeKey.MINIMUM_SIZE to com.cyl.animateditem.CYLSize(30f, 18f),
            CYLBadgeAttributeKey.CONTENT_INSETS to com.cyl.tabbar.CYLEdgeInsets(0f, 0f, 0f, 0f))))
        val tag = button(list, 0)
        // The same button, bound to the next item's badge as a list does with a reused cell.
        tag.cylSetListBadge("3", null)
        frames()
        fun look(tag: CYLTagButton) = badge(tag).let {
            listOf("size ${it.width} x ${it.height}", "minimum ${it.badgeMinimumSize}", "insets ${it.badgeContentInsets}",
                "font ${it.badgeFont.size} ${it.badgeFont.bold}", "corners ${it.badgeCornerRadius}")
        }
        val reusedLook = look(tag)
        val fresh = inlineList(mapOf("title" to "Spring camping", "badgeValue" to "3"))
        assertEquals(look(button(fresh, 0)), reusedLook)
    }

    @Test
    fun theDefaultStaysAtTheTopCornerAndACopyKeepsThePlacement() {
        assertEquals(CYLTagBadgePlacement.CYLTagBadgePlacementTopTrailing, CYLMenuStyle().badgePlacement)
        val inline = CYLMenuStyle().apply { badgePlacement = CYLTagBadgePlacement.CYLTagBadgePlacementInline }
        assertEquals(CYLTagBadgePlacement.CYLTagBadgePlacementInline, inline.copy().badgePlacement)
    }
}
