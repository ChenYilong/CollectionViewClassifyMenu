package com.cyl.classifymenu

import android.app.Activity
import android.view.View
import android.widget.ImageView
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotEquals
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.Robolectric
import org.robolectric.RobolectricTestRunner

/**
 * PR #74 review, item 7: the still that stands in for an animated icon during a fling is kept under everything that changes
 * the picture (also the content mode and the resting frame), and a disabled tag's stand-in gets the disabled look, as its
 * animation view does.
 */
@RunWith(RobolectricTestRunner::class)
class CYLTagStillKeyTest {

    private val url = "file:///android_asset/animations/tab_home_animate.json"

    private fun button(): CYLTagButton = CYLTagButton(Robolectric.buildActivity(Activity::class.java).setup().get())

    @Test
    fun theContentModeAndTheRestingFrameArePartOfTheKey() {
        val fit = button()
        val fill = button()
        fill.style = CYLMenuStyle().apply { animationContentMode = ImageView.ScaleType.CENTER_CROP }
        assertNotEquals("another content mode, another still", fit.stillKey(url), fill.stillKey(url))

        val resting = button()
        resting.animationRestingProgress = 0.5f
        assertNotEquals("another resting frame, another still", fit.stillKey(url), resting.stillKey(url))

        assertEquals("the same look shares the still", fit.stillKey(url), button().stillKey(url))
    }

    @Test
    fun theStandInOfADisabledTagHasTheDisabledLook() {
        fun standIn(button: CYLTagButton): View =
            (0 until button.childCount).map(button::getChildAt).last { it is ImageView && it.visibility == View.VISIBLE }

        val enabled = button()
        enabled.deferAnimation(url)
        assertEquals(1f, standIn(enabled).alpha, 0f)

        val disabled = button()
        disabled.isEnabled = false
        disabled.deferAnimation(url)
        assertEquals(0.4f, standIn(disabled).alpha, 0f)

        // Enabled again while the animation is still deferred: the stand-in follows.
        disabled.isEnabled = true
        assertEquals(1f, standIn(disabled).alpha, 0f)
    }
}
