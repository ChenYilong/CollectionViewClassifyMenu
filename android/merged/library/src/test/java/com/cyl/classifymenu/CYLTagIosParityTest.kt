package com.cyl.classifymenu

import android.graphics.Color
import android.content.res.Resources
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config
import org.robolectric.annotation.GraphicsMode

/**
 * The iOS parity items of the tag: the callout that avoids the section header (`CYLTagCalloutBubble.placesBelow`), the badge dot
 * and the public "is set" flags of `CYLTagAppearance`.
 */
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
@GraphicsMode(GraphicsMode.Mode.NATIVE)
class CYLTagIosParityTest {

    private val density = Resources.getSystem().displayMetrics.density

    // MARK: The callout avoids the section header

    private val shadow = 6
    private val bubbleHeight = 100
    private val displayBottom = 2000

    private fun below(targetTop: Int, headerTop: Int?, headerBottom: Int?, safeTop: Int = 0) =
        CYLTagCalloutBubble.placesBelow(targetTop, targetTop + 40, bubbleHeight, safeTop, displayBottom, shadow, headerTop, headerBottom)

    @Test
    fun theCalloutIsAboveWithNoHeader() {
        assertFalse(below(targetTop = 500, headerTop = null, headerBottom = null))
    }

    @Test
    fun theCalloutGoesBelowWhenThereIsNoRoomAbove() {
        assertTrue(below(targetTop = 50, headerTop = null, headerBottom = null))
    }

    @Test
    fun theCalloutGoesBelowWhenItWouldCoverTheHeader() {
        // The header is the row right above the tag: the bubble above the tag would cover it.
        assertTrue(below(targetTop = 500, headerTop = 450, headerBottom = 494))
    }

    @Test
    fun theCalloutStaysAboveWhenTheHeaderIsFarAbove() {
        assertFalse(below(targetTop = 500, headerTop = 100, headerBottom = 144))
    }

    @Test
    fun theCalloutStaysAboveWhenTheHeaderCoveringIsUnavoidableAndBelowDoesNotFit() {
        val tooLow = CYLTagCalloutBubble.placesBelow(1950, 1990, bubbleHeight, 0, displayBottom, shadow, 1900, 1944)
        assertFalse(tooLow)
    }

    @Test
    fun anEmptyHeaderIsIgnored() {
        assertFalse(below(targetTop = 500, headerTop = 480, headerBottom = 480))
    }

    // MARK: The "is set" flags

    @Test
    fun theColorFlagsFollowTheSettersResetsAndClone() {
        val appearance = CYLTagAppearance()
        assertFalse(appearance.isBackgroundColorSet)
        assertFalse(appearance.isTextColorSet)
        assertFalse(appearance.isIconColorSet)
        appearance.backgroundColor = Color.RED
        appearance.textColor = Color.BLUE
        appearance.iconColor = Color.GREEN
        assertTrue(appearance.isBackgroundColorSet)
        assertTrue(appearance.isTextColorSet)
        assertTrue(appearance.isIconColorSet)
        val copy = appearance.clone()
        assertTrue(copy.isBackgroundColorSet && copy.isTextColorSet && copy.isIconColorSet)
        appearance.resetBackgroundColor()
        appearance.resetTextColor()
        appearance.iconColor = null
        assertFalse(appearance.isBackgroundColorSet)
        assertFalse(appearance.isTextColorSet)
        assertFalse(appearance.isIconColorSet)
    }

    @Test
    fun theBorderFlagsAreSeparateAndTheDefaultBorderIsNotExplicit() {
        val appearance = CYLTagAppearance()
        assertFalse(appearance.isBorderColorSet)
        assertFalse(appearance.isBorderWidthSet)
        appearance.borderWidth = 2f
        assertFalse(appearance.isBorderColorSet)
        assertTrue(appearance.isBorderWidthSet)
        assertFalse("a width alone is not an explicit border", appearance.hasExplicitBorder)
        appearance.borderColor = Color.RED
        assertTrue(appearance.isBorderColorSet)
        assertTrue(appearance.hasExplicitBorder)
        assertTrue(appearance.clone().isBorderWidthSet)
        appearance.reset()
        assertFalse(appearance.isBorderColorSet)
        assertFalse(appearance.isBorderWidthSet)
    }

    @Test
    fun theGlassBorderIsTheExplicitColorWithItsEffectiveWidthElseNone() {
        val appearance = CYLTagAppearance()
        appearance.setDefaultBorder(Color.GRAY, 1f)
        assertNull("the built-in border is dropped under glass", appearance.glassBorderColor)
        assertEquals(0f, appearance.glassBorderWidth, 0f)
        appearance.borderWidth = 3f
        assertNull("a width alone draws none", appearance.glassBorderColor)
        assertEquals(0f, appearance.glassBorderWidth, 0f)
        appearance.borderColor = Color.RED
        assertEquals(Color.RED, appearance.glassBorderColor)
        assertEquals(3f, appearance.glassBorderWidth, 0f)
        appearance.borderColor = null
        assertNull(appearance.glassBorderColor)
        assertEquals(0f, appearance.glassBorderWidth, 0f)
    }
}
