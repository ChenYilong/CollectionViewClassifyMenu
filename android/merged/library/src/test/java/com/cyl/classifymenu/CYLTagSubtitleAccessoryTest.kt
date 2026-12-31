package com.cyl.classifymenu

import android.app.Activity
import android.content.pm.ApplicationInfo
import android.graphics.drawable.Drawable
import android.graphics.drawable.GradientDrawable
import android.os.Looper
import android.view.View
import android.widget.FrameLayout
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertSame
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.Robolectric
import org.robolectric.RobolectricTestRunner
import org.robolectric.Shadows.shadowOf
import org.robolectric.annotation.Config
import org.robolectric.annotation.GraphicsMode
import java.time.Duration
import kotlin.math.max

private class CYLAccessorySource : CYLMenuDataSource {
    var subtitles: Map<Int, String> = mapOf(0 to "First")
    var deletable: Set<Int> = emptySet()
    var disabled: Set<Int> = emptySet()
    override fun numberOfSectionsInMenu() = 1
    override fun menuNumberOfItemsInSection(section: Int) = 2
    override fun menuTitleForSection(section: Int) = "S"
    override fun menuTitleForItemAtIndexPath(indexPath: CYLIndexPath) = if (indexPath.item == 0) "Alpha" else "Beta"
    override fun menuSubtitleForItemAtIndexPath(indexPath: CYLIndexPath) = subtitles[indexPath.item]
    override fun menuItemIsDeletableAtIndexPath(indexPath: CYLIndexPath) = indexPath.item in deletable
    override fun menuItemIsEnabledAtIndexPath(indexPath: CYLIndexPath) = indexPath.item !in disabled
}

/**
 * `CYLMenuStyle.showsSubtitle` and `trailingAccessoryImage` (iOS parity). The list is 320 px wide at density 1, so px = dp.
 */
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
@GraphicsMode(GraphicsMode.Mode.NATIVE)
class CYLTagSubtitleAccessoryTest {

    private val chevron: Drawable = GradientDrawable().apply { setSize(8, 14) }

    private fun idle() = shadowOf(Looper.getMainLooper()).idleFor(Duration.ofMillis(100))

    private fun style(): CYLMenuStyle = CYLMenuStyle.plainSectionStyle().also {
        it.numberOfItemsPerRow = 1
        it.contentAlignment = CYLTagContentAlignment.CYLTagContentAlignmentLeading
        it.showsSubtitle = true
        it.trailingAccessoryImage = chevron
    }

    private fun makeList(source: CYLAccessorySource, style: CYLMenuStyle = style(), rtl: Boolean = false,
                         setup: (CYLTagListView) -> Unit = {}): CYLTagListView {
        val activity = Robolectric.buildActivity(Activity::class.java).setup().get()
        activity.applicationInfo.flags = activity.applicationInfo.flags or ApplicationInfo.FLAG_SUPPORTS_RTL
        val list = CYLTagListView(activity)
        if (rtl) list.layoutDirection = View.LAYOUT_DIRECTION_RTL
        list.style = style
        list.menuDataSource = source
        setup(list)
        activity.setContentView(FrameLayout(activity).apply {
            addView(list, FrameLayout.LayoutParams(320, FrameLayout.LayoutParams.WRAP_CONTENT))
        })
        list.reloadMenuData()
        idle()
        return list
    }

    private fun button(list: CYLTagListView, item: Int) = list.tagButtonAtIndexPath(CYLIndexPath(item, 0))!!

    private fun cell(list: CYLTagListView, item: Int) = button(list, item).parent as CYLTagListCell

    @Test
    fun defaultsCopyAndConfigurationKeys() {
        val plain = CYLMenuStyle()
        assertTrue(!plain.showsSubtitle)
        assertEquals(13f, plain.subtitleFont.size, 0f)
        assertNull(plain.subtitleTextColor)
        assertNull(plain.trailingAccessoryImage)
        assertNull(plain.trailingAccessoryColor)

        plain.applyConfiguration(mapOf("showsSubtitle" to true, "subtitleFont" to 11, "subtitleTextColor" to "red",
            "trailingAccessoryImage" to chevron, "trailingAccessoryColor" to "blue"))
        val copy = plain.copy()
        assertTrue(copy.showsSubtitle)
        assertEquals(11f, copy.subtitleFont.size, 0f)
        assertEquals(android.graphics.Color.RED, copy.subtitleTextColor)
        assertSame(chevron, copy.trailingAccessoryImage)
        assertEquals(android.graphics.Color.BLUE, copy.trailingAccessoryColor)

        copy.applyConfiguration(mapOf("subtitleTextColor" to null, "trailingAccessoryImage" to null, "trailingAccessoryColor" to null))
        assertNull(copy.subtitleTextColor)
        assertNull(copy.trailingAccessoryImage)
        assertNull(copy.trailingAccessoryColor)
    }

    @Test
    fun theSubtitleSitsUnderTheTitleAndIsReadWithIt() {
        val list = makeList(CYLAccessorySource())
        val button = button(list, 0)
        val subtitle = button.subtitleLabel!!
        assertEquals("First", subtitle.text.toString())
        assertTrue(subtitle.height > 0)
        assertTrue(subtitle.top >= button.titleLabel.bottom)
        assertEquals(button.titleLabel.left, subtitle.left)
        assertTrue(subtitle.bottom <= button.height)
        assertEquals(View.IMPORTANT_FOR_ACCESSIBILITY_NO, subtitle.importantForAccessibility)
        assertEquals(CYLSystemColors.secondaryLabel(list.context), subtitle.currentTextColor)
        assertEquals("Alpha, First", cell(list, 0).contentDescription.toString())
        assertEquals("Beta", cell(list, 1).contentDescription.toString())
    }

    @Test
    fun theAccessorySitsAtTheTrailingEdgeOfEveryRow() {
        val style = style()
        val list = makeList(CYLAccessorySource(), style)
        val inset = max(style.normalAppearance.contentInsets.right, CYLTagButton.styleContentInset(style))
        for (item in 0..1) {
            val button = button(list, item)
            val accessory = button.trailingAccessory!!
            assertEquals(View.VISIBLE, accessory.visibility)
            assertEquals(button.width - inset, accessory.right.toFloat(), 1f)
            assertEquals(8, accessory.width)
            assertTrue(button.titleLabel.right <= accessory.left)
            assertEquals(View.IMPORTANT_FOR_ACCESSIBILITY_NO, accessory.importantForAccessibility)
            assertEquals(CYLSystemColors.tertiaryLabel(list.context), accessory.tint)
        }
    }

    @Test
    fun selectedAndDisabledTagsUseTheTitleColor() {
        val source = CYLAccessorySource()
        val list = makeList(source)
        list.toggleSelectionOfItemAtIndexPath(CYLIndexPath(0, 0))
        idle()
        val selected = button(list, 0)
        assertEquals(selected.titleLabel.currentTextColor, selected.subtitleLabel!!.currentTextColor)
        assertEquals(selected.titleLabel.currentTextColor, selected.trailingAccessory!!.tint)

        source.disabled = setOf(1)
        source.deletable = setOf(1)
        list.reloadMenuData()
        idle()
        val disabled = button(list, 1)
        // A disabled item shows no delete indicator, so its accessory stays.
        assertEquals(View.VISIBLE, disabled.trailingAccessory!!.visibility)
        assertEquals(disabled.titleLabel.currentTextColor, disabled.trailingAccessory!!.tint)
    }

    @Test
    fun theDeleteIndicatorHidesTheAccessory() {
        val list = makeList(CYLAccessorySource().also { it.deletable = setOf(0) })
        assertTrue(button(list, 0).trailingAccessory.let { it == null || it.visibility == View.GONE })
        assertEquals(View.VISIBLE, button(list, 1).trailingAccessory!!.visibility)
    }

    @Test
    fun rightToLeftMirrorsTheContent() {
        val ltr = button(makeList(CYLAccessorySource()), 0)
        val rtl = button(makeList(CYLAccessorySource(), rtl = true), 0)
        for ((left, right) in listOf(ltr.titleLabel to rtl.titleLabel, ltr.subtitleLabel!! to rtl.subtitleLabel!!,
                ltr.trailingAccessory!! to rtl.trailingAccessory!!)) {
            assertEquals((ltr.width - left.right).toFloat(), right.left.toFloat(), 1f)
        }
    }

    @Test
    fun maxItemHeightKeepsTheSubtitleInside() {
        val list = makeList(CYLAccessorySource()) { it.maxItemHeight = 24f }
        val button = button(list, 0)
        assertEquals(24, button.height)
        assertTrue(button.subtitleLabel!!.height == 0 || button.subtitleLabel!!.bottom <= button.height)
    }

    @Test
    fun aCellBoundAgainDropsTheSubtitle() {
        val source = CYLAccessorySource()
        val list = makeList(source)
        source.subtitles = emptyMap()
        list.reloadMenuData()
        idle()
        assertTrue(button(list, 0).subtitleLabel.let { it == null || it.visibility == View.GONE })
        assertEquals("Alpha", cell(list, 0).contentDescription.toString())
    }

    @Test
    fun theNewTagItemAndTheFoldControlHaveNoAccessory() {
        assertNull(CYLTagCreateCell.styleWithStyle(style()).trailingAccessoryImage)
        val activity = Robolectric.buildActivity(Activity::class.java).setup().get()
        val fold = CYLTagFoldButton(activity)
        fold.applyInlineFoldControl(CYLMenuFoldControl(), style(), false, false)
        assertNull(fold.style!!.trailingAccessoryImage)
    }
}
