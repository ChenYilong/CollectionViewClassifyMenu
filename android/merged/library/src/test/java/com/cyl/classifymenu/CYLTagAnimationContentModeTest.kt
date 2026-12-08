package com.cyl.classifymenu

import android.app.Activity
import android.widget.ImageView
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.Robolectric
import org.robolectric.RobolectricTestRunner

/**
 * Owner, 2026-12-09: the display mode of a tag's animated icon follows CYLTabBarController's
 * tabBarItemAnimationViewContentMode() (default implementation: FIT_CENTER), and CVCM has the same kind of open API:
 * an injected value (`CYLMenuStyle.animationContentMode`) or a host subclass overriding `tagItemAnimationViewContentMode()`.
 */
@RunWith(RobolectricTestRunner::class)
class CYLTagAnimationContentModeTest {

    @Test
    fun animatedIconUsesTheDefaultContentModeWithoutATabBarController() {
        val activity = Robolectric.buildActivity(Activity::class.java).setup().get()
        val button = CYLTagButton(activity)
        assertEquals(ImageView.ScaleType.FIT_CENTER, button.tagItemAnimationViewContentMode())
        assertTrue("the tag asks the engine through its own source", button.animationSource is CYLTagAnimationSource)
    }

    @Test
    fun anInjectedStyleValueDecides() {
        val activity = Robolectric.buildActivity(Activity::class.java).setup().get()
        val button = CYLTagButton(activity)
        button.style = CYLMenuStyle().apply { animationContentMode = ImageView.ScaleType.CENTER }
        assertEquals(ImageView.ScaleType.CENTER, button.tagItemAnimationViewContentMode())
        assertEquals("copied with the style", ImageView.ScaleType.CENTER, button.style?.copy()?.animationContentMode)
    }

    @Test
    fun aHostSubclassDecidesForTheTagsInside() {
        val activity = Robolectric.buildActivity(Activity::class.java).setup().get()
        val list = object : CYLTagListView(activity) {
            override fun tagItemAnimationViewContentMode() = ImageView.ScaleType.FIT_XY
        }
        val inside = CYLTagButton(activity)
        list.addView(inside)
        assertEquals(ImageView.ScaleType.FIT_XY, inside.tagItemAnimationViewContentMode())

        val plain = CYLTagListView(activity)
        assertEquals("a plain list: the default", ImageView.ScaleType.FIT_CENTER, plain.tagItemAnimationViewContentMode())
        plain.style = CYLMenuStyle().apply { animationContentMode = ImageView.ScaleType.CENTER_CROP }
        assertEquals("a plain list: its injected style", ImageView.ScaleType.CENTER_CROP, plain.tagItemAnimationViewContentMode())
    }
}
