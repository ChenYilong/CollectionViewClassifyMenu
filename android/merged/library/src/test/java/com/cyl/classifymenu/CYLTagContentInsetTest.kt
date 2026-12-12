package com.cyl.classifymenu

import android.app.Activity
import android.os.Looper
import android.widget.FrameLayout
import androidx.test.core.app.ApplicationProvider
import com.cyl.animateditem.CYLAnimatedItemLiquidGlassContentInset
import com.cyl.animateditem.CYLAnimatedItemView
import org.junit.After
import org.junit.Assert.assertEquals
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
 * The content spacing of a tag: unset `itemContentHorizontalInset` is [CYLAnimatedItemLiquidGlassContentInset] on a drawn Liquid
 * Glass tag and 0 on a flat one (cylanimateditem's rule); the tag's title never starts nearer the border than that. Checked on the
 * grid style of the Discover section (clear background, leading alignment, margin 0).
 */
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
class CYLTagContentInsetTest {

    private val context = ApplicationProvider.getApplicationContext<android.content.Context>()
    private val density = context.resources.displayMetrics.density

    @After
    fun resetGlassGate() {
        CYLAnimatedItemView.liquidGlassActiveOverride = null
    }

    private fun discoverStyle(glass: Boolean): CYLMenuStyle = CYLMenuStyle.gridStyleWithNumberOfItemsPerRow(2).also {
        if (glass) it.backgroundStyle = CYLTagBackgroundStyle.CYLTagBackgroundStyleLiquidGlass
    }

    private fun tag(style: CYLMenuStyle): CYLTagButton {
        val button = CYLTagButton(context, "Spring camping gear checklist", null)
        button.style = style
        val width = (160 * density).toInt()
        val height = (36 * density).toInt()
        button.measure(android.view.View.MeasureSpec.makeMeasureSpec(width, android.view.View.MeasureSpec.EXACTLY),
            android.view.View.MeasureSpec.makeMeasureSpec(height, android.view.View.MeasureSpec.EXACTLY))
        button.layout(0, 0, width, height)
        return button
    }

    @Test
    fun aDrawnGlassTagOfTheGridStyleKeepsTheGlassInsetFromTheBorder() {
        CYLAnimatedItemView.liquidGlassActiveOverride = true
        val button = tag(discoverStyle(glass = true))
        assertEquals(CYLAnimatedItemLiquidGlassContentInset, button.resolvedItemContentHorizontalInset, 0f)
        assertTrue("the title starts at least the glass inset from the left border: ${button.titleLabel.left} px",
            button.titleLabel.left >= (CYLAnimatedItemLiquidGlassContentInset * density).toInt() - 1)
        assertTrue("and ends at least the inset from the right border",
            button.width - button.titleLabel.right >= (CYLAnimatedItemLiquidGlassContentInset * density).toInt() - 1)
    }

    /** The wrapped height has to leave the title the room the layout leaves it: inside the glass inset. */
    @Test
    @GraphicsMode(GraphicsMode.Mode.NATIVE) // real font metrics, so that lines have a height
    @Config(qualifiers = "w360dp-h4000dp") // a screen tall enough for every tag of the list: only the tags near the screen exist (issue #9)
    fun aWrappingGlassTagIsAsTallAsItsTitle() {
        CYLAnimatedItemView.liquidGlassActiveOverride = true
        val titles = (1..60).map { "W".repeat(it) }
        val source = object : CYLMenuDataSource {
            override fun numberOfSectionsInMenu() = 1
            override fun menuNumberOfItemsInSection(section: Int) = titles.size
            override fun menuTitleForSection(section: Int) = "A"
            override fun menuTitleForItemAtIndexPath(indexPath: CYLIndexPath) = titles[indexPath.item]
        }
        val activity = Robolectric.buildActivity(Activity::class.java).setup().get()
        val list = CYLTagListView(activity)
        list.usePlainSections()
        val style = list.style!!.copy()
        style.backgroundStyle = CYLTagBackgroundStyle.CYLTagBackgroundStyleLiquidGlass
        style.titleMaxLines = CYLTagTitleMaxLines.UNLIMITED
        for (appearance in listOf(style.normalAppearance, style.selectedAppearance, style.disabledAppearance)) {
            appearance.contentInsets = appearance.contentInsets.copy(left = 4f, right = 4f)
        }
        list.style = style
        list.menuDataSource = source
        activity.setContentView(FrameLayout(activity).apply { addView(list, FrameLayout.LayoutParams(FrameLayout.LayoutParams.MATCH_PARENT, FrameLayout.LayoutParams.WRAP_CONTENT)) })
        list.reloadMenuData()
        shadowOf(Looper.getMainLooper()).idleFor(Duration.ofMillis(100))
        val font = style.titleFontForState(CYLControlState.NORMAL)
        val insets = style.appearanceForState(CYLControlState.NORMAL).contentInsets
        val scale = list.resources.displayMetrics.density
        val clipped = ArrayList<String>()
        var wrapped = 0
        for (item in titles.indices) {
            val button = list.tagButtonAtIndexPath(CYLIndexPath(item, 0))!!
            assertTrue("the glass inset is the wider one", button.resolvedItemContentHorizontalInset > insets.left)
            val text = CYLTagButton.wrappedTextHeight(titles[item], font, button.titleLabel.width / scale, CYLTagTitleMaxLines.UNLIMITED)
            if (text > CYLTagButton.fontLineHeight(font) * 1.5f) wrapped++
            val needed = text + insets.top + insets.bottom
            if (needed > button.height / scale + 0.5f) clipped.add("${item + 1}: needs $needed, has ${button.height / scale}")
        }
        assertTrue("no title wrapped, so the test shows nothing", wrapped > 0)
        assertEquals(emptyList<String>(), clipped)
    }

    @Test
    fun aFlatTagOfTheGridStyleHasNoInset() {
        val button = tag(discoverStyle(glass = false))
        assertEquals(0f, button.resolvedItemContentHorizontalInset, 0f)
    }
}
