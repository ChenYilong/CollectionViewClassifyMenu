package com.cyl.classifymenu

import android.app.Activity
import android.content.res.Configuration
import android.content.res.Resources
import android.graphics.Color
import android.os.Looper
import android.view.View
import android.view.ViewGroup
import android.widget.FrameLayout
import androidx.fragment.app.FragmentActivity
import androidx.test.core.app.ApplicationProvider
import com.cyl.animateditem.CYLAnimatedItemView
import com.cyl.tabbar.CYLBadgeAccessibilityDescription
import com.cyl.tabbar.cylGetActualBadgeSuperView
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertSame
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.Robolectric
import org.robolectric.RobolectricTestRunner
import org.robolectric.Shadows.shadowOf
import org.robolectric.annotation.Config
import org.robolectric.annotation.GraphicsMode
import java.time.Duration
import kotlin.math.roundToInt

/**
 * The iOS public API that the Android core had only under another name, internal, or not at all (docs/android-api.md
 * rows that were open): the classify menu's margin constants, `keepsImageSize`, the fold control's size cap, the header
 * board metrics, the default glass tint forwards, the badge data source methods and keys, and the cell as a badge host.
 */
@RunWith(RobolectricTestRunner::class)
@GraphicsMode(GraphicsMode.Mode.NATIVE)
@Config(sdk = [34])
class CYLApiParityTest {

    private var savedFontScale = 1f

    @Before
    fun rememberTheFontScale() {
        savedFontScale = Resources.getSystem().configuration.fontScale
    }

    @After
    fun restoreTheFontScale() {
        Resources.getSystem().configuration.fontScale = savedFontScale
    }

    private fun idle() = shadowOf(Looper.getMainLooper()).idleFor(Duration.ofMillis(400))

    private fun listWith(source: CYLMenuDataSource, style: CYLMenuStyle = CYLMenuStyle.plainSectionStyle()): CYLTagListView {
        val activity = Robolectric.buildActivity(Activity::class.java).setup().get()
        val list = CYLTagListView(activity)
        list.isScrollEnabled = false
        list.style = style
        list.menuDataSource = source
        activity.setContentView(FrameLayout(activity).apply { addView(list, FrameLayout.LayoutParams(1000, FrameLayout.LayoutParams.WRAP_CONTENT)) })
        list.reloadMenuData()
        idle()
        return list
    }

    private fun button(list: CYLTagListView, item: Int) = list.tagButtonAtIndexPath(CYLIndexPath(item, 0))!!

    // kTagCollectionView...Margin

    @Test
    fun theClassifyMenuMarginConstantsHaveTheSwiftValues() {
        assertEquals(12f, kTagCollectionViewCellsHorizonMargin, 0f)
        assertEquals(16f, kTagCollectionViewToLeftMargin, 0f)
        assertEquals(12f, kTagCollectionViewToTopMargin, 0f)
        assertEquals(16f, kTagCollectionViewToRightMargin, 0f)
        assertEquals(10f, kTagCollectionViewToBottomtMargin, 0f)
    }

    @Test
    fun theClassifyMenuLaysItsTagsOutWithTheMarginConstants() {
        val activity = Robolectric.buildActivity(FragmentActivity::class.java).setup().get()
        val container = FrameLayout(activity).apply { id = View.generateViewId() }
        activity.setContentView(container)
        val menu = CYLClassifyMenuViewController()
        menu.menuDataSource = CYLTagDataSource(listOf(CYLTag("One"), CYLTag("Two")))
        activity.supportFragmentManager.beginTransaction().add(container.id, menu).commitNow()
        repeat(2) {
            container.measure(View.MeasureSpec.makeMeasureSpec(1080, View.MeasureSpec.EXACTLY), View.MeasureSpec.makeMeasureSpec(1920, View.MeasureSpec.EXACTLY))
            container.layout(0, 0, 1080, 1920)
            idle()
        }
        val cells = cellsIn(menu.view as ViewGroup).sortedBy { it.row }
        assertEquals(2, cells.size)
        val density = activity.resources.displayMetrics.density
        assertEquals((kTagCollectionViewToLeftMargin * density).roundToInt(), cells[0].left)
        // The second tag sits `kTagCollectionViewCellsHorizonMargin` after the first.
        assertEquals(cells[0].right + (kTagCollectionViewCellsHorizonMargin * density).roundToInt(), cells[1].left)
    }

    private fun cellsIn(group: ViewGroup): List<CYLCollectionViewCell> = (0 until group.childCount).flatMap {
        when (val child = group.getChildAt(it)) {
            is CYLCollectionViewCell -> listOf(child)
            is ViewGroup -> cellsIn(child)
            else -> emptyList()
        }
    }

    // keepsImageSize

    @Test
    fun keepsImageSizeDefaultsToFalseAndSurvivesACopy() {
        val tag = CYLTag("a")
        assertFalse(tag.keepsImageSize)
        tag.keepsImageSize = true
        assertTrue(tag.copy().keepsImageSize)
    }

    @Test
    fun theTagDataSourceAnswersKeepsImageSizePerItem() {
        val keeping = CYLTag("keeps").also { it.keepsImageSize = true }
        val source = CYLTagDataSource(listOf(keeping, CYLTag("scaled")))
        assertTrue(source.menuKeepsImageSizeForItemAtIndexPath(CYLIndexPath(0, 0)))
        assertFalse(source.menuKeepsImageSizeForItemAtIndexPath(CYLIndexPath(1, 0)))
        assertFalse("an unknown item", source.menuKeepsImageSizeForItemAtIndexPath(CYLIndexPath(9, 0)))
    }

    @Test
    fun aMenuDataSourceKeepsTheImageSizeOfTheStyleByDefault() {
        val source = object : CYLMenuDataSource {
            override fun numberOfSectionsInMenu() = 1
            override fun menuNumberOfItemsInSection(section: Int) = 1
            override fun menuTitleForSection(section: Int) = ""
            override fun menuTitleForItemAtIndexPath(indexPath: CYLIndexPath) = "a"
        }
        assertFalse(source.menuKeepsImageSizeForItemAtIndexPath(CYLIndexPath(0, 0)))
    }

    @Test
    fun theConfigurationKeyAndItemFlagKeepTheImageSize() {
        assertEquals("keepsImageSize", CYLTagItemKeepsImageSize)
        val tag = CYLTag.tagWithConfiguration(mapOf(CYLTagItemTitle to "a", CYLTagItemKeepsImageSize to "true"))
        assertTrue(tag.keepsImageSize)
        assertFalse(CYLTag.tagWithConfiguration(mapOf(CYLTagItemTitle to "a")).keepsImageSize)
    }

    @Test
    fun aTagThatKeepsItsImageSizeIsDrawnWithAZeroImageSizeStyleWhileTheBaseStyleKeepsItsOwn() {
        val base = CYLMenuStyle.plainSectionStyle().also { it.imageSize = CYLSize(20f, 20f) }
        val keeping = CYLTag("keeps").also { it.keepsImageSize = true }
        val list = listWith(CYLTagDataSource(listOf(keeping, CYLTag("scaled"))), base)
        assertEquals(CYLSize.ZERO, button(list, 0).style!!.imageSize)
        assertEquals(CYLSize(20f, 20f), button(list, 1).style!!.imageSize)
        assertEquals("the list's style is not changed", CYLSize(20f, 20f), base.imageSize)
    }

    @Test
    fun theConfigurationDataSourceReadsKeepsImageSizeFromTheItem() {
        val list = listWith(CYLTagDataSource())
        list.applyConfiguration(mapOf("sections" to listOf(mapOf("items" to listOf(
            mapOf(CYLTagItemTitle to "a", CYLTagItemKeepsImageSize to true), mapOf(CYLTagItemTitle to "b"))))))
        idle()
        val source = list.menuDataSource!!
        assertTrue(source.menuKeepsImageSizeForItemAtIndexPath(CYLIndexPath(0, 0)))
        assertFalse(source.menuKeepsImageSizeForItemAtIndexPath(CYLIndexPath(1, 0)))
    }

    // Badge data source methods and configuration keys

    @Test
    fun theTagDataSourceAnswersTheBadgeOfItsTags() {
        val badged = CYLTag("a").also {
            it.badgeValue = "3"
            it.badgeAttributes = mapOf("radius" to 5.0)
            it.badgeAccessibilityLabel = "3 unread"
        }
        val source = CYLTagDataSource(listOf(badged, CYLTag("plain")))
        val first = CYLIndexPath(0, 0)
        assertEquals("3", source.menuBadgeValueForItemAtIndexPath(first))
        assertEquals(5.0, source.menuBadgeAttributesForItemAtIndexPath(first)!!["radius"])
        assertEquals("3 unread", source.menuBadgeAccessibilityLabelForItemAtIndexPath(first))
        val plain = CYLIndexPath(1, 0)
        assertNull(source.menuBadgeValueForItemAtIndexPath(plain))
        assertNull(source.menuBadgeAttributesForItemAtIndexPath(plain))
        assertNull(source.menuBadgeAccessibilityLabelForItemAtIndexPath(plain))
    }

    @Test
    fun theBadgeItemKeysAreTheSwiftOnes() {
        assertEquals("badgeValue", CYLTagItemBadgeValue)
        assertEquals("badgeAttributes", CYLTagItemBadgeAttributes)
        val list = listWith(CYLTagDataSource())
        list.applyConfiguration(mapOf("sections" to listOf(mapOf("items" to listOf(
            mapOf(CYLTagItemTitle to "a", CYLTagItemBadgeValue to 7.0, CYLTagItemBadgeAttributes to mapOf("radius" to 4.0))
        )))))
        idle()
        val source = list.menuDataSource!!
        assertEquals("7", source.menuBadgeValueForItemAtIndexPath(CYLIndexPath(0, 0)))
        assertEquals(4.0, source.menuBadgeAttributesForItemAtIndexPath(CYLIndexPath(0, 0))!!["radius"])
    }

    // Configuration keys of the list and the style

    @Test
    fun theMaxItemHeightKeyLimitsTheTags() {
        assertEquals("maxItemHeight", CYLTagListViewMaxItemHeight)
        val list = listWith(CYLTagDataSource(listOf(CYLTag("a"))))
        list.applyConfiguration(mapOf(CYLTagListViewMaxItemHeight to 33.0, "sections" to listOf(mapOf("items" to listOf(mapOf(CYLTagItemTitle to "a"))))))
        assertEquals(33f, list.maxItemHeight, 0f)
    }

    @Test
    fun theHeaderMaxLinesKeyAndTheNamedLimits() {
        assertEquals("headerMaxLines", CYLMenuStyleHeaderMaxLines)
        assertEquals(1, CYLHeaderTitleMaxLines.SINGLE)
        assertTrue(CYLHeaderTitleMaxLines.UNLIMITED > 1000)
        assertEquals("unlimited is the default", CYLHeaderTitleMaxLines.UNLIMITED, CYLMenuStyle().headerMaxLines)
        val three = CYLMenuStyle.styleWithConfiguration(mapOf(CYLMenuStyleHeaderMaxLines to 3.0))
        assertEquals(3, three.headerMaxLines)
        val unlimited = CYLMenuStyle.styleWithConfiguration(mapOf(CYLMenuStyleHeaderMaxLines to "unlimited"))
        assertEquals(CYLHeaderTitleMaxLines.UNLIMITED, unlimited.headerMaxLines)
        three.headerMaxLines = 0
        assertEquals("below one is one line", CYLHeaderTitleMaxLines.SINGLE, three.headerMaxLines)
    }

    @Test
    fun theBoardColumnIsTheTagColumnWidenedByTheBoardInset() {
        val style = CYLMenuStyle().also { it.sectionBoardInset = 0f }
        val list = listWith(CYLTagDataSource(listOf(CYLTag("a"))), style)
        assertEquals(list.tagColumn(0).x, list.boardColumn(0).x, 0.001f)
        assertEquals(list.tagColumn(0).width, list.boardColumn(0).width, 0.001f)
        style.sectionBoardInset = 6f
        list.style = style
        idle()
        assertEquals(list.tagColumn(0).x - 6f, list.boardColumn(0).x, 0.001f)
        assertEquals(list.tagColumn(0).width + 12f, list.boardColumn(0).width, 0.001f)
        val plain = listWith(CYLTagDataSource(listOf(CYLTag("a"))))
        assertEquals("a plain section has no board", plain.contentColumn(0).x, plain.boardColumn(0).x, 0.001f)
        assertEquals(plain.contentColumn(0).width, plain.boardColumn(0).width, 0.001f)
    }

    @Test
    fun theHeaderBoardMetricsAreTheSwiftOnes() {
        assertEquals(8f, CYLSectionStyleMetrics.HEADER_BOARD_TITLE_PADDING, 0f)
        assertEquals(4f, CYLSectionStyleMetrics.HEADER_BOARD_SPACING, 0f)
    }

    // Icon color

    @Test
    fun theExplicitIconColorIsOnlyASetOne() {
        val appearance = CYLTagAppearance()
        assertNull(appearance.explicitIconColor)
        assertFalse(appearance.isIconColorSet)
        appearance.iconColor = Color.RED
        assertEquals(Color.RED, appearance.explicitIconColor)
        assertTrue(appearance.isIconColorSet)
        val style = CYLMenuStyle()
        assertNull(style.explicitIconColorForState(CYLControlState.NORMAL))
        style.setIconColor(Color.BLUE, CYLControlState.NORMAL)
        assertEquals(Color.BLUE, style.explicitIconColorForState(CYLControlState.NORMAL))
        assertNull("another state stays unset", style.explicitIconColorForState(CYLControlState.SELECTED))
    }

    // Fold control size cap

    private fun control(position: CYLMenuFoldControlPosition, content: CYLMenuFoldControlContent) =
        CYLMenuFoldControl.foldControlWithPosition(position, content)

    @Test
    fun theHeaderControlsAndTitleAndIconAreSizeCapped() {
        val icon = CYLMenuFoldControlContent.CYLMenuFoldControlContentIcon
        val iconAndTitle = CYLMenuFoldControlContent.CYLMenuFoldControlContentIconAndTitle
        assertTrue(control(CYLMenuFoldControlPosition.HEADER_TRAILING, icon).isSizeCapped)
        assertTrue(control(CYLMenuFoldControlPosition.HEADER_LEADING, iconAndTitle).isSizeCapped)
        assertTrue(control(CYLMenuFoldControlPosition.FOOTER, CYLMenuFoldControlContent.CYLMenuFoldControlContentTitleAndIcon).isSizeCapped)
        assertFalse(control(CYLMenuFoldControlPosition.FOOTER, iconAndTitle).isSizeCapped)
        assertFalse(control(CYLMenuFoldControlPosition.TAIL, icon).isSizeCapped)
        assertFalse(control(CYLMenuFoldControlPosition.NONE, icon).isSizeCapped)
    }

    @Test
    fun aCappedControlsFontStopsAtTheCapAndAnUncappedOneAtTheUncappedScale() {
        val iconAndTitle = CYLMenuFoldControlContent.CYLMenuFoldControlContentIconAndTitle
        val capped = control(CYLMenuFoldControlPosition.HEADER_TRAILING, iconAndTitle)
        val uncapped = control(CYLMenuFoldControlPosition.FOOTER, iconAndTitle)
        assertTrue(CYL_FOLD_CONTROL_MAX_FONT_SCALE < CYLTagFoldButton.MAXIMUM_UNCAPPED_FONT_SCALE)
        assertTrue(CYLTagFoldButton.MAXIMUM_UNCAPPED_FONT_SCALE < CYLMaximumFontScale)
        assertEquals(13f * CYL_FOLD_CONTROL_MAX_FONT_SCALE, CYLTagFoldButton.fontForFoldControl(capped, CYLMaximumFontScale).size, 0.001f)
        assertEquals(13f * CYLTagFoldButton.MAXIMUM_UNCAPPED_FONT_SCALE, CYLTagFoldButton.fontForFoldControl(uncapped, CYLMaximumFontScale).size, 0.001f)
        assertEquals("below the cap both scale normally", 13f * 1.15f, CYLTagFoldButton.fontForFoldControl(capped, 1.15f).size, 0.001f)
        assertEquals(13f * 1.15f, CYLTagFoldButton.fontForFoldControl(uncapped, 1.15f).size, 0.001f)
        assertEquals("a size below the default scales too", 13f * 0.85f, CYLTagFoldButton.fontForFoldControl(capped, 0.85f).size, 0.001f)
    }

    @Test
    fun theControlsOwnFontWinsAndTheSystemScaleIsTheDefault() {
        val own = CYLFont.systemFont(20f)
        val withFont = control(CYLMenuFoldControlPosition.HEADER_TRAILING, CYLMenuFoldControlContent.CYLMenuFoldControlContentIcon).also { it.font = own }
        assertSame(own, CYLTagFoldButton.fontForFoldControl(withFont, CYLMaximumFontScale))
        Resources.getSystem().configuration.fontScale = 1.3f
        val footer = control(CYLMenuFoldControlPosition.FOOTER, CYLMenuFoldControlContent.CYLMenuFoldControlContentIconAndTitle)
        assertEquals(13f * 1.3f, CYLTagFoldButton.fontForFoldControl(footer).size, 0.001f)
    }

    @Test
    fun anUncappedControlKeepsGrowingWhereACappedOneStops() {
        val iconAndTitle = CYLMenuFoldControlContent.CYLMenuFoldControlContentIconAndTitle
        val capped = control(CYLMenuFoldControlPosition.HEADER_TRAILING, iconAndTitle)
        val uncapped = control(CYLMenuFoldControlPosition.FOOTER, iconAndTitle)
        Resources.getSystem().configuration.fontScale = CYL_FOLD_CONTROL_MAX_FONT_SCALE
        val cappedAtCap = CYLTagFoldButton.sizeForFoldControl(capped, false).width
        val uncappedAtCap = CYLTagFoldButton.sizeForFoldControl(uncapped, false).width
        Resources.getSystem().configuration.fontScale = CYLMaximumFontScale
        assertEquals(cappedAtCap, CYLTagFoldButton.sizeForFoldControl(capped, false).width, 0.001f)
        assertTrue(CYLTagFoldButton.sizeForFoldControl(uncapped, false).width > uncappedAtCap)
        val button = CYLTagFoldButton(ApplicationProvider.getApplicationContext())
        button.applyFoldControl(uncapped, null, false, false)
        assertEquals(CYLTagFoldButton.MAXIMUM_UNCAPPED_FONT_SCALE, button.style!!.maximumFontScale, 0f)
        button.applyFoldControl(capped, null, false, false)
        assertEquals(CYL_FOLD_CONTROL_MAX_FONT_SCALE, button.style!!.maximumFontScale, 0f)
    }

    @Test
    fun aHeaderControlIsAtMostFortyPercentOfTheHeaderWhenAlone() {
        assertEquals(0.4f, CYLTagFoldButton.MAXIMUM_HEADER_WIDTH_FRACTION, 0f)
    }

    // The default glass tint forwards

    @Test
    @Suppress("DEPRECATION")
    fun theDeprecatedGlassTintForwardsToTheAnimatedItem() {
        assertEquals(CYLAnimatedItemView.defaultGlassTintAlphaLight, CYLMenuStyle.defaultGlassTintAlphaLight, 0f)
        assertEquals(CYLAnimatedItemView.defaultGlassTintAlphaDark, CYLMenuStyle.defaultGlassTintAlphaDark, 0f)
        assertEquals(0.10f, CYLMenuStyle.defaultGlassTintAlphaLight, 0f)
        assertEquals(0.04f, CYLMenuStyle.defaultGlassTintAlphaDark, 0f)
        val context = ApplicationProvider.getApplicationContext<android.content.Context>()
        fun resources(night: Boolean): Resources = context.createConfigurationContext(Configuration().apply {
            uiMode = if (night) Configuration.UI_MODE_NIGHT_YES else Configuration.UI_MODE_NIGHT_NO
        }).resources
        assertEquals(CYLAnimatedItemView.defaultGlassTintLight, CYLMenuStyle.defaultGlassTint(resources(night = false)))
        assertEquals(CYLAnimatedItemView.defaultGlassTintDark, CYLMenuStyle.defaultGlassTint(resources(night = true)))
    }

    // The cell as a badge host

    @Test
    fun theCellNamesTheButtonsBadgeAnchorAsTheViewTheBadgeIsDrawnOn() {
        val cell = CYLTagListCell(ApplicationProvider.getApplicationContext())
        assertNotNull(cell.cylBadgeAnchorView)
        assertSame(cell.button.badgeAnchorView, cell.cylBadgeAnchorView)
        assertSame(cell.button.badgeAnchorView, (cell as View).cylGetActualBadgeSuperView())
    }

    @Test
    fun theCellDescribesTheBadgeOnlyWhileItShowsOne() {
        val cell = CYLTagListCell(ApplicationProvider.getApplicationContext())
        assertFalse(cell.cylBadgeHostDescribesBadge)

        cell.contentDescription = "tag"
        cell.configureBadge("NEW", null, "new items")
        assertTrue(cell.cylBadgeHostDescribesBadge)
        assertEquals("tag, new items", cell.contentDescription.toString())

        // A reused cell drops its badge.
        cell.configureBadge(null, null, null)
        assertFalse(cell.cylBadgeHostDescribesBadge)

        // An empty label adds nothing to the description, and the cell still counts as describing the badge (as iOS).
        cell.contentDescription = "tag"
        cell.configureBadge("NEW", null, "")
        assertTrue(cell.cylBadgeHostDescribesBadge)
        assertEquals("tag", cell.contentDescription.toString())

        // Without a label the description is made from the badge value.
        cell.contentDescription = "tag"
        cell.configureBadge("NEW", null, null)
        assertTrue(cell.cylBadgeHostDescribesBadge)
        assertEquals("tag, " + CYLBadgeAccessibilityDescription(cell.context, "NEW"), cell.contentDescription.toString())
    }
}
