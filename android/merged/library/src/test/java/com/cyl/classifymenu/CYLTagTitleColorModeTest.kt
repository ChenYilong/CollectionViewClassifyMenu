package com.cyl.classifymenu

import android.graphics.Color
import androidx.test.core.app.ApplicationProvider
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.RuntimeEnvironment
import org.robolectric.annotation.Config

/**
 * The default list title is drawn in the label color of the mode (iOS `UIColor.label`): black in light mode, the list's
 * primary tint (a light color) in night mode. It was black in both, which cannot be seen on a dark list: the title has no
 * box, so the contrast rule has nothing to lift it against. A title style the app sets is kept in both modes. The
 * HarmonyOS counterpart is `TagTitleColorMode.test.ets`.
 */
@RunWith(RobolectricTestRunner::class)
class CYLTagTitleColorModeTest {

    private val context = ApplicationProvider.getApplicationContext<android.content.Context>()

    /** The consumer's list: the default style, the two Liquid Glass backgrounds, a title and tags from `replaceTags`. */
    private fun glassListWithTitle(): CYLTagListView {
        val style = CYLMenuStyle.defaultStyle()
        style.backgroundStyle = CYLTagBackgroundStyle.CYLTagBackgroundStyleLiquidGlass
        style.sectionBackgroundStyle = CYLTagBackgroundStyle.CYLTagBackgroundStyleLiquidGlass
        val list = CYLTagListView(context)
        list.style = style
        list.title = "Title"
        list.replaceTags(listOf(CYLTag("Alpha"), CYLTag("Beta")))
        return list
    }

    private fun isLight(color: Int): Boolean = (Color.red(color) + Color.green(color) + Color.blue(color)) / 3 > 127

    @Test
    @Config(qualifiers = "night")
    fun inNightModeTheDefaultTitleIsLight() {
        val list = glassListWithTitle()
        val label = CYLSystemColors.primary(context)
        assertTrue(isLight(label))
        assertEquals(label, list.titleLabel.currentTextColor)
        assertEquals(label, list.titleStyle!!.normalAppearance.textColor)
        assertEquals(label, list.titleStyle!!.iconColorForState(CYLControlState.NORMAL))
    }

    @Test
    @Config(qualifiers = "notnight")
    fun inLightModeTheDefaultTitleIsBlackAsBefore() {
        val list = glassListWithTitle()
        assertEquals(Color.BLACK, list.titleLabel.currentTextColor)
        assertEquals(Color.BLACK, list.titleStyle!!.normalAppearance.textColor)
        assertEquals(Color.BLACK, CYLTagListView.defaultTitleStyle().normalAppearance.textColor)
    }

    @Test
    @Config(qualifiers = "night")
    fun aTitleStyleTheAppSetsIsKeptInNightModeAndNullResetsToTheModesDefault() {
        val list = glassListWithTitle()
        val style = CYLTagListView.defaultTitleStyle()
        style.normalAppearance.textColor = Color.RED
        list.titleStyle = style
        assertEquals(Color.RED, list.titleLabel.currentTextColor)
        list.dispatchConfigurationChanged(context.resources.configuration)
        assertEquals("a configuration change keeps the app's style", Color.RED, list.titleLabel.currentTextColor)
        list.titleStyle = null
        assertEquals(CYLSystemColors.primary(context), list.titleLabel.currentTextColor)
    }

    @Test
    @Config(qualifiers = "night")
    fun aConfigurationsTitleStyleDictionaryKeepsTheLabelColorOfTheMode() {
        val list = glassListWithTitle()
        list.applyConfiguration(mapOf(CYLTagListViewTitleStyle to mapOf(CYLMenuStyleImageTitleSpacing to 8.0)))
        assertEquals(8f, list.titleStyle!!.imageTitleSpacing, 0f)
        assertEquals(CYLSystemColors.primary(context), list.titleLabel.currentTextColor)
    }

    @Test
    @Config(qualifiers = "notnight")
    fun aSwitchToNightModeWhileTheListIsShownTurnsTheDefaultTitleLight() {
        val list = glassListWithTitle()
        assertEquals(Color.BLACK, list.titleLabel.currentTextColor)
        RuntimeEnvironment.setQualifiers("+night")
        list.dispatchConfigurationChanged(context.resources.configuration)
        assertTrue(isLight(list.titleLabel.currentTextColor))
        RuntimeEnvironment.setQualifiers("+notnight")
        list.dispatchConfigurationChanged(context.resources.configuration)
        assertEquals(Color.BLACK, list.titleLabel.currentTextColor)
    }
}
